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
   // Specify VGA resolution.
	parameter RESOLUTION = "320x240",
   parameter RESOLUTION_X = 320,
	parameter RESOLUTION_Y = 240,
   // default color depth. Specify a color in top.v
   parameter COLOR_DEPTH = 9,
	// Number of columns
	parameter NUM_COLS = 2,
	// Maximum number of notes in column
	parameter MAX_NOTES_COLUMN = 4
) (
	clock,
	resetn,
	
	note_col,
	note_idx,
	note_active,
	note_pos,
	note_speed,
	
	LEDR,
	HEX5, HEX4, HEX3, HEX2, HEX1, HEX0,
	
	VGA_R, VGA_G, VGA_B,
	VGA_HS, VGA_VS,
	VGA_BLANK_N, VGA_SYNC_N,
	VGA_CLK
);
/* --- Local Parameters --- */
localparam nX = $clog2(RESOLUTION_X);
localparam nY = $clog2(RESOLUTION_Y);
localparam nNotes = NUM_COLS * MAX_NOTES_COLUMN;
localparam COL_BITS = $clog2(NUM_COLS);
localparam IDX_BITS = $clog2(MAX_NOTES_COLUMN);

localparam note_width = 8'd60, note_height = 8'd20;
localparam line_width = RESOLUTION_X, line_height = 8'd2, line_pos = 9'd220;

localparam [COLOR_DEPTH-1:0] judge_color = 9'b111101000; // yellow
localparam [COLOR_DEPTH-1:0] note_color1 = 9'b000100111; // blue
localparam [COLOR_DEPTH-1:0] note_color2 = 9'b111001000; // red
localparam [COLOR_DEPTH-1:0] note_color3 = 9'b000111010; // green
localparam [COLOR_DEPTH-1:0] note_color4 = 9'b110110110; // white
localparam [COLOR_DEPTH-1:0] note_color_err = 9'b111000111; // magenta for errors

/* --- Ports -- */
input clock;
input	resetn;

input 			note_active;
input [nY-1:0] note_pos;
input [nY-1:0] note_speed;
output reg [COL_BITS-1:0] note_col;
output reg [IDX_BITS-1:0] note_idx;

output [6:0] LEDR;
output [6:0] HEX5, HEX4, HEX3, HEX2, HEX1, HEX0;

output [7:0] VGA_R, VGA_G, VGA_B;
output VGA_HS, VGA_VS;
output VGA_BLANK_N, VGA_SYNC_N;
output VGA_CLK;

/* --- Internal wires & registers --- */
wire [nX-1:0]				line_x, note_x, note_x_in;
wire [nY-1:0]				line_y, note_y, note_y_in;
wire [COLOR_DEPTH-1:0]	line_color, note_color, note_color_in;
wire							line_write, note_write;

reg  [nX-1:0]				MUX_x;
reg  [nY-1:0]				MUX_y;
reg  [COLOR_DEPTH-1:0]	MUX_color;
reg  							MUX_write;

wire line_en, note_en;
wire line_done, note_done;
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

assign line_en = (state == DRAW_LINE);
assign note_en	= (state == DRAW_NOTE);

assign all_notes_done = (note_idx == MAX_NOTES_COLUMN-1) & (note_col == NUM_COLS-1);

assign LEDR[0]	= state == IDLE;
assign LEDR[1]	= state == DRAW_LINE;
assign LEDR[2]	= state == DRAW_NOTE;
assign LEDR[3]	= state == GET_NOTE;

/* --- FSM state declaration --- */
localparam IDLE = 0, DRAW_LINE = 1, DRAW_NOTE = 2, GET_NOTE = 3;

/* --- FSM state updates --- */
always @ (*)
	case (state)
		// TODO: VSYNC
		IDLE:			state_D <= DRAW_LINE;
		DRAW_LINE:	state_D <= line_done	? DRAW_NOTE : DRAW_LINE;
		DRAW_NOTE:	state_D <= note_done ? GET_NOTE : DRAW_NOTE;
		GET_NOTE:	state_D <= all_notes_done ? IDLE : DRAW_NOTE;
	endcase

/* --- FSM Flip Flop --- */
always @(posedge clock)
	if (~resetn)
		state <= IDLE;
	else
		state <= state_D;

/* --- FSM output updates --- */
always @ (*)
	case (state)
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
		IDLE: begin
			note_col <= 0;
			note_idx <= 0;
		end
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
	endcase

/* --- Modules --- */
clock_counter #(
	.bits (20),
	// 50 Hz counter
	.n		(20'd1000000)
) C1 (
	.clock	 (clock),
	.resetn	 (resetn),
	.enable	 (1'b1),
	.rollover (clock_50Hz),
	.Q			 ( ),
);
wire [7:0] count_50Hz;
clock_counter #(
	.bits (8),
	// 50 Hz counter
	.n		(8'd255)
) C2 (
	.clock	 (clock_50Hz),
	.resetn	 (resetn),
	.enable	 (1'b1),
	.rollover ( ),
	.Q			 (count_50Hz),
);
hex7seg H0 (note_idx, HEX0);
hex7seg H1 (note_col, HEX1);
hex7seg H2 (count_50Hz[3:0], HEX2);
hex7seg H3 (count_50Hz[7:4], HEX3);
hex7seg H4 (note_pos[3:0],   HEX4);
hex7seg H5 (note_pos[7:4],   HEX5);

line #(
	.RESOLUTION	 (RESOLUTION),
	.COLOR_DEPTH (COLOR_DEPTH)
) line (
	.clock	  (clock),
	.resetn	  (resetn),
	.enable	  (line_en),
	.color	  (judge_color),
	.VGA_x	  (line_x),
	.VGA_y	  (line_y),
	.VGA_color (line_color),
	.VGA_write (line_write),
	.done		  (line_done)
);

rectangle #(
	.COLOR_DEPTH (COLOR_DEPTH)
) note (
	.clock		(clock),
	.resetn		(resetn),
	.enable		(note_en),
	.x				(note_x_in),
	.y				(note_y_in),
	.w				(60),
	.h				(40),
	.color		(note_color_in),
	.VGA_x		(note_x),
	.VGA_y	 	(note_y),
	.VGA_color	(note_color),
	.VGA_write	(note_write),
	.done		 	(note_done)
);

//note_graphic #(
//	.RESOLUTION	 (RESOLUTION),
//	.COLOR_DEPTH (COLOR_DEPTH)
//) note (
//	.clock		(clock),
//	.resetn		(resetn),
//	.enable		(note_en),
//	.x				(note_x_in),
//	.y				(note_y_in),
//	.speed		(note_speed),
//	.color		(note_color_in),
//	.VGA_x		(note_x),
//	.VGA_y	 	(note_y),
//	.VGA_color	(note_color),
//	.VGA_write	(note_write),
//	.done		 	(note_done)
//);

vga_adapter #(
	.RESOLUTION	 (RESOLUTION),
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
