module neg_edge_det (
	clock,
	sig,
	ne
);
	input clock, sig;
	output ne;
	
	reg sig_dly;
	
	always@(posedge clock) begin
		sig_dly <= sig;
	end
	
	assign ne = ~sig & sig_dly;
endmodule

module prio_encoder #(
	parameter in_bits = 8
) (
	clock,
	in,
	out
);
	localparam out_bits=$clog2(in_bits);

	input wire clock;
	input wire [(in_bits-1):0] in;
	wor [(out_bits-1):0] mid;
	output reg [(out_bits-1):0] out;
	
	always @(posedge clock)
		out <= mid;

	genvar gi, gj;
	generate
		for(gi = 0; gi < in_bits; gi = gi + 1 ) begin : bi_gen
			for(gj = 0; gj < out_bits; gj = gj + 1 ) begin : bj_gen
				if (gi[gj]) begin
					assign mid[gj] = in[gi];
				end
			end
		end
	endgenerate
endmodule

module clock_counter #(
	parameter bits = 32,
	parameter n 	= 50000000
) (clock, resetn, enable, rollover, Q);
	input clock;
	input resetn;
	input enable;

	output reg [bits-1:0] Q;	
	output wire rollover = (Q == 0);
	
	always @(posedge clock) begin
		if (~resetn)
			Q <= 0;
		else if (enable)
			if (Q >= n)
				Q <= 0;
			else
				Q <= Q + 1;
	end
endmodule

module regn #(
    parameter bits = 8
) (R, Resetn, E, Clock, Q);
    input [bits-1:0] R;
    input Resetn, E, Clock;
    output reg [bits-1:0] Q;

    always @(posedge Clock)
        if (!Resetn)
            Q <= 0;
        else if (E)
            Q <= R;
endmodule

// up/down counter with reset, enable, and load controls
module updown_counter #(
	parameter bits = 8
) (
	clock,
	resetn,
	enable,
	load,
	updown,
	R,
	Q
);
	input clock;
	input resetn;
	input enable;
	input load;
	input updown;
	
	input [bits-1:0] R;
   
	output reg [bits-1:0] Q;
	
	always @ (posedge clock)
		if (~resetn)
			Q <= 0;
		else if (load)
			Q <= R;
		else if (enable)
			if (updown)
				Q <= Q + 1;
			else
				Q <= Q - 1;
endmodule

// syncronizer, implemented as two FFs in series
module sync(D, Resetn, Clock, Q);
    input wire D;
    input wire Resetn, Clock;
    output reg Q;

    reg Qi; // internal node

    always @(posedge Clock)
        if (Resetn == 0) begin
            Qi <= 1'b0;
            Q <= 1'b0;
        end
        else begin
            Qi <= D;
            Q <= Qi;
        end
endmodule

module hex7seg (hex, display);
    input wire [3:0] hex;
    output reg [6:0] display;

    /*
     *       0  
     *      ---  
     *     |   |
     *    5|   |1
     *     | 6 |
     *      ---  
     *     |   |
     *    4|   |2
     *     |   |
     *      ---  
     *       3  
     */
    always @ (hex)
        case (hex)
            4'h0: display = 7'b1000000;
            4'h1: display = 7'b1111001;
            4'h2: display = 7'b0100100;
            4'h3: display = 7'b0110000;
            4'h4: display = 7'b0011001;
            4'h5: display = 7'b0010010;
            4'h6: display = 7'b0000010;
            4'h7: display = 7'b1111000;
            4'h8: display = 7'b0000000;
            4'h9: display = 7'b0011000;
            4'hA: display = 7'b0001000;
            4'hB: display = 7'b0000011;
            4'hC: display = 7'b1000110;
            4'hD: display = 7'b0100001;
            4'hE: display = 7'b0000110;
            4'hF: display = 7'b0001110;
        endcase
endmodule