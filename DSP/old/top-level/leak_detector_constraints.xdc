# Top-level 100 MHz clock target. Use this clock constraint once for the shared clk port.
create_clock -name clk -period 10 [get_ports clk]
