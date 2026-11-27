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
   parameter [COLOR_DEPTH-1:0] judge_color = 9'b111101000; // yellow
   
   reg write, Lxc, Lyc, Exc, Eyc;  // drawing control signals
   wire [nX-1:0] line_x, N1_x, N2_x;
	wire [nY-1:0] line_y, N1_y, N2_y;
   wire line_write, N1_write, N2_write;
	reg [nX-1:0] MUX_x;
	reg [nY-1:0] MUX_y;
   wire [COLOR_DEPTH-1:0] line_color, N1_color, N2_color;
	reg [COLOR_DEPTH-1:0] MUX_color;
   reg MUX_write;
   wire req_line, req_1, req_2;
   reg gnt_line, gnt_1, gnt_2;
   reg go_1, go_2; // start falling the note, controlled by rhythm counter
   reg [1:0] y_Q, Y_D;             // FSM

   wire game_end = SW[1]; // placeholder, link to rhythm logic afterwards

   wire caught_1, caught_2, hit_1, hit_2;
   wire reset_ani_1, reset_ani_2;

   wire [15:0] score;
	wire [15:0] the_score;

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
//   assign go_1 = go & SW[0];
//   assign go_2 = go & !SW[0];

   assign caught_1 = (catch_action & ( line_y - N1_y <= 30 | N1_y - line_y <= 30)) ? 1 : 0;
   assign caught_2 = (catch_action & ( line_y - N2_y <= 30 | N2_y - line_y <= 30)) ? 1 : 0;

   assign hit_1 = (N1_y == Y_size) ? 1 : 0;
   assign hit_2 = (N2_y == Y_size) ? 1 : 0;

   // track the score
   assign the_score = (caught_1 | caught_2) ? 50 : 0; // if caught then score + 50
   regn add_score (score + the_score, Resetn, caught_1 | caught_2, Clock, score);

   assign reset_ani_1 = (caught_1 | hit_1) ? 1 : 0;
   assign reset_ani_2 = (caught_2 | hit_2) ? 1 : 0;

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
       MUX_x = N1_x; MUX_y = N1_y; MUX_color = N1_color;
       case (y_Q)
           A:  ;
           B:  begin gnt_1 = 1'b1; MUX_write = N1_write; 
                     MUX_x = N1_x; MUX_y = N1_y; MUX_color = N1_color; end
           C:  begin gnt_2 = 1'b1; MUX_write = N2_write; 
                     MUX_x = N2_x; MUX_y = N2_y; MUX_color = N2_color; end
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
   line line01 (Resetn, CLOCK_50, gnt_line, judge_color, req_line, line_x, line_y, line_color, line_write);
       defparam line01.RESOLUTION = RESOLUTION;
       defparam line01.nX = nX;
       defparam line01.nY = nY;
       defparam line01.COLOR_DEPTH = COLOR_DEPTH;

   // instantiate Note #1
   note N1 (Resetn, reset_ani_1, CLOCK_50, gnt_1, go_1, note_color, req_1, N1_x, 
   N1_y, N1_color, N1_write);
       defparam N1.RESOLUTION = RESOLUTION;
       defparam N1.nX = nX;
       defparam N1.nY = nY;
       defparam N1.COLOR_DEPTH = COLOR_DEPTH;
   
   // instantiate Note #2
   note N2 (Resetn, reset_ani_2, CLOCK_50, gnt_2, go_2, note_color, req_2, N2_x, 
   N2_y, N2_color, N2_write);
       defparam N2.RESOLUTION = RESOLUTION;
       defparam N2.nX = nX;
       defparam N2.nY = nY;
       defparam N2.COLOR_DEPTH = COLOR_DEPTH;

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

