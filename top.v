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
localparam NUM_COLS 				= 4; // Number of columns
localparam MAX_NOTES_COLUMN	= 4; // Maximum number of notes in column
localparam SCORE_POSITION		= 220; // Where the scoring line sits
localparam END_POSITION			= 270; // Where notes are considered off-screen and therefore misses

// GUI element sizing:
localparam NOTE_WIDTH	= 60;
localparam NOTE_HEIGHT	= 30;

localparam SCORE_LINE_WIDTH	= RES_X;
localparam SCORE_LINE_HEIGHT	= 2;

// Difficulty options:
localparam PERFECT_TOLERANCE	= 5;
localparam GOOD_TOLERANCE		= 10;
localparam BAD_TOLERANCE		= 25;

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

wire [1:0] note_col;
wire [1:0] note_idx;
wire		  note_active;
wire [8:0] note_pos;
wire [8:0] note_speed;

/* --- Modules --- */
game_logic #(
	.NUM_COLS			 (NUM_COLS),
	.MAX_NOTES_COLUMN	 (MAX_NOTES_COLUMN),
	.SCORE_POSITION	 (SCORE_POSITION),
	.END_POSITION		 (END_POSITION),
	.PERFECT_TOLERANCE (PERFECT_TOLERANCE),
	.GOOD_TOLERANCE	 (GOOD_TOLERANCE),
	.BAD_TOLERANCE		 (BAD_TOLERANCE)
) game_logic (
	.clock		(CLOCK_50),
	.resetn		(resetn),
	.keys			(KEY),
	.note_col	(note_col),
	.note_idx	(note_idx),
	.note_active(note_active),
	.note_pos	(note_pos),
	.note_speed	(note_speed)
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
	.HEX5			(HEX5),
	.HEX4			(HEX4),
	.HEX3			(HEX3),
	.HEX2			(HEX2),
	.HEX1			(HEX1),
	.HEX0			(HEX0),
	.VGA_R		(VGA_R),
	.VGA_G		(VGA_G),
	.VGA_B		(VGA_B),
   .VGA_HS		(VGA_HS),
	.VGA_VS		(VGA_VS),
	.VGA_BLANK_N(VGA_BLANK_N),
	.VGA_SYNC_N	(VGA_SYNC_N),
	.VGA_CLK		(VGA_CLK)
);

//keyboard keyboard (
//	.CLOCK_50		(CLOCK_50),
//	.reset			(~resetn),
//	.PS2_CLK			(PS2_CLK),
// .PS2_DAT			(PS2_DAT),
//	.keys_pressed	(LEDR[9])
//);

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

endmodule