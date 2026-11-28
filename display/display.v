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
   parameter RESOLUTION = "320x240", // "640x480" "320x240" "160x120"
   // default color depth. Specify a color in top.v
   parameter COLOR_DEPTH = 9, // 9 6 3
   // specify the number of bits needed for an X (column) pixel coordinate on the VGA display
   parameter nX = 9,
   // specify the number of bits needed for a Y (row) pixel coordinate on the VGA display
   parameter nY = 9
) (
	CLOCK_50,
	SW,
	KEY,
	LEDR,
	HEX3, HEX2, HEX1, HEX0,
	
	VGA_R, VGA_G, VGA_B,
	VGA_HS, VGA_VS,
	VGA_BLANK_N, VGA_SYNC_N,
	VGA_CLK
);
/* --- Ports -- */
input  CLOCK_50;    
input  [9:0] SW;
input  [3:0] KEY;
output [9:0] LEDR;
output [6:0] HEX3, HEX2, HEX1, HEX0;
output [7:0] VGA_R, VGA_G, VGA_B;
output VGA_HS, VGA_VS;
output VGA_BLANK_N, VGA_SYNC_N;
output VGA_CLK;

/* --- Parameters --- */
parameter X_size = 9'd320, Y_size = 9'd240;

parameter note_width = 8'd60, note_height = 8'd30;
parameter line_width = X_size, line_height = 8'd4, line_pos = 9'd200;

parameter [COLOR_DEPTH-1:0] judge_color = 9'b111101000; // yellow
parameter [COLOR_DEPTH-1:0] note_color1 = 9'b000100111; // blue
parameter [COLOR_DEPTH-1:0] note_color2 = 9'b111001000; // red
parameter [COLOR_DEPTH-1:0] note_color3 = 9'b000111010; // green
parameter [COLOR_DEPTH-1:0] note_color4 = 9'b110110110; // white

/* --- Internal wires & registers --- */
wire [nX-1:0]				line_x, note1_x, note2_x, note3_x, note4_x;
wire [nY-1:0]				line_y, note1_y, note2_y, note3_y, note4_y;
wire [COLOR_DEPTH-1:0]	line_color, note1_color, note2_color, note3_color, note4_color;
wire							line_write, note1_write, note2_write, note3_write, note4_write;

reg  [nX-1:0]				MUX_x;
reg  [nY-1:0]				MUX_y;
reg  [COLOR_DEPTH-1:0]	MUX_color;
reg  							MUX_write;

wire line_en, n1_en, n2_en, n3_en, n4_en;
wire line_done, n1_done, n2_done, n3_done, n4_done;

wire [25:0] second_counter;
wire 			enable_10Hz;
wire [7:0]  fast_counter;

reg [2:0] state, state_D;

/* --- Wire assignments --- */
assign resetn		= KEY[0];

assign line_en = (state == DRAW_LINE);
assign n1_en	= (state == DRAW_NOTE1);
assign n2_en	= (state == DRAW_NOTE2);
assign n3_en	= (state == DRAW_NOTE3);
assign n4_en	= (state == DRAW_NOTE4);

assign LEDR[2:0]	= state;
assign LEDR[3]		= second_counter > 2500000;
assign LEDR[4]		= line_en;
assign LEDR[5]		= n1_en;
assign LEDR[6]		= n2_en;
assign LEDR[7]		= n3_en;
assign LEDR[8]		= n4_en;

/* --- FSM state declaration --- */
parameter IDLE = 0, DONE = 1, DRAW_LINE = 2, DRAW_NOTE1 = 3, DRAW_NOTE2 = 4, DRAW_NOTE3 = 5, DRAW_NOTE4 = 6;

/* --- FSM state updates --- */
always @ (*)
	case (state)
		IDLE:			state_D <= DRAW_LINE;
		DRAW_LINE:	state_D <= line_done   ? DRAW_NOTE1 : DRAW_LINE;
		DRAW_NOTE1:	state_D <= note1_done  ? DRAW_NOTE2 : DRAW_NOTE1;
		DRAW_NOTE2:	state_D <= note2_done  ? DRAW_NOTE3 : DRAW_NOTE2;
		DRAW_NOTE3:	state_D <= note3_done  ? DRAW_NOTE4 : DRAW_NOTE3;
		DRAW_NOTE4:	state_D <= note4_done  ? DRAW_LINE : DRAW_NOTE4;
		DONE:			state_D <= IDLE;
	endcase

/* --- FSM Flip Flop --- */
always @(posedge CLOCK_50)
	if (~resetn)
		state <= IDLE;
	else
		state <= state_D;

/* --- FSM output updates --- */
always @ (*)
	 case (state)
		  IDLE:  		begin MUX_x <= 0;			MUX_y <= 0;		 	MUX_color <= 0;				MUX_write <= 0; 			   end
		  DRAW_LINE:	begin MUX_x <= line_x;	MUX_y <= line_y;	MUX_color <= line_color;	MUX_write <= line_write;	end
		  DRAW_NOTE1:	begin MUX_x <= note1_x;	MUX_y <= note1_y;	MUX_color <= note1_color;	MUX_write <= note1_write;	end
		  DRAW_NOTE2:	begin MUX_x <= note2_x;	MUX_y <= note2_y;	MUX_color <= note2_color;	MUX_write <= note2_write;	end
		  DRAW_NOTE3:	begin MUX_x <= note3_x;	MUX_y <= note3_y;	MUX_color <= note3_color;	MUX_write <= note3_write;	end
		  DRAW_NOTE4:	begin MUX_x <= note4_x;	MUX_y <= note4_y;	MUX_color <= note4_color;	MUX_write <= note4_write;	end
		  DONE:			begin MUX_x <= 0;			MUX_y <= 0;		 	MUX_color <= 0;				MUX_write <= 0; 				end
	 endcase

/* --- Modules --- */
clock_counter #(
	.bits (26),
	// 1Hz counter
	.n		(26'd1000000)
) C1 (
	.clock	 (CLOCK_50),
	.resetn	 (resetn),
	.enable	 (1),
	.rollover (enable_10Hz),
	.Q			 (second_counter)
);

clock_counter #(
	.bits (9),
	// 1Hz counter
	.n		(9'd320)
) C2 (
	.clock	 (enable_10Hz),
	.resetn	 (resetn),
	.enable	 (1),
	.rollover (),
	.Q			 (fast_counter)
);

line #(
	.RESOLUTION	 (RESOLUTION),
	.COLOR_DEPTH (COLOR_DEPTH)
) line01 (
	.clock	  (CLOCK_50),
	.resetn	  (resetn),
	.enable	  (line_en),
	.color	  (judge_color),
	.VGA_x	  (line_x),
	.VGA_y	  (line_y),
	.VGA_color (line_color),
	.VGA_write (line_write),
	.done		  (line_done)
);

note_graphic #(
	.RESOLUTION	 (RESOLUTION),
	.COLOR_DEPTH (COLOR_DEPTH)
) note1 (
	.clock		(CLOCK_50),
	.resetn		(resetn),
	.enable		(n1_en),
	.x				(10),
	.y				(320 - fast_counter),
	.color		(note_color1),
	.VGA_x		(note1_x),
	.VGA_y	 	(note1_y),
	.VGA_color	(note1_color),
	.VGA_write	(note1_write),
	.done		 	(note1_done)
);

note_graphic #(
	.RESOLUTION	 (RESOLUTION),
	.COLOR_DEPTH (COLOR_DEPTH)
) note2 (
	.clock	   (CLOCK_50),
	.resetn	   (resetn),
	.enable	   (n2_en),
	.x				(90),
	.y				(320 - fast_counter),
	.color	   (note_color2),
	.VGA_x	   (note2_x),
	.VGA_y	   (note2_y),
	.VGA_color  (note2_color),
	.VGA_write  (note2_write),
	.done		   (note2_done)
);

note_graphic #(
	.RESOLUTION	 (RESOLUTION),
	.COLOR_DEPTH (COLOR_DEPTH)
) note3 (
	.clock	   (CLOCK_50),
	.resetn	   (resetn),
	.enable	   (n3_en),
	.x				(170),
	.y				(320 - fast_counter),
	.color	   (note_color3),
	.VGA_x	   (note3_x),
	.VGA_y	   (note3_y),
	.VGA_color  (note3_color),
	.VGA_write  (note3_write),
	.done		   (note3_done)
);

note_graphic #(
	.RESOLUTION	 (RESOLUTION),
	.COLOR_DEPTH (COLOR_DEPTH)
) note4 (
	.clock	   (CLOCK_50),
	.resetn	   (resetn),
	.enable	   (n4_en),
	.x				(250),
	.y				(320 - fast_counter),
	.color	   (note_color4),
	.VGA_x	   (note4_x),
	.VGA_y	   (note4_y),
	.VGA_color  (note4_color),
	.VGA_write  (note4_write),
	.done		   (note4_done)
);

vga_adapter #(
	.RESOLUTION	 (RESOLUTION),
	.COLOR_DEPTH (COLOR_DEPTH)
) VGA (
	.resetn		 (resetn),
	.clock		 (CLOCK_50),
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