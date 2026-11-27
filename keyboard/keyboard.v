// Default key it watches is the spacebar
module keyboard (
	// Inputs
	CLOCK_50,
	reset,
	enable,
	
	// Bidirectionals
	PS2_CLK,
 	PS2_DAT,
	
	// Outputs
	keys_pressed,
	error
);

/*****************************************************************************
 *                             Port Declarations                             *
 *****************************************************************************/
// Inputs
input		CLOCK_50;
input		reset;
input		enable;

// Bidirectionals
inout		PS2_CLK;
inout		PS2_DAT;

// Outputs
output	keys_pressed;
output	error;

/*****************************************************************************
 *                              Internal Modules                             *
 *****************************************************************************/
key_state_monitor spacebar_monitor(
	.CLOCK_50			(CLOCK_50),
	.reset				(reset),
	.enable				(enable),
	
	.ps2_data			(ps2_recv_data),
	.ps2_data_en		(ps2_recv_flag),
	
	.key_pressed		(keys_pressed)
);

PS2_Controller PS2_Controller(
	.CLOCK_50			(CLOCK_50),
	.reset				(reset),
	
	// We don't use this feature, so we ignore it 
	.the_command		(),
	.send_command		(),
	
	.PS2_CLK				(PS2_CLK),
	.PS2_DAT				(PS2_DAT),
	
	.command_was_sent	(),
	.error_communication_timed_out (error),

	.received_data		(ps2_recv_data),
	.received_data_en	(ps2_recv_flag)
);
endmodule