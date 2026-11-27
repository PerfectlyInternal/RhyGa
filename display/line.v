module line #(
	 parameter RESOLUTION="320x240",
    // specify the number of bits needed for an X (column) pixel coordinate on the VGA display
    parameter nX = 9,
    // specify the number of bits needed for a Y (row) pixel coordinate on the VGA display
    parameter nY = 8,
	 // default to low color depth
    parameter COLOR_DEPTH = 9,
	 // location of the line 
    parameter X_INIT = 0,   // (RESOLUTION == "640x480") ? 10'd439 : ((RESOLUTION == "320x240") ?  9'd219 : 8'd109),
    parameter Y_INIT = 200, // (RESOLUTION == "640x480") ? 9'd239 : ((RESOLUTION == "320x240") ?  8'd119 : 7'd59),
	 // erasure color
    parameter ALT = {COLOR_DEPTH{1'b0}},
	 // line's width and height
	 parameter XDIM = 9'd320, YDIM = 8'd4
) (Resetn, Clock, gnt, color, req, VGA_x, VGA_y, VGA_color, VGA_write);

    // state codes
	parameter A = 4'b0000, B = 4'b0001, C = 4'b0010, D = 4'b0011,
				 E = 4'b0100, F = 4'b0101, G = 4'b0110;

   input  wire Resetn, Clock;
   input  wire gnt;  // set to 1 when this note is selected for VGA display
   input  wire [COLOR_DEPTH-1:0] color; // used when setting the color
   output reg req; // note sets this request to 1 when it wants to be displayed
	output wire [nX-1:0] VGA_x;                 // pixel x coordinate output
	output wire [nY-1:0] VGA_y;                 // pixel y coordinate ouput
	output wire [COLOR_DEPTH-1:0] VGA_color;    // pixel color output
   output wire VGA_write;                      // control output to write a pixel

	wire [nX-1:0] X, XC;    // used to traverse the note's width
	wire [nY-1:0] Y, YC;    // used to traverse the note's height
   
	reg Lxc, Lyc; // load and enable signals for the object's 
	reg Exc, Eyc; // location (x,y) and the counters that traverse 
                 // the object's pixels (XC, YC)

   reg [3:0] y_Q, Y_D; // FSM for controlling drawing/erasing of the object
   reg write;          // used to write to a pixel

   assign X = X_INIT;
   assign Y = Y_INIT;

   UpDn_count #(.bits(nX)) U1 (0, Clock, Resetn, Exc, Lxc, 1, XC); // line column counter
   UpDn_count #(.bits(nY)) U2 (0, Clock, Resetn, Eyc, Lyc, 1, YC); // line row counter

   assign VGA_x = X + XC;    // pixel x coordinate
   assign VGA_y = Y + YC;    // pixel y coordinate
   assign VGA_color = color; // pixel color to draw/erase
   assign VGA_write = write; // pixel write control

   // FSM Algorithm:
   // 1. draw object
   // 2. request to draw, wait for grant
   // 3. move object, check for boundary conditions (maintain request)
   // 4. draw object (maintain request)
   // 5. release request, goto 2.

   always @ (*)
        case (y_Q)
            A:  Y_D = B;                  // initialize counters, registers

            B:  if (XC != 320-1) Y_D = B; // initial draw, done once
                else Y_D = C;
            C:  if (YC != 4-1) Y_D = B;
                else Y_D = D;

            D:  if (!gnt) Y_D = D;        // wait for the grant
                else Y_D = E;

            E:  if (XC != 320-1) Y_D = F; // draw object
                else Y_D = E;
            F:  if (YC != 4-1) Y_D = F;
                else Y_D = G;
            G:  Y_D = D;
            
            default: Y_D = A;
        endcase

    always @ (*)
    begin
        // default assignments
        Lxc = 0; Lyc = 0;
		  Exc = 0; Eyc = 0;
		  write = 0; req = 0;
        case (y_Q)
            A:  begin Lxc = 1; Lyc = 1; end   // initialization, load zeros

            B:  begin Exc = 1; write = 1; end // color a pixel, increment XC
            C:  begin Lxc = 1; Eyc = 1; end   // reload XC, increment YC at end of row

            D:  begin req = 1; Lxc = 1; Lyc = 1; end   // load XC and YC, request a drawing cycle

            E:  begin req = 1; Exc = 1; write = 1; end // color a pixel, increment XC
            F:  begin req = 1; Lxc = 1; Eyc = 1; end   // reload XC, increment YC at end of row

            G:  begin Lxc = 1; Lyc = 1; end // reload XC and YC, and release the request
        endcase
    end

    // FSM FFs 
    always @(posedge Clock)
        if (Resetn == 0)
            y_Q <= A;
        else
            y_Q <= Y_D;

endmodule
