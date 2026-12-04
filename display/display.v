/*
Date: Nov.27, 2026
Author: Lucy Li
Description: This code first displays the main page on the VGA output. By pressing KEY[1],
the game switches to the play page, where three objects are drawn: Judge line, Note1, Note2.
Note1 and Note2 falls off from the top to the bottom on the screen. Users can press KEY[3] to
catch the note when it passes the line. If it's a good catch then user gets +50 score. Total
score is displayed on HEX[3:0] in hexidecimal numbers. 
- In demo stage, to make a note fall again, you click KEY2. when SW[0] is ON, clicking KEY2 
gets the first note to fall; when SW[0] is OFF, clicking KEY2 gets the second note to fall.
- In demo stage, to go back to main page (simulating the end of game), you flip SW[1] to ON.
*/


module display #(
	parameter RES,
   parameter RES_X, RES_Y,
   parameter COLOR_DEPTH,
	parameter BG_COLOR,
	parameter NOTE_WIDTH, NOTE_HEIGHT,
	parameter SCORE_LINE_WIDTH, SCORE_LINE_HEIGHT, SCORE_LINE_POS,
	parameter NUM_COLS,
	parameter MAX_NOTES_COLUMN
) (
	clock,
	resetn,
	note_col,
	note_idx,
	note_active,
	note_pos,
	note_speed,
	LEDR,
	VGA_R, VGA_G, VGA_B,
	VGA_HS, VGA_VS,
	VGA_BLANK_N, VGA_SYNC_N,
	VGA_CLK
);
/* --- Local Parameters --- */
localparam X_BITS = $clog2(RES_X);
localparam Y_BITS = $clog2(RES_Y) + 1; // extra bit for oob logic
localparam SPEED_BITS = Y_BITS - 1;
localparam COL_BITS = $clog2(NUM_COLS);
localparam IDX_BITS = $clog2(MAX_NOTES_COLUMN);
localparam nNotes = NUM_COLS * MAX_NOTES_COLUMN;

localparam [COLOR_DEPTH-1:0] judge_color = 9'b111101000; // yellow
localparam [COLOR_DEPTH-1:0] note_color1 = 9'b000100111; // blue
localparam [COLOR_DEPTH-1:0] note_color2 = 9'b111001000; // red
localparam [COLOR_DEPTH-1:0] note_color3 = 9'b000111010; // green
localparam [COLOR_DEPTH-1:0] note_color4 = 9'b110110110; // white
localparam [COLOR_DEPTH-1:0] note_color_err = 9'b111000111; // magenta for errors

/* --- Ports -- */
input clock;
input	resetn;

input 							note_active;
input [Y_BITS-1:0]			note_pos;
input [SPEED_BITS-1:0]		note_speed;
output reg [COL_BITS-1:0]	note_col;
output reg [IDX_BITS-1:0]	note_idx;

output [6:0] LEDR;

output [7:0] VGA_R, VGA_G, VGA_B;
output VGA_HS, VGA_VS;
output VGA_BLANK_N, VGA_SYNC_N;
output VGA_CLK;

/* --- Internal wires & registers --- */
wire [X_BITS-1:0]			line_x, note_x, note_x_in;
wire [Y_BITS-1:0]			line_y, note_y, note_y_in;
wire [COLOR_DEPTH-1:0]	line_color, note_color, note_color_in;
wire							line_write, note_write;

reg  [X_BITS-1:0]			MUX_x;
reg  [Y_BITS-1:0]			MUX_y;
reg  [COLOR_DEPTH-1:0]	MUX_color;
reg  							MUX_write;

wire clear_en, line_en, note_en;
wire clear_done, line_done, note_done;
wire all_notes_done;

reg [2:0] state, state_D;

/* --- Wire assignments --- */
assign note_y_in = note_pos;
assign note_x_in = 
	(note_col == 0) ? 10 :
	(note_col == 1) ? 90 :
	(note_col == 2) ? 170 :
	(note_col == 3) ? 250 : 0;
assign note_color_in =
	(~note_active)  ? note_color_err :
	(note_col == 0) ? note_color1 :
	(note_col == 1) ? note_color2 :
	(note_col == 2) ? note_color3 :
	(note_col == 3) ? note_color4 : note_color_err;

assign clear_en = (state == CLEAR);
assign line_en = (state == DRAW_LINE);
assign note_en	= (state == DRAW_NOTE);

assign all_notes_done = (note_idx == MAX_NOTES_COLUMN-1); //& (note_col == NUM_COLS-1);

assign LEDR[0]	= state == CLEAR;
assign LEDR[1]	= state == DRAW_LINE;
assign LEDR[2]	= state == DRAW_NOTE;
assign LEDR[3]	= state == GET_NOTE;

/* --- FSM state declaration --- */
localparam RESET = 0, CLEAR = 1, IDLE = 2, DRAW_LINE = 3, DRAW_NOTE = 4, GET_NOTE = 5;

/* --- FSM state updates --- */
always @ (*)
	case (state)
		RESET:		state_D = CLEAR;
		CLEAR:		state_D = clear_done ? IDLE : CLEAR;
		IDLE:			state_D = DRAW_LINE;
		DRAW_LINE:	state_D = line_done	? DRAW_NOTE : DRAW_LINE;
		DRAW_NOTE:	state_D = note_done ? GET_NOTE : DRAW_NOTE;
		GET_NOTE:	state_D = all_notes_done ? IDLE : DRAW_NOTE;
	endcase

/* --- FSM Flip Flop --- */
always @(posedge clock)
	if (~resetn)
		state <= CLEAR;
	else
		state <= state_D;

/* --- FSM output updates --- */
always @ (*)
	case (state)
		CLEAR: begin
			MUX_x <= clear_x;
			MUX_y <= clear_y;
			MUX_color <= clear_color;
			MUX_write <= clear_write;
		end
		IDLE: begin
			MUX_x <= 0;
			MUX_y <= 0;
			MUX_color <= 0;
			MUX_write <= 0;
		end
		DRAW_LINE: begin
			MUX_x <= line_x;
			MUX_y <= line_y;
			MUX_color <= line_color;
			MUX_write <= line_write;
		end
		DRAW_NOTE: begin
			MUX_x <= note_x;
			MUX_y <= note_y;
			MUX_color <= note_color;
			MUX_write <= note_write;
		end
		GET_NOTE: begin
			MUX_x <= 0;
			MUX_y <= 0;
			MUX_color <= 0;
			MUX_write <= 0;
		end
	endcase

always @ (posedge clock)
	case (state)
		GET_NOTE: begin
			if (note_idx < MAX_NOTES_COLUMN-1)
				note_idx <= note_idx + 1;
			else begin
				note_idx <= 0;
				if (note_col < NUM_COLS-1)
					note_col <= note_col + 1;
				else
					note_col <= 0;
			end
		end
		default: ;
	endcase

/* --- Modules --- */
rectangle #(
	.RES_X	 	 (RES_X),
	.RES_Y	 	 (RES_Y),
	.COLOR_DEPTH (COLOR_DEPTH)
) clear (
	.clock		(clock),
	.resetn		(resetn & clear_en),
	.x				(0),
	.y				(0),
	.w				(RES_X),
	.h				(RES_Y),
	.color		(BG_COLOR),
	.VGA_x		(clear_x),
	.VGA_y		(clear_y),
	.VGA_color	(clear_color),
	.VGA_write	(clear_write),
	.done			(clear_done)
);

rectangle #(
	.RES_X	 	 (RES_X),
	.RES_Y	 	 (RES_Y),
	.COLOR_DEPTH (COLOR_DEPTH)
) scoring_line (
	.clock		(clock),
	.resetn		(resetn & line_en),
	.x				(0),
	.y				(SCORE_LINE_POS),
	.w				(SCORE_LINE_WIDTH),
	.h				(SCORE_LINE_HEIGHT),
	.color		(judge_color),
	.VGA_x		(line_x),
	.VGA_y		(line_y),
	.VGA_color	(line_color),
	.VGA_write	(line_write),
	.done			(line_done)
);

note_graphic #(
	.RES_X	 	 (RES_X),
	.RES_Y	 	 (RES_Y),
	.COLOR_DEPTH (COLOR_DEPTH),
	.BG_COLOR	 (BG_COLOR),
	.WIDTH		 (NOTE_WIDTH),
	.HEIGHT		 (NOTE_HEIGHT)
) note (
	.clock		(clock),
	.resetn		(resetn & note_en),
	.x				(note_x_in),
	.y				(note_y_in),
	.speed		(note_speed),
	.color		(note_color_in),
	.VGA_x		(note_x),
	.VGA_y	 	(note_y),
	.VGA_color	(note_color),
	.VGA_write	(note_write),
	.done		 	(note_done)
);

vga_adapter #(
	.RESOLUTION	 (RES),
	.COLOR_DEPTH (COLOR_DEPTH)
) VGA (
	.resetn		 (resetn),
	.clock		 (clock),
	.color		 (MUX_color),
	.x				 (MUX_x),
	.y				 (MUX_y),
	.write		 (MUX_write),
	.VGA_R		 (VGA_R),
	.VGA_G		 (VGA_G),
	.VGA_B		 (VGA_B),
	.VGA_HS		 (VGA_HS),
	.VGA_VS		 (VGA_VS),
	.VGA_BLANK_N (VGA_BLANK_N),
	.VGA_SYNC_N	 (VGA_SYNC_N),
	.VGA_CLK		 (VGA_CLK)
);

endmodule
