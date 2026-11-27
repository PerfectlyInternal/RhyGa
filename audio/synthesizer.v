module synthesizer(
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

	// Outputs
	AUD_XCK,
	AUD_DACDAT,

	FPGA_I2C_SCLK,
	
	LEDR
);

/*****************************************************************************
 *                           Parameter Declarations                          *
 *****************************************************************************/
 
/*****************************************************************************
 *                             Port Declarations                             *
 *****************************************************************************/
// Inputs
input			CLOCK_50;
input [3:0]	KEY;
input [9:0]	SW;

input			AUD_ADCDAT;

// Bidirectionals
inout 		AUD_BCLK;
inout 		AUD_ADCLRCK;
inout 		AUD_DACLRCK;

inout 		FPGA_I2C_SDAT;

// Outputs
output		AUD_XCK;
output		AUD_DACDAT;

output		FPGA_I2C_SCLK;

output [9:0] LEDR;

/*****************************************************************************
 *                 Internal Wires and Registers Declarations                 *
 *****************************************************************************/
// Wires
wire reset = ~KEY[0];
wire enable = SW[9];

wire				audio_out_allowed;
wire	[31:0]	audio_out; // Only one channel, no L/R
wire				write_audio_out;

wire	[31:0]	ch1_out;
wire	[31:0]	ch2_out;

wire	[31:0]	note_data;
wire	[19:0]	note_tone  = note_data[19:0];
wire	[9:0]		note_time  = note_data[29:20];
wire	[1:0]		note_shape = note_data[31:30];

// Registers
reg	[31:0]	note_address;

reg	[31:0]	msec_timer;
reg	[15:0]	msec_cnt;

/*****************************************************************************
 *                             Sequential Logic                              *
 *****************************************************************************/

always @(posedge CLOCK_50) begin
	if(reset) begin
		note_address <= 0;
		msec_cnt <= 0;
		msec_timer <= 0;
	end
	if(enable) begin
		if(msec_cnt >= 50000) begin
			msec_cnt <= 0;
			if(msec_timer >= note_time) begin
				if (note_address >= 6) note_address <= 0;
				else note_address <= note_address + 1;
				msec_timer <= 0;
			end else msec_timer <= msec_timer + 1;
		end else msec_cnt <= msec_cnt + 1;
	end
end

/*****************************************************************************
 *                            Combinational Logic                            *
 *****************************************************************************/

assign LEDR[3:0]			= note_address[3:0];
assign audio_out 			= ch1_out;
assign write_audio_out	= audio_out_allowed;

/*****************************************************************************
 *                              Internal Modules                             *
 *****************************************************************************/

note_loader note_loader (
	.clock	(CLOCK_50),
	.address	(note_address),
	.data		( ),
	.wren		(1'b0),
	.q			(note_data)
);
 
tone_generator channel_1 (
	.CLOCK_50	(CLOCK_50),
	.enable		(SW[9]),
	.shape		(note_shape),
	.period		(note_tone),
	.audio_out	(ch1_out)
);

tone_generator channel_2 (
	.CLOCK_50	(CLOCK_50),
	.enable		(SW[0]),
	.shape		(2'b01),
	.period		({SW[3:1], 15'd3000}),
	.audio_out	(ch2_out)
);

Audio_Controller Audio_Controller (
	// Inputs
	.CLOCK_50						(CLOCK_50),
	.reset							(reset),

	.clear_audio_in_memory		(),
	.read_audio_in					(),
	
	.clear_audio_out_memory		(),
	.left_channel_audio_out		(audio_out),
	.right_channel_audio_out	(audio_out),
	.write_audio_out				(write_audio_out),

	.AUD_ADCDAT						(AUD_ADCDAT),

	// Bidirectionals
	.AUD_BCLK						(AUD_BCLK),
	.AUD_ADCLRCK					(AUD_ADCLRCK),
	.AUD_DACLRCK					(AUD_DACLRCK),

	// Outputs
	.audio_in_available			(),
	.left_channel_audio_in		(),
	.right_channel_audio_in		(),

	.audio_out_allowed			(audio_out_allowed),

	.AUD_XCK							(AUD_XCK),
	.AUD_DACDAT						(AUD_DACDAT)
);

avconf #(.USE_MIC_INPUT(0)) avc (
	.FPGA_I2C_SCLK	(FPGA_I2C_SCLK),
	.FPGA_I2C_SDAT	(FPGA_I2C_SDAT),
	.CLOCK_50		(CLOCK_50),
	.reset			(reset)
);
	
endmodule