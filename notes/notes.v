module notes(
	// Inputs
	CLOCK_50,
	KEY,
	
	// Outputs
	LEDR
);

/*****************************************************************************
 *                           Parameter Declarations                          *
 *****************************************************************************/
 
/*****************************************************************************
 *                             Port Declarations                             *
 *****************************************************************************/
 
// Inputs
input 		CLOCK_50;
input [3:0] KEY;

// Outputs
output [9:0] LEDR;

/*****************************************************************************
 *                 Internal Wires and Registers Declarations                 *
 *****************************************************************************/
// Wires
wire reset = ~KEY[0];

// Registers

/*****************************************************************************
 *                             Sequential Logic                              *
 *****************************************************************************/

always @(posedge CLOCK_50) begin

end

// Objective: load a series of notes from memory and move them down a line
// For now, since VGA and PS2 is hard, lets just move the notes down the LEDs and 
// use KEY[3] as the click
endmodule