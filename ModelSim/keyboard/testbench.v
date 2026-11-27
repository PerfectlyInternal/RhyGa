`timescale 1ns / 1ps

module testbench ( );

	parameter CLOCK_PERIOD = 10;

	reg Clk, reset, ps2_data_en;
    reg [7:0] ps2_data;
	wire out;

	initial begin
		Clk <= 1'b0;
	end // initial
	always @ (*)
	begin : Clock_Generator
		#((CLOCK_PERIOD) / 2) Clk <= ~Clk;
	end
	initial begin
		reset <= 1; ps2_data <= 0; ps2_data_en <= 0;
		#20 reset <= 0;
        #20 ps2_data <= 2'h29;
        #20 ps2_data_en <= 1;
        #10 ps2_data <= 0; ps2_data_en <= 0;
        #100 ps2_data <= 2'hf0;
        #10 ps2_data_en <= 1;
        #10 ps2_data <= 0; ps2_data_en <= 0;
	end // initial

	key_state_monitor U1 (
        .CLOCK_50    (Clk),
        .reset       (reset),
        .ps2_data    (ps2_data),
	    .ps2_data_en (ps2_data_en),
	    .key_pressed (out)
    );

endmodule
