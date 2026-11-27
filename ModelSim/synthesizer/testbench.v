`timescale 1ns / 1ps

module testbench ( );

	parameter CLOCK_PERIOD = 10;

	reg Clk, enable;
    reg [1:0] shape;
    reg [18:0] period;
	wire [31:0] audio_out;

	initial begin
		Clk <= 1'b0;
	end // initial
	always @ (*)
	begin : Clock_Generator
		#((CLOCK_PERIOD) / 2) Clk <= ~Clk;
	end
	initial begin
		enable <= 0; shape <= 2'b00; period <= 19'b0;
		#20 shape <= 2'b01; period <= 19'b0000000000000100000;
		#20 enable <= 1;
	end // initial

	tone_generator U1 (
        .CLOCK_50   (Clk),
        .enable     (enable),
        .shape      (shape),
        .period     (period),
        .audio_out  (audio_out)
    );

endmodule
