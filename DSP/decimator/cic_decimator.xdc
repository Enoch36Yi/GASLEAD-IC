# 100 MHz CIC internal timing, independent of board I/O.
create_clock -name clk -period 10.000 [get_ports clk]
