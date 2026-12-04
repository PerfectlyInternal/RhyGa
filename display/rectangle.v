/* Module that draws a rectangle on screen when enabled */
module rectangle #(
    // specify the number of bits needed for an X (column) pixel coordinate on the VGA display
    parameter RES_X = 320,
    // specify the number of bits needed for a Y (row) pixel coordinate on the VGA display
    parameter RES_Y = 240,
	 // default to low color depth
	 parameter COLOR_DEPTH = 9
) (
	clock,
	resetn,
	enable,
	
	x, y,
	w, h,
	color,
	
	VGA_x, VGA_y,
	VGA_color, VGA_write,
	
	done
);
/* --- Local parameters --- */
localparam nX = $clog2(RES_X);
localparam nY = $clog2(RES_Y);

/* --- Ports --- */
input clock;
input resetn;
input enable;

input [nX-1:0] x, w;
input [nY-1:0] y, h;
input [8:0]		color;

output wire				VGA_write;
output wire [8:0]		VGA_color;
output wire	[nX-1:0]	VGA_x;
output wire [nY-1:0]	VGA_y;

output wire done;

/* --- Internal wires & registers --- */
wire [nX-1:0] XC;
wire [nY-1:0] YC;

wire done_row, done_rect;

reg Lxc, Lyc;
reg Exc, Eyc;
reg write;
reg [2:0] state, state_D;

/* --- Wire assignments --- */
assign VGA_write = write;
assign VGA_x = x + XC;
assign VGA_y = y + YC;
assign VGA_color = color;

assign done_row = (XC >= w);// | (y + YC >= RES_Y);
assign done_rect = (YC >= h);// | (y + YC >= RES_Y);

assign done = (state == DONE);

/* --- FSM state declaration --- */
localparam IDLE = 0, START = 1, START_ROW = 2, RUN = 3, END_ROW = 4, DONE = 5;

/* --- FSM state updates --- */
always @(*)
	case (state)
		IDLE: 		state_D <= enable ? START : IDLE;
		START:		state_D <= START_ROW;
		START_ROW:	state_D <= RUN;
		RUN:			state_D <= done_row ? END_ROW : RUN;
		END_ROW:		state_D <= done_rect ? DONE : START_ROW;
		DONE:			state_D <= DONE;
	endcase

/* --- FSM Flip Flop --- */
always @(posedge clock)
	if (~resetn | ~enable)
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
	.bits(nX)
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
	.bits(nY)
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
