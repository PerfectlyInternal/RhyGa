module game_logic #(
	// Number of columns
	parameter NUM_COLS = 2,
	// Maximum number of notes in column
	parameter MAX_NOTES_COLUMN = 4,
	// At what point the note should be off screen
	parameter END_POSITION = 320
) (
	clock,
	resetn,
	keys,
	note_addr,
	note_pos
);
/* --- Parameters --- */
localparam COL_BITS = $clog2(NUM_COLS);
localparam IDX_BITS = $clog2(MAX_NOTES_COLUMN);
localparam POSITION_BITS = $clog2(END_POSITION);

/* --- Ports --- */
input clock;
input resetn;

input [3:0] keys;

input [COL_BITS+IDX_BITS-1:0] note_addr;

output wire [POSITION_BITS-1:0] note_pos;

/* --- Internal wires & registers --- */
wire any_pressed;
wire playing;

wire note_col;
wire note_idx;

reg [2:0] state, state_D;

/* --- Wire assignments --- */
assign any_pressed = keys != 'b1111;
assign playing = state == PLAY;

assign note_col = note_addr[COL_BITS+IDX_BITS-1 -: COL_BITS];
assign note_idx = note_addr[IDX_BITS-1:0];

/* --- FSM state declaration --- */
parameter RESET = 0, MAIN_MENU = 1, PLAY = 2, GAME_OVER = 3;

/* --- FSM state updates --- */
always @(*)
	case (state)
		RESET:		state_D <= MAIN_MENU;
		MAIN_MENU:	state_D <= any_pressed ? PLAY : MAIN_MENU;
		PLAY:			state_D <= PLAY;
		GAME_OVER:	state_D <= GAME_OVER;
	endcase

/* --- FSM Flip Flop --- */
always @(posedge clock)
	if (~resetn)
		state <= RESET;
	else
		state <= state_D;

/* --- FSM output updates --- */
always @(*)
	case (state)
		RESET: ;
		MAIN_MENU: ;
		PLAY: ;
		GAME_OVER: ;
	endcase
		
/* --- Modules --- */
genvar n;
generate
	for (n = 0; n < NUM_COLS; n = n + 1) begin : cols
		reg spawn_note;
		reg [POSITION_BITS-1:0] spawn_note_speed;
		wire [POSITION_BITS-1:0] note_pos;
		wire score_en;
		wire [1:0] score;
		
		note_column #(
			.MAX_NOTES	(MAX_NOTES_COLUMN)
		) col (
			.clock				(clock),
			.resetn				(resetn),
			.enable				(playing),
			.spawn_note			(spawn_note),
			.spawn_note_speed	(spawn_note_speed),
			.key					(keys[n]),
			.note_addr			(note_idx),
			.note_pos			(note_pos),
			.score_en			(score_en),
			.score				(score)
		);
	end
endgenerate
endmodule