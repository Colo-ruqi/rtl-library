#set_property PACKAGE_PIN N14 [get_ports i_rst]
#set_property IOSTANDARD LVCMOS33 [get_ports i_rst]
#
#set_property PACKAGE_PIN E11 [get_ports i_clk_p]
#set_property PACKAGE_PIN D11 [get_ports i_clk_n]
#set_property IOSTANDARD LVDS_25 [get_ports i_clk_p]
#set_property IOSTANDARD LVDS_25 [get_ports i_clk_n]
#
#set_property DIFF_TERM TRUE [get_ports i_clk_p]
#set_property DIFF_TERM TRUE [get_ports i_clk_n]
#set_property IBUF_LOW_PWR FALSE [get_ports i_clk_p]
#set_property IBUF_LOW_PWR FALSE [get_ports i_clk_n]
#
#
#set_property PACKAGE_PIN E16 [get_ports i_rxd_p]
#set_property PACKAGE_PIN D16 [get_ports i_rxd_n]
#set_property IOSTANDARD LVDS_25 [get_ports i_rxd_p]
#set_property IOSTANDARD LVDS_25 [get_ports i_rxd_n]
#
#set_property DIFF_TERM TRUE [get_ports i_rxd_p]
#set_property DIFF_TERM TRUE [get_ports i_rxd_n]
#set_property IBUF_LOW_PWR FALSE [get_ports i_rxd_p]
#set_property IBUF_LOW_PWR FALSE [get_ports i_rxd_n]
#
#
#create_clock -period 8.000 -name i_lvds_clk_0 -waveform {0.000 4.000} [get_ports i_clk_p]
