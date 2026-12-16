# de2_115.sdc - Terasic DE2-115 50 MHz board clock constraint
create_clock -name clk50 -period 20.000 [get_ports CLOCK_50]
derive_clock_uncertainty
