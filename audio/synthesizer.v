module synthesizer #(
	parameter STARTUP_DELAY = 0
) (
	clock,
	resetn,
	enable,

	AUD_ADCDAT,
	AUD_BCLK,
	AUD_ADCLRCK,
	AUD_DACLRCK,
	AUD_XCK,
	AUD_DACDAT,
	
	FPGA_I2C_SDAT,
	FPGA_I2C_SCLK,
	
	hex0, hex1
);
/* --- Ports --- */
input			clock;
input			resetn;
input			enable;

input			AUD_ADCDAT;

inout 		AUD_BCLK;
inout 		AUD_ADCLRCK;
inout 		AUD_DACLRCK;

inout 		FPGA_I2C_SDAT;

output		AUD_XCK;
output		AUD_DACDAT;

output		FPGA_I2C_SCLK;

output [6:0] 	hex0, hex1;

/* --- Internal wires & registers --- */
wire				audio_out_allowed;
wire	[31:0]	audio_out; // Only one channel, no L/R
wire				write_audio_out;

wire	[31:0]	ch1_out;
wire	[31:0]	ch2_out;

wire	[31:0]	note_data;
wire	[19:0]	note_tone  = note_data[19:0];
wire	[9:0]		note_time  = note_data[29:20];
wire	[1:0]		note_shape = note_data[31:30];

reg	[31:0]	note_address;

reg	[31:0]	msec_timer;
reg	[15:0]	msec_cnt;
reg				startup_delay_passed;

hex7seg H0 (msec_timer[12:9], hex0);
hex7seg H1 (msec_timer[8:5], hex1);

/* --- Sequential Logic --- */
always @(posedge clock) begin
	if(~resetn) begin
		note_address <= 0;
		msec_cnt <= 0;
		msec_timer <= 0;
		startup_delay_passed <= 0;
	end
	if(enable) begin
		if(msec_cnt >= 50000) begin
			msec_cnt <= 0;
			if (startup_delay_passed) begin
				if(msec_timer >= note_time) begin
					if (note_address >= 32) note_address <= 0;
					else note_address <= note_address + 1;
					msec_timer <= 0;
				end else msec_timer <= msec_timer + 1;
			end else if (msec_timer >= STARTUP_DELAY) begin
				startup_delay_passed <= 1;
				msec_timer <= 0;
			end else
				msec_timer <= msec_timer + 1;
		end else msec_cnt <= msec_cnt + 1;
	end
end

/* --- Wire assignments --- */
assign audio_out 			= ch1_out;
assign write_audio_out	= audio_out_allowed & startup_delay_passed;

/* --- Modules --- */
music_loader music_loader (
	.clock	(clock),
	.address	(note_address),
	.q			(note_data)
);
 
tone_generator channel_1 (
	.clock		(clock),
	.enable		(enable),
	.shape		(note_shape),
	.period		(note_tone),
	.audio_out	(ch1_out)
);

tone_generator channel_2 (
	.clock		(clock),
	.enable		(enable),
	.shape		(2'b01),
	.period		({18'd13000}),
	.audio_out	(ch2_out)
);

Audio_Controller Audio_Controller (
	.CLOCK_50						(clock),
	.reset							(~resetn),
	.clear_audio_in_memory		(),
	.read_audio_in					(),
	.clear_audio_out_memory		(),
	.left_channel_audio_out		(audio_out),
	.right_channel_audio_out	(audio_out),
	.write_audio_out				(write_audio_out),
	.AUD_ADCDAT						(AUD_ADCDAT),
	.AUD_BCLK						(AUD_BCLK),
	.AUD_ADCLRCK					(AUD_ADCLRCK),
	.AUD_DACLRCK					(AUD_DACLRCK),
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
	.CLOCK_50		(clock),
	.reset			(~resetn)
);
	
endmodule