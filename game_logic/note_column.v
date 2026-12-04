module note_column #(
	// Maximum number of notes in column
	parameter MAX_NOTES = 4,
	// At what point the note should be off screen
	parameter END_POSITION = 240,
	// At what point the notes should be possible to score
	parameter SCORE_POSITION = 200,
	// Error thresholds for scoring
	parameter PERFECT_TOLERANCE = 10,
	parameter GOOD_TOLERANCE = 25,
	parameter BAD_TOLERANCE = 50,
	// Number of bits needed to represent score
	parameter SCORE_BITS = 2,
	// Scoring outputs
	parameter MISS = 0,
	parameter BAD = 1,
	parameter GOOD = 2,
	parameter PERFECT = 3
) (
	clock,
	resetn,
	enable,
	spawn_note,
	spawn_note_speed,
	key,
	note_idx,
	note_pos,
	note_speed,
	score_en,
	score
);
/* --- Local parameters --- */
localparam MAX_NOTES_BITS = $clog2(MAX_NOTES);
localparam POSITION_BITS = $clog2(END_POSITION);

/* --- Ports --- */
input clock;
input resetn;
input enable;

input spawn_note;
input [POSITION_BITS-1:0] spawn_note_speed;

input key; // should be pulled high for 1 clock cycle every time the player presses the key

// I/O to get note positions for drawing
input [MAX_NOTES_BITS-1:0] note_idx;
output [POSITION_BITS-1:0] note_pos;
output [POSITION_BITS-1:0] note_speed;

output reg score_en; // pulled high when there is a score to be added
output reg [SCORE_BITS-1:0] score; // outputs the scoring state

/* --- Internal wires & registers --- */
wire clock_50Hz;

wire [MAX_NOTES_BITS-1:0] first_inactive_note;
wire [MAX_NOTES_BITS-1:0] lowest_note;

wire [POSITION_BITS-1:0] lowest_note_error;

wire [MAX_NOTES*POSITION_BITS-1:0] note_positions;
wire [MAX_NOTES-1:0] note_dones;

reg [MAX_NOTES*POSITION_BITS-1:0] note_speeds;
reg [MAX_NOTES-1:0] note_restarts;
reg [MAX_NOTES-1:0] note_starts;

reg [MAX_NOTES_BITS-1:0]	n_active_notes;
reg [MAX_NOTES-1:0] 			active_notes;
reg [(MAX_NOTES*MAX_NOTES_BITS)-1:0] note_order;

reg [2:0] state, state_D;

/* --- Wire assignments --- */
assign lowest_note = note_order[MAX_NOTES_BITS-1:0];
assign lowest_note_error = note_positions[(lowest_note+1)*POSITION_BITS-1 -: POSITION_BITS] - SCORE_POSITION;

assign note_pos = note_positions[(note_idx+1)*POSITION_BITS-1 -: POSITION_BITS];
assign note_speed = note_speeds[(note_idx+1)*POSITION_BITS-1 -: POSITION_BITS];

/* --- FSM state declaration --- */
localparam RESET = 0, IDLE = 1, RUN = 2, SPAWN = 3, SCORE = 4;

/* --- FSM state updates --- */
always @(*)
	case (state)
		RESET:	state_D <= IDLE;
		IDLE:		state_D <= enable ? RUN : IDLE;
		RUN:		state_D <= spawn_note ? SPAWN : key ? SCORE : RUN;
		SPAWN:	state_D <= RUN;
		SCORE:	state_D <= RUN;
	endcase

/* --- FSM Flip Flop --- */
always @(posedge clock)
	if (~resetn)
		state <= RESET;
	else
		state <= state_D;

/* --- FSM output updates --- */
integer i, j;
	always @(posedge clock)
		score_en <= 0;
	case (state)
		RESET: begin
				// Reset everything
				active_notes <= 0;
				n_active_notes <= 0;
				score_en <= 0; 
				score <= 0; 
				note_order <= 0; 
				note_speeds <= 0;
				for (i = 0; i < MAX_NOTES; i = i + 1) begin
					note_restarts[i] <= 1;
					note_starts[i] <= 0;
				end
			end
		IDLE:	;
		RUN: begin
				// Is the lowest note a miss?
				if (active_notes[lowest_note] & note_dones[lowest_note]) begin
					score_en <= 1;
					score <= MISS;
					active_notes[lowest_note] <= 0;
					note_order <= note_order[(MAX_NOTES*MAX_NOTES_BITS)-1:MAX_NOTES_BITS];
					n_active_notes <= n_active_notes - 1;
				end
				// Reset all inactive notes
				for (j = 0; j < MAX_NOTES; j = j + 1) begin
					if (~active_notes[j]) begin
						note_restarts[j] <= 1;
						note_starts[j] <= 0;
					end
				end
			end
		SPAWN: begin
				// Find first inactive note and spawn it
				note_speeds[(first_inactive_note+1)*POSITION_BITS-1 -: POSITION_BITS] <= spawn_note_speed;
				note_restarts[first_inactive_note] <= 0;
				note_starts[first_inactive_note] <= 1;
				active_notes[first_inactive_note] <= 1;
				note_order[((n_active_notes+1)*MAX_NOTES_BITS)-1 -: MAX_NOTES_BITS] <= first_inactive_note;
				n_active_notes <= n_active_notes + 1;
			end
		SCORE: begin
				// Did the player score any notes?
				if (n_active_notes > 0) begin
					score_en <= 1;
					if (lowest_note_error < BAD_TOLERANCE) begin
						if (lowest_note_error < PERFECT_TOLERANCE)
							score <= PERFECT;
						else if (lowest_note_error < GOOD_TOLERANCE)
							score <= GOOD;
						else
							score <= BAD;
						active_notes[lowest_note] <= 0;
						// shift note order down
						note_order[((MAX_NOTES-1)*MAX_NOTES_BITS)-1:0] <= note_order[(MAX_NOTES*MAX_NOTES_BITS)-1:MAX_NOTES_BITS];
						n_active_notes <= n_active_notes - 1;
					end else
						score <= MISS;
				end
			end
	endcase

/* --- Modules --- */
prio_encoder #(
	.in_bits	(MAX_NOTES)
) U0 (
	.clock(clock),
	.in	(~active_notes),
	.out	(first_inactive_note)
);

clock_counter #(
	.bits (20),
	// 50Hz counter
	.n		(1_000_000)
) C1 (
	.clock	 (clock),
	.resetn	 (resetn),
	.enable	 (1),
	.rollover (clock_50Hz),
	.Q			 ()
);

genvar n;
generate
	for (n = 0; n < MAX_NOTES; n = n + 1) begin : notes		
		note_logic #(
			.END_POSITION	(END_POSITION)
		) note (
			.clock	(clock),
			.resetn	(resetn),
			.restart	(note_restarts[n]),
			.start	(note_starts[n]),
			.step		(clock_50Hz),
			.speed	(note_speeds[(n+1)*POSITION_BITS-1 -: POSITION_BITS]),
			.done		(note_dones[n]),
			.position(note_positions[(n+1)*POSITION_BITS-1 -: POSITION_BITS])
		);
	end
endgenerate

endmodule
