module top(
	// Inputs
	CLOCK_50,
	KEY,
	SW,

	AUD_ADCDAT,

	// Bidirectionals
	AUD_BCLK,
	AUD_ADCLRCK,
	AUD_DACLRCK,

	FPGA_I2C_SDAT,
	
	PS2_CLK,
 	PS2_DAT,

	// Outputs
	VGA_R, VGA_G, VGA_B,
   VGA_HS, VGA_VS,
	VGA_BLANK_N, VGA_SYNC_N,
	VGA_CLK,
	
	AUD_XCK,
	AUD_DACDAT,
	FPGA_I2C_SCLK,

	HEX5, HEX4, HEX3, HEX2, HEX1, HEX0,
	LEDR
);
/* --- Local parameters --- */
// Number of columns
localparam NUM_COLS = 2;
// Maximum number of notes in column
localparam MAX_NOTES_COLUMN = 2;
	
/* --- Ports --- */
input			CLOCK_50;
input [3:0]	KEY;
input [9:0]	SW;

input			AUD_ADCDAT;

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
wire resetn = KEY[0];
wire enable = SW[9];

wire [1:0] note_col;
wire [1:0] note_idx;
wire		  note_active;
wire [8:0] note_pos;
wire [8:0] note_speed;

/* --- Modules --- */
game_logic #(
	.NUM_COLS			(NUM_COLS),
	.MAX_NOTES_COLUMN	(MAX_NOTES_COLUMN)
) game_logic (
	.clock		(CLOCK_50),
	.resetn		(resetn),
	.keys			(KEY),
	.note_col	(note_col),
	.note_idx	(note_idx),
	.note_active(note_active),
	.note_pos	(note_pos),
	.note_speed	(note_speed),
	.LEDR			(LEDR[9:7])
);

display display (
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
//	.reset			(~KEY[0]),
//	.PS2_CLK			(PS2_CLK),
// .PS2_DAT			(PS2_DAT),
//	.keys_pressed	(LEDR[9])
//);

//synthesizer synthesizer (
//	.clock			(CLOCK_50),
//	.resetn			(resetn),
//	.enable			(enable),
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