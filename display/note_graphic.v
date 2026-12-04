/* Extension of the rectangle module that can handle moving around and erasing behind itself */
module note_graphic #(
	 parameter RES_X, RES_Y,
	 parameter COLOR_DEPTH,
    parameter BG_COLOR,
	 parameter WIDTH, HEIGHT
) (
	clock,
	resetn,
	x, y,
	speed,
	color,
	VGA_x, VGA_y,
	VGA_color,
	VGA_write,
	done
);
/* --- Local parameters --- */
localparam X_BITS = $clog2(RES_X);
localparam Y_BITS = $clog2(RES_Y) + 1;
localparam SPEED_BITS = Y_BITS - 1;

/* --- Ports --- */
input clock;
input resetn;

input [X_BITS-1:0] x;
input [Y_BITS-1:0] y; // represents the *bottom* of the note, unlike how rectangles do it.
input [SPEED_BITS-1:0] speed;
input [COLOR_DEPTH-1:0] color;

output wire [X_BITS-1:0] VGA_x;
output wire [Y_BITS-1:0] VGA_y;
output wire [COLOR_DEPTH-1:0] VGA_color;
output wire VGA_write;

output wire done;

/* --- Internal wires & registers --- */
wire draw_done;

reg rect_enable;

reg [Y_BITS-1:0]			draw_y;
reg [COLOR_DEPTH-1:0]	draw_color;

reg [2:0] state, state_D;

/* --- Wire assignments --- */
assign done = (state == DONE);

/* --- FSM state declaration --- */
localparam IDLE = 0, ERASE = 1, START = 2, DRAW = 3, DONE = 4;

/* --- FSM state updates --- */
always @(*)
	case (state)
		IDLE: begin
			if (speed == 0)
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
	if (~resetn)
		state <= IDLE;
	else
		state <= state_D;

/* --- FSM output updates --- */
always @(*)
	case (state)
		IDLE:  begin rect_enable <= 0; draw_color <= BG_COLOR;	 draw_y <= y - HEIGHT - speed; end
		// Erase trailing pixels
		ERASE: begin rect_enable <= 1; draw_color <= BG_COLOR;	 draw_y <= y - HEIGHT - speed; end
		// Draw leading pixels
		START: begin rect_enable <= 0; draw_color <= color; draw_y <= y - speed; end
		DRAW:	 begin rect_enable <= 1; draw_color <= color; draw_y <= y - speed; end
		DONE:	 begin rect_enable <= 0; draw_color <= color; draw_y <= y - speed; end
	endcase

/* --- Modules --- */
rectangle #(
   .RES_X			(RES_X),
	.RES_Y			(RES_Y),
   .COLOR_DEPTH	(COLOR_DEPTH)
) rectangle (
	.clock		(clock),
	.resetn		(resetn & rect_enable),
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