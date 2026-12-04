module note_logic #(
	// At what point the note should be off screen
	parameter END_POSITION = 360
) (
	clock,
	resetn,
	restart,
	start,
	step,
	speed,
	done,
	position
);
/* --- Local parameters --- */
localparam POSITION_BITS = $clog2(END_POSITION);

/* --- Ports --- */
input clock;
input resetn;

input restart; // pull high to put the note back at the start
input start; // pull high to start moving the note
input step; // pull high to allow the note to take a step

input [POSITION_BITS-1:0] speed; // how many pixels the note steps each time

output wire done; // pulled high when note reaches end

output reg [POSITION_BITS-1:0] position; // current position of the note

/* --- Internal wires & registers --- */
reg [1:0] state, state_D;

/* --- Wire assignments --- */
assign done = state == DONE;

/* --- FSM state declaration --- */
parameter IDLE = 0, RUN = 1, DONE = 2;

/* --- FSM state updates --- */
always @(*)
	case (state)
		IDLE:	state_D <= start ? RUN : IDLE;
		RUN:	state_D <= position >= END_POSITION ? DONE : restart ? IDLE : RUN;
		DONE:	state_D <= restart ? IDLE : DONE;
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
		IDLE:	position <= 0;
		RUN: ;
		DONE:	position <= 0;
	endcase

	always @(posedge clock)
		case (state)
			RUN: if (step) position <= position + speed;
			default: ;
		endcase
endmodule
