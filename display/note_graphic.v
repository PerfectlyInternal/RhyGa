/* Extension of the rectangle module that can handle moving around and erasing behind itself */
module note_graphic #(
	 parameter RESOLUTION="320x240",
    // specify the number of bits needed for an X (column) pixel coordinate on the VGA display
    parameter nX = 9,
    // specify the number of bits needed for a Y (row) pixel coordinate on the VGA display
    parameter nY = 8,
	 // default color depth
	 parameter COLOR_DEPTH = 9,
	 // erasure color
    parameter ALT = {COLOR_DEPTH{1'b0}},
	 // object's width and height
	 parameter WIDTH = 60, HEIGHT = 40,
	 // number of 50 MHz cycles between updates
	 parameter updateSpeed = 26'd1000000
) (
	clock,
	resetn,
	enable,
	x,
	y,
	speed,
	color,
	VGA_x,
	VGA_y,
	VGA_color,
	VGA_write,
	done
);
/* --- Ports --- */
input clock;
input resetn;
input enable;

input [nX-1:0] x;
input [nY-1:0] y;
input [nY-1:0] speed;
input [COLOR_DEPTH-1:0] color;

output wire [nX-1:0] VGA_x;
output wire [nY-1:0] VGA_y;
output wire [COLOR_DEPTH-1:0] VGA_color;
output wire VGA_write;

output wire done;

/* --- Internal wires & registers --- */
wire draw_done;

reg rect_enable;

reg [nY-1:0]				draw_y;
reg [COLOR_DEPTH-1:0]	draw_color;

reg [2:0] state, state_D;

/* --- Wire assignments --- */
assign done = (state == DONE);

/* --- FSM state declaration --- */
parameter IDLE = 0, ERASE = 1, START = 2, DRAW = 3, DONE = 4;

/* --- FSM state updates --- */
always @(*)
	case (state)
		IDLE:  begin
			if (!enable)
				state_D = IDLE;
			else if (speed == 0)
				state_D = DONE;
			else if (y >= HEIGHT + speed)
				state_D = ERASE;
			else
				state_D = START;
		end
		ERASE: state_D <= draw_done ? START : ERASE;
		START: state_D <= DRAW;
		DRAW:	 state_D <= draw_done ? DONE : DRAW;
		DONE:	 state_D <= DONE;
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
		IDLE:  begin rect_enable <= 0; draw_color <= ALT;	 draw_y <= y - HEIGHT - speed; end
		// Erase trailing pixels
		ERASE: begin
			rect_enable <= 1; draw_color <= ALT;	 draw_y <= y - HEIGHT - speed; end
		// Draw leading pixels
		START: begin rect_enable <= 0; draw_color <= color; draw_y <= y; end
		DRAW:	 begin rect_enable <= 1; draw_color <= color; draw_y <= y; end
		DONE:	 begin rect_enable <= 0; draw_color <= color; draw_y <= y; end
	endcase

/* --- Modules --- */
rectangle rectangle (
	.clock		(clock),
	.resetn		(resetn),
	.enable		(rect_enable),
	
	.x				(x),
	.y				(draw_y),
	.w				(WIDTH),
	.h				(speed),
	.color		(draw_color),
	
	.VGA_x		(VGA_x),
	.VGA_y		(VGA_y),
	.VGA_color	(VGA_color),
	.VGA_write	(VGA_write),
	
	.done			(draw_done)
);

endmodule
