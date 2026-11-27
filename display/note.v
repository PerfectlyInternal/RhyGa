module note #(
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
	 parameter XDIM = 60, YDIM = 40,
	 // default location of the line 
    parameter Y_INIT = 9'd0, X_INIT = 9'd130
) (Resetn, reset_ani, Clock, gnt, go, color, req, VGA_x, VGA_y, VGA_color, VGA_write);

    // state codes
    parameter A = 4'b0000, B = 4'b0001, C = 4'b0010, D = 4'b0011,
              E = 4'b0100, F = 4'b0101, G = 4'b0110, H = 4'b0111,
              I = 4'b1000, J = 4'b1001, K = 4'b1010, L = 4'b1011,
              M = 4'b1100;

    input wire Resetn, Clock;
    input wire reset_ani;  // set to 1 when the note need to be send back to 
                            // idling state
    input wire gnt;  // set to 1 when this note is selected for VGA display
    input wire go;  // set to 1 when the note is permitted to start falling from idling state
    input wire [COLOR_DEPTH-1:0] color; // used when setting the color
    output reg req; // note sets this request to 1 when it wants to be displayed
	output wire [nX-1:0] VGA_x;                 // pixel x coordinate output
	output wire [nY-1:0] VGA_y;                 // pixel y coordinate ouput
	output wire [COLOR_DEPTH-1:0] VGA_color;    // pixel color output
    output wire VGA_write;                      // control output to write a pixel

	wire [nX-1:0] X, X0, XC;    // used to traverse the note's width
	wire [nY-1:0] Y, Y0, YC;    // used to traverse the note's height
    reg Lx, Ly, Ey, Lxc, Lyc, Exc, Eyc; // load and enable signals for the object's 
                                        // location (x,y) and the counters that traverse 
                                        // the object's pixels (XC, YC)

    // slow counter algorithm that controls the falling speed
    reg [25:0] slow_counter;
    wire sync;
    parameter updateSpeed = 26'd25000000;

    reg erase;    // erase is used to erase the object.
    reg [3:0] y_Q, Y_D; // FSM for controlling drawing/erasing of the object
    reg write;          // used to write to a pixel

    assign X0 = X_INIT;
    assign Y0 = Y_INIT;

    // note x location never changes
    UpDn_count U2 (X0, Clock, Resetn, 1'b0, Lx, 1'b0, X);   
        defparam U2.n = nX;

    wire Ydir = 1'b1; // note always falls (moves +y)

    // note falling
    UpDn_count U1 (Y0, Clock, Resetn, Ey, Ly, Ydir, Y);  
        defparam U1.n = nY;

    UpDn_count U3 ({nX{1'd0}}, Clock, Resetn, Exc, Lxc, 1'b1, XC); // object column counter
        defparam U3.n = nX;
    UpDn_count U4 ({nY{1'd0}}, Clock, Resetn, Eyc, Lyc, 1'b1, YC); // object row counter
        defparam U4.n = nY;

    assign VGA_x = X0 + XC;                          // pixel x coordinate
    assign VGA_y = Y0 + YC;                          // pixel y coordinate
    assign VGA_color = erase == 0 ? color : ALT;     // pixel color to draw/erase
    assign VGA_write = write;                       // pixel write control

    // slow counter
    assign sync = (slow_counter == 26'b0);

    always @ (posedge Clock)
        if (!Resetn)
            slow_counter <= updateSpeed;
        else if (sync)
            slow_counter <= updateSpeed;
        else 
            slow_counter <= slow_counter - 1;

    // FSM Algorithm:
    // 1. draw object
    // 2. wait for object's delay time
    // 3. request to draw, wait for grant
    // 4. erase object (maintain request)
    // 5. move object, check for boundary conditions (maintain request)
    // 6. draw object (maintain request)
    // 7. release request, goto 2.

    always @ (*)
        case (y_Q)
            A:  Y_D = B;                        // initialize counters, registers

            B:  if (XC != XDIM-1) Y_D = B;      // initial draw, done once
                else Y_D = C;
            C:  if (YC != YDIM-1) Y_D = B;
                else Y_D = D;

            D:  if (!sync | !gnt) Y_D = D; // wait for note's delay time & grant
                else Y_D = E;

            E:  if (XC != XDIM-1) Y_D = E;      // erase the object
                else Y_D = F;
            F:  if (YC != YDIM-1) Y_D = E;
                else Y_D = G;

            G:  Y_D = H;

            H:  if (XC != XDIM-1) Y_D = H;
                else Y_D = I;
            I:  if (YC != YDIM-1) Y_D = H;
                else Y_D = J;

            J: Y_D = D;

            K:  if (reset_ani) Y_D = L;   // erase the note
                else if (go) Y_D = D;  // start falling the note
                else Y_D = K;
            
            L:  if (XC != XDIM-1) Y_D = L; // erase the note when cleared from screen
                else Y_D = M;
            M:  if (YC != YDIM-1) Y_D = L;
                else Y_D = K;
            
            default: Y_D = A;
        endcase

    always @ (*)
    begin
        // default assignments
        Lx = 1'b0; Ly = 1'b0; Lxc = 1'b0; Lyc = 1'b0; Exc = 1'b0; Eyc = 1'b0; 
        erase = 1'b0; write = 1'b0; Ey = 1'b0; req = 1'b0;
        case (y_Q)
            A:  begin Lx = 1'b1; Ly = 1'b1; Lxc = 1'b1; Lyc = 1'b1; end // initialization

            B:  begin Exc = 1'b1; write = 1'b1; end   // color a pixel, incr XC
            C:  begin Lxc = 1'b1; Eyc = 1'b1; end     // reload XC, incr YC

            D:  begin req = 1'b1; Lyc = 1'b1; end // load YC, request a drawing cycle

            // erase the object
            E:  begin req = 1'b1; Exc = 1'b1; erase = 1'b1; write = 1'b1; end
            F:  begin req = 1'b1; Lxc = 1'b1; Eyc = 1'b1; end

            // move the object
            G:  begin req = 1'b1; Ey = 1'b1; Lyc = 1'b1; end

            // draw the object
            H:  begin req = 1'b1; Exc = 1'b1; write = 1'b1; end
            I:  begin req = 1'b1; Lxc = 1'b1; Eyc = 1'b1; end
            J:  Lyc = 1'b1; // reload YC, and release the request

            K: begin req = 1'b1; Lyc = 1'b1; Ly = 1'b1; Lx = 1'b1; end

            L: begin req = 1'b1; Exc = 1'b1; erase = 1'b1; write = 1'b1; end
            M: begin req = 1'b1; Lxc = 1'b1; Eyc = 1'b1; end
        endcase
    end

    // FSM FFs 
    always @(posedge Clock)
        if (Resetn == 0)
            y_Q <= A;
        else
            y_Q <= Y_D;

endmodule
