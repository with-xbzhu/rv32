# Clock
create_clock -name sys_clk \
    -period 10.0 \
    [get_ports clk]

# Clock uncertainty
set_clock_uncertainty 0.1 [get_clocks sys_clk]

# Clock transition
set_clock_transition 0.1 [get_clocks sys_clk]