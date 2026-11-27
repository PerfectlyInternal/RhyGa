module key_state_monitor #(parameter KEY_CODE = 'h29) (
	// Inputs
	CLOCK_50,
	reset,
	enable,
	
	ps2_data,
	ps2_data_en,
	
	// Outputs
	key_pressed
);

/*****************************************************************************
 *                             Port Declarations                             *
 *****************************************************************************/
// Inputs
input			CLOCK_50;
input			reset;
input			enable;

input	[7:0]	ps2_data;
input			ps2_data_en;

// Outputs
output		key_pressed;

// Registers
reg	[1:0]	state;

/*****************************************************************************
 *                           Constant Declarations                           *
 *****************************************************************************/
// states
localparam STATE_IDLE 		= 'b00;
localparam STATE_PRESSED	= 'b11;
localparam STATE_BREAKING	= 'b01;

// PS2 keyboards send this code before announcing that a key is unpressed
localparam BREAK_CODE		= 'hf0;

/*****************************************************************************
 *                         Finite State Machine(s)                           *
 *****************************************************************************/
always @(posedge CLOCK_50)
begin
	if (reset) begin
		state <= STATE_IDLE;
	end
	else if (ps2_data_en)
	begin
		case (state)
			STATE_IDLE:
				if (ps2_data == KEY_CODE)
					state <= STATE_PRESSED;
			STATE_PRESSED:
				if (ps2_data == BREAK_CODE)
					state <= STATE_BREAKING;
			STATE_BREAKING:
				if (ps2_data == KEY_CODE)
					state <= STATE_IDLE;
				else
					state <= STATE_PRESSED;
		endcase
	end
end

assign key_pressed = (state == STATE_PRESSED | state == STATE_BREAKING) & enable;

endmodule