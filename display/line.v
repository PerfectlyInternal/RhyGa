module line #(
    parameter nX = 9,
    parameter nY = 8,
    parameter COLOR_DEPTH = 9,
	 // location of the line 
    parameter X_INIT = 0, Y_INIT = 200,
	 // line's width and height
	 parameter WIDTH = 9'd340, HEIGHT = 8'd4
) (
	clock,
	resetn,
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

input [COLOR_DEPTH-1:0] color;

output wire [nX-1:0] VGA_x;
output wire [nY-1:0] VGA_y;
output wire [COLOR_DEPTH-1:0] VGA_color;
output wire VGA_write;

output wire done;

/* --- Modules --- */
rectangle rectangle (
	.clock	(clock),
	.resetn	(resetn),	
	.x			(X_INIT),
	.y			(Y_INIT),
	.w			(WIDTH),
	.h			(HEIGHT),
	.color	(color),
	.VGA_x	(VGA_x),
	.VGA_y	(VGA_y),
	.VGA_color	(VGA_color),
	.VGA_write	(VGA_write),
	.done		(done)
);

endmodule
