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

	HEX3, HEX2, HEX1, HEX0,
	LEDR
);

/*****************************************************************************
 *                             Port Declarations                             *
 *****************************************************************************/
// Inputs
input			CLOCK_50;
input [3:0]	KEY;
input [9:0]	SW;

input			AUD_ADCDAT;

// Bidirectionals
inout 	AUD_BCLK;
inout 	AUD_ADCLRCK;
inout 	AUD_DACLRCK;
inout 	FPGA_I2C_SDAT;

inout		PS2_CLK;
inout		PS2_DAT;

// Outputs
output	[7:0] VGA_R, VGA_G, VGA_B;
output			VGA_HS, VGA_VS, VGA_BLANK_N, VGA_SYNC_N, VGA_CLK;

output		AUD_XCK;
output		AUD_DACDAT;
output		FPGA_I2C_SCLK;

output	[6:0]	HEX3, HEX2, HEX1, HEX0;
output 	[9:0] LEDR;

wire reset = ~KEY[0];
wire enable = SW[9];

/*****************************************************************************
 *                              Internal Modules                             *
 *****************************************************************************/

display display (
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

//keyboard keyboard (
//	.CLOCK_50		(CLOCK_50),
//	.reset			(~KEY[0]),
//	
//	.PS2_CLK			(PS2_CLK),
// 	.PS2_DAT			(PS2_DAT),
//	
//	.keys_pressed	(LEDR[9])
//);

synthesizer synthesizer (
	// Inputs
	.CLOCK_50		(CLOCK_50),
	.reset			(reset),
	.enable			(enable),

	.AUD_ADCDAT		(AUD_ADCDAT),

	// Bidirectionals
	.AUD_BCLK		(AUD_BCLK),
	.AUD_ADCLRCK	(AUD_ADCLRCK),
	.AUD_DACLRCK	(AUD_DACLRCK),

	.FPGA_I2C_SDAT	(FPGA_I2C_SDAT),

	// Outputs
	.AUD_XCK			(AUD_XCK),
	.AUD_DACDAT		(AUD_DACDAT),

	.FPGA_I2C_SCLK	(FPGA_I2C_SCLK),
	
	.LEDR				()
);

endmodule