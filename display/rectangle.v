/* Module that draws a rectangle on screen when enabled */
module rectangle #(
    parameter RES_X, RES_Y,
	 parameter COLOR_DEPTH
) (
	clock,
	resetn,
	x, y,
	w, h,
	color,
	VGA_x, VGA_y,
	VGA_color,
	VGA_write,
	done
);
/* --- Local parameters --- */
localparam X_BITS = $clog2(RES_X);
localparam Y_BITS = $clog2(RES_Y);

/* --- Ports --- */
input clock;
input resetn;

input [X_BITS-1:0] x;
input [Y_BITS  :0] y; // secret extra bit for out-of-bounds logic (allows for negative values even!)
input [X_BITS-1:0] w;
input [Y_BITS-1:0] h;

input [COLOR_DEPTH-1:0]	color;

output wire						VGA_write;
output wire [8:0]				VGA_color;
output wire	[X_BITS-1:0]	VGA_x;
output wire [Y_BITS-1:0]	VGA_y;

output wire done;

/* --- Internal wires & registers --- */
wire [X_BITS-1:0] XC;
wire [Y_BITS-1:0] YC;
wire [Y_BITS  :0] yYC; // spooky extra bit like before

wire done_row, done_rect;

reg Lxc, Lyc;
reg Exc, Eyc;
reg write;
reg [2:0] state, state_D;

/* --- Wire assignments --- */
assign yYC = y + YC;
assign VGA_write = ~yYC[Y_BITS] & write; // dont draw out of bounds since it loops around and looks bad
assign VGA_x = x + XC;
assign VGA_y = y + YC;
assign VGA_color = color;

assign done_row = (XC >= w);
assign done_rect = (YC >= h);

assign done = (state == DONE);

/* --- FSM state declaration --- */
localparam IDLE = 0, START = 1, START_ROW = 2, RUN = 3, END_ROW = 4, DONE = 5;

/* --- FSM state updates --- */
always @(*)
	case (state)
		IDLE: 		state_D <= ~resetn ? IDLE : START;
		START:		state_D <= START_ROW;
		START_ROW:	state_D <= RUN;
		RUN:			state_D <= done_row ? END_ROW : RUN;
		END_ROW:		state_D <= done_rect ? DONE : START_ROW;
		DONE:			state_D <= DONE;
	endcase

/* --- FSM Flip Flop --- */
always @(posedge clock)
	if (~resetn)
		state <= IDLE;
	else
		state <= state_D;

/* --- FSM output updates --- */
always @(*)
	case (state)
		IDLE: 		begin Lxc <= 1; Lyc <= 1; Exc <= 0; Eyc <= 0; write <= 0; end
		START: 		begin Lxc <= 1; Lyc <= 1; Exc <= 1; Eyc <= 0; write <= 0; end
		START_ROW:	begin Lxc <= 0; Lyc <= 0; Exc <= 1; Eyc <= 0; write <= 1; end
		RUN:			begin Lxc <= 0; Lyc <= 0; Exc <= 1; Eyc <= 0; write <= 1; end
		END_ROW: 	begin Lxc <= 1; Lyc <= 0; Exc <= 1; Eyc <= 1; write <= 0; end
		DONE:			begin Lxc <= 1; Lyc <= 1; Exc <= 0; Eyc <= 0; write <= 0; end
	endcase

/* --- Modules --- */
updown_counter #(
	.bits(X_BITS)
) xc_counter (
	.clock	(clock),
	.resetn	(resetn),
	.enable	(Exc),
	.load		(Lxc),
	.updown	(1),
	.R			(0),
	.Q			(XC)
);

updown_counter #(
	.bits(Y_BITS)
) yc_counter (
	.clock	(clock),
	.resetn	(resetn),
	.enable	(Eyc),
	.load		(Lyc),
	.updown	(1),
	.R			(0),
	.Q			(YC)
);

endmodule
