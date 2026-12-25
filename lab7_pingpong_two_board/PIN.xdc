# Clock (100 MHz - EGO-XZ7 手冊表2: Y9)
set_property PACKAGE_PIN Y9 [get_ports clk]
set_property IOSTANDARD LVCMOS25 [get_ports clk]
create_clock -period 10.000 [get_ports clk]

# Reset & Player Select (手冊表15: BTNC = P16, SW0 = F22)
set_property -dict {PACKAGE_PIN P16 IOSTANDARD LVCMOS25} [get_ports {rst}]
set_property -dict {PACKAGE_PIN F22 IOSTANDARD LVCMOS25} [get_ports {player}]

# Buttons (手冊表15: BTND = R16, BTNU = T18)
set_property -dict {PACKAGE_PIN R16 IOSTANDARD LVCMOS25} [get_ports {button[0]}]
set_property -dict {PACKAGE_PIN T18 IOSTANDARD LVCMOS25} [get_ports {button[1]}]

# LEDs (手冊表15: LED0~LED7 = T22~U14)
set_property -dict {PACKAGE_PIN T22 IOSTANDARD LVCMOS25} [get_ports {led[0]}]
set_property -dict {PACKAGE_PIN T21 IOSTANDARD LVCMOS25} [get_ports {led[1]}]
set_property -dict {PACKAGE_PIN U22 IOSTANDARD LVCMOS25} [get_ports {led[2]}]
set_property -dict {PACKAGE_PIN U21 IOSTANDARD LVCMOS25} [get_ports {led[3]}]
set_property -dict {PACKAGE_PIN V22 IOSTANDARD LVCMOS25} [get_ports {led[4]}]
set_property -dict {PACKAGE_PIN W22 IOSTANDARD LVCMOS25} [get_ports {led[5]}]
set_property -dict {PACKAGE_PIN U19 IOSTANDARD LVCMOS25} [get_ports {led[6]}]
set_property -dict {PACKAGE_PIN U14 IOSTANDARD LVCMOS25} [get_ports {led[7]}]


set_property PACKAGE_PIN Y10 [get_ports {link_io}]
set_property IOSTANDARD LVCMOS25 [get_ports {link_io}]
set_property PULLDOWN true [get_ports {link_io}]