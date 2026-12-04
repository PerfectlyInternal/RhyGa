module top(
	CLOCK_50,
	KEY,
	SW,
	AUD_ADCDAT,
	AUD_BCLK,
	AUD_ADCLRCK,
	AUD_DACLRCK,
	AUD_XCK,
	AUD_DACDAT,
	FPGA_I2C_SDAT,
	FPGA_I2C_SCLK,
	PS2_CLK,
 	PS2_DAT,
	VGA_R, VGA_G, VGA_B,
   VGA_HS, VGA_VS,
	VGA_BLANK_N,
	VGA_SYNC_N,
	VGA_CLK,
	HEX5, HEX4, HEX3, HEX2, HEX1, HEX0,
	LEDR
);
/* --- Local parameters --- */
// Output resolution
localparam RES = "320x240";
localparam RES_X = 320;
localparam RES_Y = 240;

// Color configuration:
localparam COLOR_DEPTH = 9;
localparam BG_COLOR = 9'b001001001;

// Game logic configuration:
localparam NUM_COLS 				= 4;   // Number of columns
localparam MAX_NOTES_COLUMN	= 4;   // Maximum number of notes in column
localparam SCORE_POSITION		= 220; // Where the scoring line sits
localparam END_POSITION			= 275; // Where notes are considered off-screen and therefore misses

// GUI element sizing:
localparam NOTE_WIDTH	= 60;
localparam NOTE_HEIGHT	= 30;
localparam SCORE_LINE_WIDTH	= RES_X;
localparam SCORE_LINE_HEIGHT	= 2;

// Difficulty options:
localparam PERFECT_TOLERANCE	= 5;
localparam GOOD_TOLERANCE		= 10;
localparam BAD_TOLERANCE		= 25;

// Vector widths
localparam COL_BITS = $clog2(NUM_COLS);
localparam IDX_BITS = $clog2(MAX_NOTES_COLUMN);
localparam POS_BITS = $clog2(END_POSITION);
localparam SPEED_BITS = POS_BITS - 1;
localparam SCORE_BITS = 24; // 3 bytes => 6 hex displays

/* --- Ports --- */
input			CLOCK_50;
input [3:0]	KEY;
input [9:0]	SW;

input		AUD_ADCDAT;

inout 	AUD_BCLK;
inout 	AUD_ADCLRCK;
inout 	AUD_DACLRCK;
inout 	FPGA_I2C_SDAT;

inout		PS2_CLK;
inout		PS2_DAT;

output	[7:0] VGA_R, VGA_G, VGA_B;
output			VGA_HS, VGA_VS, VGA_BLANK_N, VGA_SYNC_N, VGA_CLK;

output		AUD_XCK;
output		AUD_DACDAT;
output		FPGA_I2C_SCLK;

output	[6:0]	HEX5, HEX4, HEX3, HEX2, HEX1, HEX0;
output 	[9:0] LEDR;

/* --- Internal Wires --- */
wire resetn = SW[0];

wire [COL_BITS-1:0]	 note_col;
wire [IDX_BITS-1:0]	 note_idx;
wire [POS_BITS-1:0]	 note_pos;
wire [SPEED_BITS-1:0] note_speed;
wire		  				 note_active;
wire [SCORE_BITS-1:0] score;

/* --- Modules --- */
game_logic #(
	.NUM_COLS			 (NUM_COLS),
	.MAX_NOTES_COLUMN	 (MAX_NOTES_COLUMN),
	.SCORE_POSITION	 (SCORE_POSITION),
	.END_POSITION		 (END_POSITION),
	.SCORE_BITS			 (SCORE_BITS),
	.PERFECT_TOLERANCE (PERFECT_TOLERANCE),
	.GOOD_TOLERANCE	 (GOOD_TOLERANCE),
	.BAD_TOLERANCE		 (BAD_TOLERANCE)
) game_logic (
	.clock		(CLOCK_50),
	.resetn		(resetn),
	.keysn		(KEY[0:3]), // reverse order so it's left -> right
	.note_col	(note_col),
	.note_idx	(note_idx),
	.note_active(note_active),
	.note_pos	(note_pos),
	.note_speed	(note_speed),
	.score		(score)
);

display #(
	.RES					 (RES),
   .RES_X				 (RES_X),
	.RES_Y				 (RES_Y),
   .COLOR_DEPTH		 (COLOR_DEPTH),
	.BG_COLOR			 (BG_COLOR),
	.NOTE_WIDTH			 (NOTE_WIDTH),
	.NOTE_HEIGHT		 (NOTE_HEIGHT),
	.SCORE_LINE_WIDTH	 (SCORE_LINE_WIDTH),
	.SCORE_LINE_HEIGHT (SCORE_LINE_HEIGHT),
	.SCORE_LINE_POS	 (SCORE_POSITION),
	.NUM_COLS			 (NUM_COLS),
	.MAX_NOTES_COLUMN	 (MAX_NOTES_COLUMN)
) display (
	.clock		(CLOCK_50),
	.resetn		(resetn),
	.note_col	(note_col),
	.note_idx	(note_idx),
	.note_active(note_active),
	.note_pos	(note_pos),
	.note_speed	(note_speed),
	.LEDR			(LEDR[6:0]),
	.VGA_R		(VGA_R),
	.VGA_G		(VGA_G),
	.VGA_B		(VGA_B),
   .VGA_HS		(VGA_HS),
	.VGA_VS		(VGA_VS),
	.VGA_BLANK_N(VGA_BLANK_N),
	.VGA_SYNC_N	(VGA_SYNC_N),
	.VGA_CLK		(VGA_CLK)
);

hex7seg H0 (score[3:0],   HEX0);
hex7seg H1 (score[7:4],   HEX1);
hex7seg H2 (score[11:8],  HEX2);
hex7seg H3 (score[15:12], HEX3);
hex7seg H4 (score[19:16], HEX4);
hex7seg H5 (score[23:20], HEX5);

//synthesizer synthesizer (
//	.clock			(CLOCK_50),
//	.resetn			(resetn),
//	.AUD_ADCDAT		(AUD_ADCDAT),
//	.AUD_BCLK		(AUD_BCLK),
//	.AUD_ADCLRCK	(AUD_ADCLRCK),
//	.AUD_DACLRCK	(AUD_DACLRCK),
//	.AUD_XCK			(AUD_XCK),
//	.AUD_DACDAT		(AUD_DACDAT),
//	.FPGA_I2C_SDAT	(FPGA_I2C_SDAT),
//	.FPGA_I2C_SCLK	(FPGA_I2C_SCLK)
//);

/*
keyboard keyboard (
	.CLOCK_50		(CLOCK_50),
	.reset			(~resetn),
	.PS2_CLK			(PS2_CLK),
 .PS2_DAT			(PS2_DAT),
	.keys_pressed	(LEDR[9])
);
*/

endmodule