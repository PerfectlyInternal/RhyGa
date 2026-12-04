module note_logic #(
	parameter END_POSITION
) (
	clock,
	resetn,
	step,
	speed,
	done,
	position
);
/* --- Local parameters --- */
localparam POS_BITS = $clog2(END_POSITION);
localparam SPEED_BITS = POS_BITS - 1;

/* --- Ports --- */
input clock;
input resetn; // pull low to reset to pos 0 and not moving
input step; // pull high to allow the note to take a step

input [SPEED_BITS-1:0] speed; // how many pixels the note steps each time. subtract an extra bit cuz its the magic oob bit from before

output wire done; // pulled high when note reaches end

output reg [POS_BITS-1:0] position; // current position of the note

/* --- Internal wires & registers --- */
reg [1:0] state, state_D;

/* --- Wire assignments --- */
assign done = (state == DONE);

/* --- FSM state declaration --- */
localparam IDLE = 0, RUN = 1, DONE = 2;

/* --- FSM state updates --- */
always @(*)
	case (state)
		IDLE:	state_D <= RUN;
		RUN:	state_D <= position >= END_POSITION ? DONE : RUN;
		DONE:	state_D <= DONE;
	endcase

/* --- FSM Flip Flop --- */
always @(posedge clock)
	if (~resetn)
		state <= IDLE;
	else
		state <= state_D;

/* --- FSM output updates --- */
always @(posedge clock)
	case (state)
		IDLE:	position <= 0;
		RUN:  if (step) position <= position + speed;
		DONE:	position <= 0;
	endcase
endmodule
