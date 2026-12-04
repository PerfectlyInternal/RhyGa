module game_logic #(
	parameter NUM_COLS,
	parameter MAX_NOTES_COLUMN,
	parameter SCORE_POSITION,
	parameter END_POSITION,
	parameter SCORE_BITS,
	parameter PERFECT_TOLERANCE,
	parameter GOOD_TOLERANCE,
	parameter BAD_TOLERANCE
) (
	clock,
	resetn,
	keysn,
	note_col,
	note_idx,
	note_active,
	note_pos,
	note_speed,
	score
);
/* --- Parameters --- */
localparam COL_BITS = $clog2(NUM_COLS);
localparam IDX_BITS = $clog2(MAX_NOTES_COLUMN);
localparam POS_BITS = $clog2(END_POSITION);
localparam SPEED_BITS = POS_BITS - 1;
localparam RANK_BITS = 2;

/* --- Ports --- */
input clock;
input resetn;

input [3:0] keysn;

input [COL_BITS-1:0] note_col;
input [IDX_BITS-1:0] note_idx;

output wire note_active;
output wire [POS_BITS-1:0] note_pos;
output wire [SPEED_BITS-1:0] note_speed;

output reg [SCORE_BITS-1:0] score;

/* --- Internal wires & registers --- */
wire clock_1KHz;

wire any_pressed;
wire playing;

wire [NUM_COLS-1:0] 					score_ens;
wire [(NUM_COLS*RANK_BITS)-1:0] scores;
wire [NUM_COLS-1:0]					note_actives;
wire [(NUM_COLS*POS_BITS)-1:0] 	note_poss;
wire [(NUM_COLS*SPEED_BITS)-1:0] note_speeds;

reg [NUM_COLS-1:0] 					spawn_notes;
reg [(NUM_COLS*SPEED_BITS)-1:0] 	spawn_note_speeds;

reg  [15:0] next_note_msec_count;
wire 			next_note_rollover;

reg  [9:0]					next_note_addr;
wire [31:0]					next_note_data;
wire [15:0]					next_note_time;
wire [SPEED_BITS-1:0]	next_note_speed;
wire [COL_BITS-1:0]		next_note_col;

wire [NUM_COLS-1:0] keyne;  // need to convert on/off keys to falling edges

reg [2:0] state, state_D;

/* --- Wire assignments --- */
assign any_pressed = keysn != 'b1111;
assign playing = (state == PLAY);

assign note_active =	note_actives[note_col];
assign note_pos = 	note_poss[(note_col+1)*POS_BITS-1 -: POS_BITS];
assign note_speed =	note_speeds[(note_col+1)*SPEED_BITS-1 -: SPEED_BITS];

assign next_note_rollover = next_note_msec_count >= next_note_time;

assign next_note_time	=	next_note_data[15:0];
assign next_note_speed	=	next_note_data[15+SPEED_BITS:16];
assign next_note_col		=	next_note_data[15+SPEED_BITS+COL_BITS : 16+SPEED_BITS];

/* --- FSM state declaration --- */
localparam RESET = 0, MAIN_MENU = 1, PLAY = 2, SPAWN = 3, SWAIT1 = 4, SWAIT2 = 5, SCORE = 6, GAME_OVER = 7;

/* --- FSM state updates --- */
always @(*) begin
    case (state)
        RESET:     state_D = PLAY;
        MAIN_MENU: state_D = any_pressed ? PLAY : MAIN_MENU;
        PLAY:      state_D = score_ens > 0 ? SCORE : next_note_rollover ? SPAWN : PLAY;
		  SCORE:		 state_D = PLAY;
        SPAWN:     state_D = SWAIT1; // wait for ram to read out so the new timing is accurate
		  SWAIT1:	 state_D = SWAIT2;
		  SWAIT2:	 state_D = PLAY;
        GAME_OVER: state_D = GAME_OVER;
        default:   state_D = RESET;
    endcase
end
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
			score					 	<= 0;
			spawn_notes        	<= 0;
			spawn_note_speeds 	<= 0;
			next_note_msec_count <= 0;
			next_note_addr     	<= 0;
		end
		PLAY: begin
			spawn_notes <= 0;
			if (clock_1KHz)
				next_note_msec_count <= next_note_msec_count + 1'b1;
		end
		SPAWN: begin
			if (next_note_addr < 32)
				next_note_addr <= next_note_addr + 1'b1;
			else
				next_note_addr <= 0;
		end
		SWAIT2: begin
			next_note_msec_count <= 0;
			spawn_notes[next_note_col] <= 1'b1;
			spawn_note_speeds[(next_note_col+1)*SPEED_BITS-1 -: SPEED_BITS] <= next_note_speed;
		end
		SCORE: begin
			spawn_notes <= 0;
			for (i = 0; i < NUM_COLS; i = i + 1) begin
				if (score_ens[i] && scores[(i+1)*RANK_BITS-1 -: RANK_BITS] > 0)
					// 2x score per rank, starting at 0x10 for BAD and up to 0x40 for perfect
					score = score + (8 << scores[(i+1)*RANK_BITS-1 -: RANK_BITS]);
			end
		end
		default: ;
	endcase
end
		
/* --- Modules --- */
// 1 KHz counter
clock_counter #(
	.bits (16),
	.n		(16'd50000)
) C1 (
	.clock	 (clock),
	.resetn	 (resetn),
	.enable	 (1'b1),
	.rollover (clock_1KHz),
	.Q			 ()
);

note_loader note_loader (
	.clock	(clock),
	.address	(next_note_addr),
	.q			(next_note_data)
);

genvar n;
generate
	for (n = 0; n < NUM_COLS; n = n + 1) begin : cols
		neg_edge_det (
			.clock	(clock),
			.sig		(keysn[NUM_COLS-1-n]),
			.ne		(keyne[n])
		);
		
		note_column #(
			.MAX_NOTES				(MAX_NOTES_COLUMN),
			.END_POSITION			(END_POSITION),
			.SCORE_POSITION		(SCORE_POSITION),
			.PERFECT_TOLERANCE	(PERFECT_TOLERANCE),
			.GOOD_TOLERANCE		(GOOD_TOLERANCE),
			.BAD_TOLERANCE			(BAD_TOLERANCE),
			.RANK_BITS				(2),
			.MISS						(2'b00),
			.BAD						(2'b01),
			.GOOD						(2'b10),
			.PERFECT					(2'b11)
		) col (
			.clock				(clock),
			.resetn				(resetn),
			.enable				(playing),
			.spawn_note			(spawn_notes[n]),
			.spawn_note_speed	(spawn_note_speeds[(n+1)*SPEED_BITS-1 -: SPEED_BITS]),
			.key					(keyne),
			.note_idx			(note_idx),
			.note_active		(note_actives[n]),
			.note_pos			(note_poss[(n+1)*POS_BITS-1 -: POS_BITS]),
			.note_speed			(note_speeds[(n+1)*SPEED_BITS-1 -: SPEED_BITS]),
			.score_en			(score_ens[n]),
			.score				(scores[(n+1)*RANK_BITS-1 -: RANK_BITS])
		);
	end
endgenerate
endmodule