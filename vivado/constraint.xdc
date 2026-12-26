# System clock: 100 MHz
create_clock -name sys_clk -period 10.000 [get_ports clk]

set_property PACKAGE_PIN Y9 [get_ports clk]
set_property PACKAGE_PIN H18 [get_ports rstn]
set_property PACKAGE_PIN G21 [get_ports irq_software]
set_property PACKAGE_PIN G20 [get_ports irq_external]
set_property PACKAGE_PIN U12 [get_ports uart_tx]