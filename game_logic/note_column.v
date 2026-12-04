module note_column #(
	parameter MAX_NOTES,
	parameter END_POSITION,
	parameter SCORE_POSITION,
	parameter PERFECT_TOLERANCE,
	parameter GOOD_TOLERANCE,
	parameter BAD_TOLERANCE,
	parameter RANK_BITS,
	parameter MISS, BAD, GOOD, PERFECT
) (
	clock,
	resetn,
	enable,
	spawn_note,
	spawn_note_speed,
	key,
	note_idx,
	note_active,
	note_pos,
	note_speed,
	score_en,
	score
);
/* --- Local parameters --- */
localparam MAX_NOTES_BITS = $clog2(MAX_NOTES);
localparam POS_BITS = $clog2(END_POSITION);
localparam SPEED_BITS = POS_BITS - 1;

/* --- Ports --- */
input clock;
input resetn;
input enable;

input spawn_note;
input [SPEED_BITS-1:0] spawn_note_speed;

input key; // should be pulled high for 1 clock cycle every time the player presses the key

// I/O to get note positions for drawing
input [MAX_NOTES_BITS-1:0] note_idx;
output 							note_active;
output [POS_BITS-1:0] 		note_pos;
output [SPEED_BITS-1:0] 	note_speed;

output reg score_en; // pulled high when there is a score to be added
output reg [RANK_BITS-1:0] score; // outputs the scoring state

/* --- Internal wires & registers --- */
wire clock_50Hz;

wire [MAX_NOTES_BITS-1:0] first_inactive_note;

wire	[MAX_NOTES-1:0]				note_dones;
wire	[MAX_NOTES*POS_BITS-1:0]	note_positions;
reg	[MAX_NOTES*SPEED_BITS-1:0]	note_speeds;

reg [MAX_NOTES_BITS-1:0]					n_active_notes;
reg [MAX_NOTES-1:0] 							active_notes;

reg [2:0] state, state_D;

/* --- Wire assignments --- */
assign note_active =	active_notes[note_idx];
assign note_pos	 =	note_positions[(note_idx+1)*POS_BITS-1 -: POS_BITS];
assign note_speed  =	note_speeds[(note_idx+1)*SPEED_BITS-1 -: SPEED_BITS];

/* --- FSM state declaration --- */
localparam RESET = 0, IDLE = 1, RUN = 2, SWAIT1 = 3, SWAIT2 = 4, SPAWN = 5, SCORE = 6;

/* --- FSM state updates --- */
always @(*)
	case (state)
		RESET:	state_D <= IDLE;
		IDLE:		state_D <= enable ? RUN : IDLE;
		RUN:		state_D <= key ? SCORE : spawn_note ? SWAIT1 : RUN;
		SWAIT1:	state_D <= SWAIT2; // wait for ram to read out
		SWAIT2:	state_D <= SPAWN;  // so that we spawn the right note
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
integer i;
always @(posedge clock) begin
	case (state)
		RESET: begin
			active_notes <= 0;
			n_active_notes <= 0;
			score_en <= 0;
			score <= 0;
			note_speeds <= 0;
		end
		IDLE:	begin
			score_en <= 0;
			score <= 0;
		end
		RUN: begin
			score_en <= 1'b0;
			for (i = 0; i < MAX_NOTES; i = i + 1) begin
				if (active_notes[i] & note_dones[i]) begin
					active_notes[i] <= 1'b0;
					n_active_notes <= n_active_notes - 1;
				end
			end
		end
		SPAWN: begin
			// Find first inactive note and spawn it
			note_speeds[(first_inactive_note+1)*SPEED_BITS-1 -: SPEED_BITS] <= spawn_note_speed;
			active_notes[first_inactive_note] <= 1'b1;
			n_active_notes <= n_active_notes + 1'b1;
		end
		SCORE: begin
			// Did the player score any notes?
			if (n_active_notes > 0) begin
				score_en <= 1'b1;
				for (i = 0; i < MAX_NOTES; i = i + 1) begin
					if (note_positions[(i+1)*POS_BITS-1 -: POS_BITS] - SCORE_POSITION < BAD_TOLERANCE) begin
						active_notes[i] <= 1'b0;
						n_active_notes <= n_active_notes - 1;
						if (note_positions[(i+1)*POS_BITS-1 -: POS_BITS] - SCORE_POSITION < PERFECT_TOLERANCE)
							score <= PERFECT;
						else if (note_positions[(i+1)*POS_BITS-1 -: POS_BITS] - SCORE_POSITION < GOOD_TOLERANCE)
							score <= GOOD;
						else
							score <= BAD;
					end else
						score <= MISS;
				end
			end else
				score_en <= 1'b0;
		end
	endcase
end

/* --- Modules --- */
prio_encoder U0 (
	.clock(clock),
	.in	(~active_notes),
	.out	(first_inactive_note)
);

clock_counter #(
	.bits (20),
	// 50 Hz counter
	.n		(20'd1000000)
) C1 (
	.clock	 (clock),
	.resetn	 (resetn),
	.enable	 (1'b1),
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
			.resetn	(active_notes[n]),
			.step		(clock_50Hz),
			.speed	(note_speeds[(n+1)*SPEED_BITS-1 -: SPEED_BITS]),
			.done		(note_dones[n]),
			.position(note_positions[(n+1)*POS_BITS-1 -: POS_BITS])
		);
	end
endgenerate

endmodule