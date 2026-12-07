# xc7k325tffg900-3

set_property PACKAGE_PIN AK4 [get_ports i_rst]
set_property IOSTANDARD LVCMOS15 [get_ports i_rst]

#more closer X0Y0
set_property PACKAGE_PIN AF22 [get_ports i_clk_p]
set_property PACKAGE_PIN AG23 [get_ports i_clk_n]
#demo location
#set_property PACKAGE_PIN L25 [get_ports i_clk_p]
#set_property PACKAGE_PIN K25 [get_ports i_clk_n]
set_property IOSTANDARD LVDS_25 [get_ports i_clk_p]
set_property IOSTANDARD LVDS_25 [get_ports i_clk_n]
set_property DIFF_TERM TRUE [get_ports i_clk_p]
set_property DIFF_TERM TRUE [get_ports i_clk_n]
create_clock -period 8.000 -name i_lvds_clk_0 -waveform {0.000 4.000} [get_ports i_clk_p]

set_property PACKAGE_PIN AE23 [get_ports {i_rxd_p[1]}]
set_property PACKAGE_PIN AF23 [get_ports {i_rxd_n[1]}]
set_property PACKAGE_PIN AD23 [get_ports {i_rxd_p[0]}]
set_property PACKAGE_PIN AE24 [get_ports {i_rxd_n[0]}]
set_property IOSTANDARD LVDS_25 [get_ports {i_rxd_p[1]}]
set_property IOSTANDARD LVDS_25 [get_ports {i_rxd_p[0]}]
set_property IOSTANDARD LVDS_25 [get_ports {i_rxd_n[1]}]
set_property IOSTANDARD LVDS_25 [get_ports {i_rxd_n[0]}]
set_property DIFF_TERM TRUE [get_ports {i_rxd_p[1]}]
set_property DIFF_TERM TRUE [get_ports {i_rxd_p[0]}]
set_property DIFF_TERM TRUE [get_ports {i_rxd_n[1]}]
set_property DIFF_TERM TRUE [get_ports {i_rxd_n[0]}]

#set_property LOC IDELAYCTRL_X0Y0 [get_cells {u_async_oversamp4x_top/rxd_proc[0].u_oversamp4x_interface/u_idly_ctrl}] error
set_property LOC IDELAYCTRL_X0Y0 [get_cells {u_async_oversamp4x_top/rxd_proc[0].u_oversamp4x_interface/use_idly_ctrl.u_idly_ctrl}]
#set_property LOC BUFIO_X0Y0 [get_cells u_bufio_clk0]
#set_property LOC BUFIO_X0Y1 [get_cells u_bufio_clk90]

set_property LOC MMCME2_ADV_X0Y0 [get_cells u_mmcme2_drp_top/u000_CMT_ADV]
#set_property LOC PLLE2_ADV_X0Y0 [get_cells {u_mmcme2_drp_top/u000_PLLE2_ADV}]
#set_property CLOCK_DEDICATED_ROUTE BACKBONE [get_nets s_clk_in]


#synth_1
#set_max_delay -datapath_only -from [get_pins u_async_oversamp4x_top/rxd_proc[*].u_oversamp4x_interface/u_isrds_m/Q1] -to [get_pins u_async_oversamp4x_top/rxd_proc[*].u_oversamp4x_dru/s_isrds_rx_d1_reg[*]/D] 0.6
#set_max_delay -datapath_only -from [get_pins u_async_oversamp4x_top/rxd_proc[*].u_oversamp4x_interface/u_isrds_m/Q2] -to [get_pins u_async_oversamp4x_top/rxd_proc[*].u_oversamp4x_dru/s_isrds_rx_d1_reg[*]/D] 0.6
#set_max_delay -datapath_only -from [get_pins u_async_oversamp4x_top/rxd_proc[*].u_oversamp4x_interface/u_isrds_m/Q3] -to [get_pins u_async_oversamp4x_top/rxd_proc[*].u_oversamp4x_dru/s_isrds_rx_d1_reg[*]/D] 0.6
#set_max_delay -datapath_only -from [get_pins u_async_oversamp4x_top/rxd_proc[*].u_oversamp4x_interface/u_isrds_m/Q4] -to [get_pins u_async_oversamp4x_top/rxd_proc[*].u_oversamp4x_dru/s_isrds_rx_d1_reg[*]/D] 0.6

#set_max_delay -datapath_only -from [get_pins u_async_oversamp4x_top/rxd_proc[*].u_oversamp4x_interface/u_isrds_s/Q1] -to [get_pins u_async_oversamp4x_top/rxd_proc[*].u_oversamp4x_dru/s_isrds_rx_d1_reg[*]/D] 0.6
#set_max_delay -datapath_only -from [get_pins u_async_oversamp4x_top/rxd_proc[*].u_oversamp4x_interface/u_isrds_s/Q2] -to [get_pins u_async_oversamp4x_top/rxd_proc[*].u_oversamp4x_dru/s_isrds_rx_d1_reg[*]/D] 0.6
#set_max_delay -datapath_only -from [get_pins u_async_oversamp4x_top/rxd_proc[*].u_oversamp4x_interface/u_isrds_s/Q3] -to [get_pins u_async_oversamp4x_top/rxd_proc[*].u_oversamp4x_dru/s_isrds_rx_d1_reg[*]/D] 0.6
#set_max_delay -datapath_only -from [get_pins u_async_oversamp4x_top/rxd_proc[*].u_oversamp4x_interface/u_isrds_s/Q4] -to [get_pins u_async_oversamp4x_top/rxd_proc[*].u_oversamp4x_dru/s_isrds_rx_d1_reg[*]/D] 0.6
##synth_1 equivalent follow describe
##set_max_delay -datapath_only -from [get_cells u_async_oversamp4x_top/rxd_proc[*].u_oversamp4x_interface/u_isrds_m] -to [get_cells u_async_oversamp4x_top/rxd_proc[*].u_oversamp4x_dru/s_isrds_rx_d1_reg*/D] 0.6

#synth_2 the most normal way
#set_max_delay -from [get_pins u_async_oversamp4x_top/rxd_proc[*].u_oversamp4x_interface/u_isrds_m/CLK] -to [get_pins u_async_oversamp4x_top/rxd_proc[*].u_oversamp4x_dru/s_isrds_rx_d1_reg[*]/D] 0.6
#set_max_delay -from [get_pins u_async_oversamp4x_top/rxd_proc[*].u_oversamp4x_interface/u_isrds_s/CLK] -to [get_pins u_async_oversamp4x_top/rxd_proc[*].u_oversamp4x_dru/s_isrds_rx_d1_reg[*]/D] 0.6

#synth_3 datapath_only from clk to D
#set_max_delay -datapath_only -from [get_pins u_async_oversamp4x_top/rxd_proc[*].u_oversamp4x_interface/u_isrds_m/CLK] -to [get_pins u_async_oversamp4x_top/rxd_proc[*].u_oversamp4x_dru/s_isrds_rx_d1_reg[*]/D] 0.6
#set_max_delay -datapath_only -from [get_pins u_async_oversamp4x_top/rxd_proc[*].u_oversamp4x_interface/u_isrds_s/CLK] -to [get_pins u_async_oversamp4x_top/rxd_proc[*].u_oversamp4x_dru/s_isrds_rx_d1_reg[*]/D] 0.6

#synth_4 all most as the same with synth_1
#set_max_delay -from [get_pins u_async_oversamp4x_top/rxd_proc[*].u_oversamp4x_interface/u_isrds_m/Q1] -to [get_pins u_async_oversamp4x_top/rxd_proc[*].u_oversamp4x_dru/s_isrds_rx_d1_reg[*]/D] 0.6
#set_max_delay -from [get_pins u_async_oversamp4x_top/rxd_proc[*].u_oversamp4x_interface/u_isrds_m/Q2] -to [get_pins u_async_oversamp4x_top/rxd_proc[*].u_oversamp4x_dru/s_isrds_rx_d1_reg[*]/D] 0.6
#set_max_delay -from [get_pins u_async_oversamp4x_top/rxd_proc[*].u_oversamp4x_interface/u_isrds_m/Q3] -to [get_pins u_async_oversamp4x_top/rxd_proc[*].u_oversamp4x_dru/s_isrds_rx_d1_reg[*]/D] 0.6
#set_max_delay -from [get_pins u_async_oversamp4x_top/rxd_proc[*].u_oversamp4x_interface/u_isrds_m/Q4] -to [get_pins u_async_oversamp4x_top/rxd_proc[*].u_oversamp4x_dru/s_isrds_rx_d1_reg[*]/D] 0.6

#set_max_delay -from [get_pins u_async_oversamp4x_top/rxd_proc[*].u_oversamp4x_interface/u_isrds_s/Q1] -to [get_pins u_async_oversamp4x_top/rxd_proc[*].u_oversamp4x_dru/s_isrds_rx_d1_reg[*]/D] 0.6
#set_max_delay -from [get_pins u_async_oversamp4x_top/rxd_proc[*].u_oversamp4x_interface/u_isrds_s/Q2] -to [get_pins u_async_oversamp4x_top/rxd_proc[*].u_oversamp4x_dru/s_isrds_rx_d1_reg[*]/D] 0.6
#set_max_delay -from [get_pins u_async_oversamp4x_top/rxd_proc[*].u_oversamp4x_interface/u_isrds_s/Q3] -to [get_pins u_async_oversamp4x_top/rxd_proc[*].u_oversamp4x_dru/s_isrds_rx_d1_reg[*]/D] 0.6
#set_max_delay -from [get_pins u_async_oversamp4x_top/rxd_proc[*].u_oversamp4x_interface/u_isrds_s/Q4] -to [get_pins u_async_oversamp4x_top/rxd_proc[*].u_oversamp4x_dru/s_isrds_rx_d1_reg[*]/D] 0.6

#synth_5:timing pass
#set_false_path -through [get_pins u_mmcme2_drp_top/u000_CMT_ADV/LOCKED] -to [all_registers -async_pins]
set_false_path -through [get_pins u_mmcme2_drp_top/u000_CMT_ADV/LOCKED]
set_false_path -to [get_pins u_async_oversamp4x_top/rxd_proc*.u_oversamp4x_interface/u_isrds_m/RST]
set_false_path -to [get_pins u_async_oversamp4x_top/rxd_proc*.u_oversamp4x_interface/u_isrds_s/RST]

set_multicycle_path -setup -start -from [get_clocks -of_objects [get_pins u_mmcme2_drp_top/u000_CMT_ADV/CLKOUT1]] -to [get_clocks -of_objects [get_pins u_mmcme2_drp_top/u000_CMT_ADV/CLKOUT3]] 2
set_multicycle_path -hold -from [get_clocks -of_objects [get_pins u_mmcme2_drp_top/u000_CMT_ADV/CLKOUT1]] -to [get_clocks -of_objects [get_pins u_mmcme2_drp_top/u000_CMT_ADV/CLKOUT3]] 1

#or
#set_multicycle_path 2 -setup -start -from s_clk0 -to s_clk_out3
#set_multicycle_path 1 -hold -from s_clk0 -to s_clk_out3

#method 1
#set_property CLOCK_DELAY_GROUP grp_name [get_nets -of_objects [get_pins u_mmcme2_drp_top/bufg_inst[0].BUFG_CLK/O]]
#set_property CLOCK_DELAY_GROUP grp_name [get_nets -of_objects [get_pins u_mmcme2_drp_top/bufg_inst[1].BUFG_CLK/O]]
#set_property CLOCK_DELAY_GROUP grp_name [get_nets -of_objects [get_pins u_mmcme2_drp_top/bufg_inst[3].BUFG_CLK/O]]
#method 2
#set_property CLOCK_DELAY_GROUP grp_name [get_nets -of_objects [get_pins {u_mmcme2_drp_top/bufg_inst[1].BUFG_CLK/O u_mmcme2_drp_top/bufg_inst[3].BUFG_CLK/O}]]
#method valid
#set_property CLOCK_DELAY_GROUP test_group [get_nets s_clk_out3]
#set_property CLOCK_DELAY_GROUP test_group [get_nets s_clk0]

#set_clock_groups -name async_clk -asynchronous -group [get_clocks -include_generated_clocks i_sys_clk] \
#                                               -group [get_clocks -include_generated_clocks i_camera_clk] \
#                                               -group [get_clocks -include_generated_clocks lvds_clk1] \
#                                               -group [get_clocks -include_generated_clocks lvds_clk2] \
#                                               -group [get_clocks -include_generated_clocks u_pll_top/inst/clk_in1]
