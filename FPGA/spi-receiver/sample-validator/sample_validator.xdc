# Internal 100 MHz clock. The parent design supplies board and interface timing.
create_clock -name clk -period 10.000 [get_ports clk]
