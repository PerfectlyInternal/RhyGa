onerror {resume}
quietly WaveActivateNextPane {} 0
add wave -noupdate -label Clk -radix binary /testbench/Clk
add wave -noupdate -label enable -radix binary /testbench/enable
add wave -noupdate -label shape -radix binary /testbench/shape
add wave -noupdate -label period -radix decimal /testbench/period
add wave -noupdate -divider Outputs
add wave -noupdate -label audio_out -radix decimal /testbench/audio_out
add wave -noupdate -divider Internals
add wave -noupdate -label sample -radix decimal /testbench/U1/sample
add wave -noupdate -label frequency_divider -radix unsigned /testbench/U1/frequency_divider
add wave -noupdate -label wave_portion -radix unsigned /testbench/U1/wave_portion
add wave -noupdate -label wave_side -radix binary /testbench/U1/wave_side
TreeUpdate [SetDefaultTree]
WaveRestoreCursors {{Cursor 1} {10000 ps} 0}
quietly wave cursor active 1
configure wave -namecolwidth 80
configure wave -valuecolwidth 38
configure wave -justifyvalue left
configure wave -signalnamewidth 0
configure wave -snapdistance 10
configure wave -datasetprefix 0
configure wave -rowmargin 4
configure wave -childrowmargin 2
configure wave -gridoffset 0
configure wave -gridperiod 1
configure wave -griddelta 40
configure wave -timeline 0
configure wave -timelineunits ns
update
WaveRestoreZoom {0 ps} {200 ns}
