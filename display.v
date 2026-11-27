/*
Date: Nov.27, 2026
Author: Lucy Li
Description: This code first displays the main page on the VGA output. By pressing KEY[1],
the game switches to the play page, where three objects are drawn: Judge line, Note1, Note2.
Note1 and Note2 falls off from the top to the bottom on the screen. Users can press KEY[3] to
catch the note when it passes the line. If it's a good catch then user gets +50 score. Total
score is displayed on HEX[3:0] in hexidecimal numbers. 
- In demo stage, to make a note fall again, you click KEY2. when SW[0] is ON, clicking KEY2 
gets the first note to fall; when SW[0] is OFF, clicking KEY2 gets the second note to fall.
- In demo stage, to go back to main page (simulating the end of game), you flip SW[1] to ON.
*/


module display(CLOCK_50, SW, KEY, LEDR, HEX3, HEX2, HEX1, HEX0, VGA_R, VGA_G, VGA_B,
                VGA_HS, VGA_VS, VGA_BLANK_N, VGA_SYNC_N, VGA_CLK);
    
    // Specify VGA resolution.
    parameter RESOLUTION = "320x240"; // "640x480" "320x240" "160x120"

    // default color depth. Specify a color in top.v
    parameter COLOR_DEPTH = 9; // 9 6 3

    // specify the number of bits needed for an X (column) pixel coordinate on the VGA display
    parameter nX = 9;
    // specify the number of bits needed for a Y (row) pixel coordinate on the VGA display
    parameter nY = 8;

    // FSM: manage grants for objects
    parameter A = 3'b000, B = 3'b001, C = 3'b010, D = 3'b011, E = 3'b100;

    input CLOCK_50;    
    input [9:0] SW;
    input [3:0] KEY;
    output [9:0] LEDR;
    output [6:0] HEX3, HEX2, HEX1, HEX0;
    output [7:0] VGA_R;
    output [7:0] VGA_G;
    output [7:0] VGA_B;
    output VGA_HS;
    output VGA_VS;
    output VGA_BLANK_N;
    output VGA_SYNC_N;
    output VGA_CLK;    

    parameter X_size = 9'd320, Y_size = 9'd240;

    // setup for game objects: note & line
    parameter note_width = 8'd60, note_height = 8'd30, 
        line_width = X_size, line_height = 8'd2, line_pos = 9'd200;

    parameter [COLOR_DEPTH-1:0] note_color = 9'b000100111; // blue
    parameter [COLOR_DEPTH-1:0] line_color = 9'b111101000; // yellow
    
    reg write, Lxc, Lyc, Exc, Eyc;  // drawing control signals
    wire [nX-1:0] line_x, O1_x, O2_x;
	wire [nY-1:0] line_y, O1_y, O2_y;
    wire line_write, O1_write, O2_write;
	reg [nX-1:0] MUX_x;
	reg [nY-1:0] MUX_y;
    wire [COLOR_DEPTH-1:0] line_color, 01_color, 02_color;
	reg [COLOR_DEPTH-1:0] MUX_color;
    reg MUX_write;
    wire req_line, req_1, req_2;
    reg gnt_line, gnt_1, gnt_2;
    reg go_1, go_2; // start falling the note, controlled by rhythm counter
    reg [1:0] y_Q, Y_D;             // FSM

    wire game_end = SW[1]; // placeholder, link to rhythm logic afterwards

    wire caught_1, caught_2, hit_1, hit_2;
    wire reset_ani_1, reset_ani_2;

    reg [15:0] score, the_score;

    // keys
    /*
    KEY0: Resetn
    KEY1: Go from main page to play page
    KEY2: placeholder for go_1 and go_2.
    KEY3: placeholder for catching the note, replace by keyboard afterwards
    */
    assign Resetn = KEY[0];
    wire switch_page, go, catch_action;

    sync S1 (~KEY[1], Resetn, CLOCK_50, switch_page);
    sync S2 (~KEY[2], Resetn, CLOCK_50, go);
    sync S3 (~KEY[3], Resetn, CLOCK_50, catch_action);


    // slow counter used to jump back to main page
    reg [25:0] second_counter;
    wire enable_1Hz = (second_counter == 26'b0);

    always @ (posedge CLOCK_50)
        if (!Resetn)
            second_counter <= 26'b10111110101111000010000000;
        else if (enable_1Hz)
            second_counter <= 26'b10111110101111000010000000;
        else 
            second_counter <= second_counter - 1;

    // testbench
    go_1 = go & SW[0];
    go_2 = go & !SW[0];

    caught_1 = (catch_action & ( line_y - 01_y <= 30 | 01_y - line_y <= 30)) ? 1 : 0;
    caught_2 = (catch_action & ( line_y - 02_y <= 30 | 02_y - line_y <= 30)) ? 1 : 0;

    hit_1 = (01_y == Y_size) ? 1 : 0;
    hit_2 = (02_y == Y_size) ? 1 : 0;

    // track the score
    the_score = (caught_1 | caught_2) ? 50 : 0; // if caught then score + 50
    regn add_score (score + the_score, Resetn, caught_1 | caught_2, Clock, score);

    reset_ani_1 = (caught_1 | hit_1) ? 1 : 0;
    reset_ani_2 = (caught_2 | hit_2) ? 1 : 0;

    // Agorithm: the FSM below uses an arbitration scheme to draw one object at a time, either
    // object 1 or object 2. Each object makes a request when it wants to be drawn, and then 
    // receives a grant when it is selected for display. The object releases its request when 
    // its drawing cycle is complete. A drawing cycle means that the object is erased from where
    // it was drawn "last time" and has moved to its new location and been drawn again.
    always @ (*)
        case (y_Q)
            A:  if (game_end & enable_1Hz) Y_D = E;  // goes back to main page when game ended
                else if (req_1) Y_D = B;          // see if note 1 wants to be drawn
                else if (req_2) Y_D = C;     // see if note 2 wants to be drawn
                else if (req_line) Y_D = D; // see if line wants to be drawn
                else Y_D = A;
            B:  if (req_1) Y_D = B;          // wait for note 1 drawing cycle
                else Y_D = A;
            C:  if (req_2) Y_D = C;          // wait for note 2 drawing cycle
                else Y_D = A;
            D:  if (req_line) Y_D = D;      // wait for line drawing cycle
                else Y_D = A;
            E:  if (switch_page) Y_D = A;   // see if uer want to start playing
                else Y_D = E;
            default:  Y_D = A;
        endcase

    // FSM outputs to drive the VGA display from note1, note2, or line
    always @ (*)
    begin
        // default assignments
        gnt_line = 1'b0; gnt_1 = 1'b0; gnt_2 = 1'b0; MUX_write = 1'b0;
        MUX_x = O1_x; MUX_y = O1_y; MUX_color = O1_color;
        case (y_Q)
            A:  ;
            B:  begin gnt_1 = 1'b1; MUX_write = O1_write; 
                      MUX_x = O1_x; MUX_y = O1_y; MUX_color = O1_color; end
            C:  begin gnt_2 = 1'b1; MUX_write = O2_write; 
                      MUX_x = O2_x; MUX_y = O2_y; MUX_color = O2_color; end
            D:  begin gnt_line = 1'b1; MUX_write = line_write;
                        MUX_x = line_x; MUX_y = line_y; MUX_color = line_color; end
            E:  ;
        endcase
    end

    // FSM state flip-flops
    always @(posedge CLOCK_50)
        if (Resetn == 0)   // wait until ready
            y_Q <= A;
        else
            y_Q <= Y_D;


    // instantiate Judge Line
    line line01 (Resetn, CLOCK_50, gnt_line, line_color, req_line, line_x, line_y, line_color, line_write);
        defparam line01.RESOLUTION = RESOLUTION;
        defparam line01.nX = nX;
        defparam line01.nY = nY;
        defparam line01.COLOR_DEPTH = COLOR_DEPTH;

    // instantiate Note #1
    note 01 (Resetn, reset_ani_1, CLOCK_50, gnt_1, go_1, note_color, req_1, 01_x, 
    01_y, 01_color, 01_write);
        defparam O1.RESOLUTION = RESOLUTION;
        defparam O1.nX = nX;
        defparam O1.nY = nY;
        defparam O1.COLOR_DEPTH = COLOR_DEPTH;
    
    // instantiate Note #2
    note 02 (Resetn, reset_ani_2, CLOCK_50, gnt_2, go_2, note_color, req_2, 02_x, 
    02_y, 02_color, 02_write);
        defparam O2.RESOLUTION = RESOLUTION;
        defparam O2.nX = nX;
        defparam O2.nY = nY;
        defparam O2.COLOR_DEPTH = COLOR_DEPTH;

    // display score
    hex7seg H3 (score[15:12], HEX3);
    hex7seg H2 (score[11:8], HEX2);
    hex7seg H1 (score[7:4], HEX1);
    hex7seg H0 (score[3:0], HEX0);

// connect to VGA controller
    vga_adapter VGA (
			.resetn(Resetn),
			.clock(CLOCK_50),
			.color(MUX_color),
			.x(MUX_x),
			.y(MUX_y),
			.write(MUX_write),
			.VGA_R(VGA_R),
			.VGA_G(VGA_G),
			.VGA_B(VGA_B),
			.VGA_HS(VGA_HS),
			.VGA_VS(VGA_VS),
			.VGA_BLANK_N(VGA_BLANK_N),
			.VGA_SYNC_N(VGA_SYNC_N),
			.VGA_CLK(VGA_CLK));
		defparam VGA.RESOLUTION = RESOLUTION;
		defparam VGA.COLOR_DEPTH = COLOR_DEPTH;


endmodule

module regn(R, Resetn, E, Clock, Q);
    parameter n = 8;
    input [n-1:0] R;
    input Resetn, E, Clock;
    output reg [n-1:0] Q;

    always @(posedge Clock)
        if (!Resetn)
            Q <= 0;
        else if (E)
            Q <= R;
endmodule

// up/down counter with reset, enable, and load controls
module UpDn_count (R, Clock, Resetn, E, L, UpDn, Q);
    parameter n = 8;
    input wire [n-1:0] R;
    input wire Clock, Resetn, E, L, UpDn;
    output reg [n-1:0] Q;

    always @ (posedge Clock)
        if (Resetn == 0)
            Q <= 0;
        else if (L == 1)
            Q <= R;
        else if (E)
            if (UpDn == 1)
                Q <= Q + 1'b1;
            else
                Q <= Q - 1'b1;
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

module note (Resetn, reset_ani, Clock, gnt, go, color, req, VGA_x, 
    VGA_y, VGA_color, VGA_write);
    // specify the number of bits needed for an X (column) pixel coordinate on the VGA display
    parameter nX = 9;
    // specify the number of bits needed for a Y (row) pixel coordinate on the VGA display
    parameter nY = 8;
    parameter COLOR_DEPTH = 9;        // default color depth

    parameter XDIM = 60, YDIM = 40; // object's width and height

    // default location of the line 
    parameter Y_INIT = 9'd0, X_INIT = 9'd130;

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
    assign sync = (large_counter == 26'b0);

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

            D:  begin req = 1'b1, Lyc = 1'b1 end; // load YC, request a drawing cycle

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

module line (Resetn, Clock, gnt, color, req, VGA_x, VGA_y, VGA_color, VGA_write);
    // specify the number of bits needed for an X (column) pixel coordinate on the VGA display
    parameter nX = 9;
    // specify the number of bits needed for a Y (row) pixel coordinate on the VGA display
    parameter nY = 8;
    parameter COLOR_DEPTH = 9;        // default to low color depth

    parameter XDIM = 320, YDIM = 2; // line's width and height

    // location of the line 
    parameter X_INIT = (RESOLUTION == "640x480") ? 10'd439 : 
                            ((RESOLUTION == "320x240") ?  9'd219 : 8'd109);
    parameter Y_INIT = (RESOLUTION == "640x480") ? 9'd239 : 
                            ((RESOLUTION == "320x240") ?  8'd119 : 7'd59);
    parameter ALT = {COLOR_DEPTH{1'b0}}; // erasure color

    // state codes
    parameter A = 4'b0000, B = 4'b0001, C = 4'b0010, D = 4'b0011,
              E = 4'b0100, F = 4'b0101, G = 4'b0110, H = 4'b0111,
              I = 4'b1000, J = 4'b1001;

    input wire Resetn, Clock;
    input wire gnt;  // set to 1 when this note is selected for VGA display
    input wire [COLOR_DEPTH-1:0] color; // used when setting the color
    output reg req; // note sets this request to 1 when it wants to be displayed
	output wire [nX-1:0] VGA_x;                 // pixel x coordinate output
	output wire [nY-1:0] VGA_y;                 // pixel y coordinate ouput
	output wire [COLOR_DEPTH-1:0] VGA_color;    // pixel color output
    output wire VGA_write;                      // control output to write a pixel

	wire [nX-1:0] X, XC;    // used to traverse the note's width
	wire [nY-1:0] Y, YC;    // used to traverse the note's height
    reg Lxc, Lyc, Exc, Eyc; // load and enable signals for the object's 
                                        // location (x,y) and the counters that traverse 
                                        // the object's pixels (XC, YC)

    reg [3:0] y_Q, Y_D; // FSM for controlling drawing/erasing of the object
    reg write;          // used to write to a pixel

    assign X = X_INIT;
    assign Y = Y_INIT;

    UpDn_count U3 ({nX{1'd0}}, Clock, Resetn, Exc, Lxc, 1'b1, XC); // line column counter
        defparam U3.n = nX;
    UpDn_count U4 ({nY{1'd0}}, Clock, Resetn, Eyc, Lyc, 1'b1, YC); // line row counter
        defparam U4.n = nY;

    assign VGA_x = X + XC;                          // pixel x coordinate
    assign VGA_y = Y + YC;                          // pixel y coordinate
    assign VGA_color = color;     // pixel color to draw/erase
    assign VGA_write = write;                       // pixel write control

    // FSM Algorithm:
    // 1. draw object
    // 2. request to draw, wait for grant
    // 3. move object, check for boundary conditions (maintain request)
    // 4. draw object (maintain request)
    // 5. release request, goto 2.

    always @ (*)
        case (y_Q)
            A:  Y_D = B;                        // initialize counters, registers

            B:  if (XC != XDIM-1) Y_D = B;      // initial draw, done once
                else Y_D = C;
            C:  if (YC != YDIM-1) Y_D = B;
                else Y_D = D;

            D:  if (!gnt) Y_D = D;      // wait for the grant
                else Y_D = E;

            E:  if (XC != XDIM-1) Y_D = F;      // draw object
                else Y_D = E;
            F:  if (YC != YDIM-1) Y_D = F;
                else Y_D = G;
            G:  Y_D = D;
            
            default: Y_D = A;
        endcase

    always @ (*)
    begin
        // default assignments
        Lxc = 1'b0; Lyc = 1'b0; Exc = 1'b0; Eyc = 1'b0; write = 1'b0; req = 1'b0;
        case (y_Q)
            A:  begin Lxc = 1'b1; Lyc = 1'b1; end // initialization

            B:  begin Exc = 1'b1; write = 1'b1; end   // color a pixel, incr XC
            C:  begin Lxc = 1'b1; Eyc = 1'b1; end     // reload XC, incr YC

            D:  begin req = 1'b1, Lyc = 1'b1 end; // load YC, request a drawing cycle

            // draw the object
            E:  begin req = 1'b1; Exc = 1'b1; write = 1'b1; end
            F:  begin req = 1'b1; Lxc = 1'b1; Eyc = 1'b1; end

            G:  Lyc = 1'b1; // reload YC, and release the request
        endcase
    end

    // FSM FFs 
    always @(posedge Clock)
        if (Resetn == 0)
            y_Q <= A;
        else
            y_Q <= Y_D;

endmodule