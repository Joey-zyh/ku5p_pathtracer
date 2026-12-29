# 1. 系统 200MHz 差分时钟 (Bank 65, 1.2V)
set_property PACKAGE_PIN T24 [get_ports sys_clk_p]
set_property IOSTANDARD DIFF_SSTL12 [get_ports sys_clk_p]

# 2. 按键复位 KEY1 & 4 颗 LED (Bank 86, 3.3V)
set_property -dict {PACKAGE_PIN K9  IOSTANDARD LVCMOS33} [get_ports sys_rst_n]

set_property -dict {PACKAGE_PIN H9  IOSTANDARD LVCMOS33} [get_ports {led[0]}]
set_property -dict {PACKAGE_PIN J9  IOSTANDARD LVCMOS33} [get_ports {led[1]}]
set_property -dict {PACKAGE_PIN G11 IOSTANDARD LVCMOS33} [get_ports {led[2]}]
set_property -dict {PACKAGE_PIN H11 IOSTANDARD LVCMOS33} [get_ports {led[3]}]

# 3. 千兆以太网 RGMII (Bank 66, 1.8V)
create_clock -period 8.000 -name phy_rx_clk [get_ports eth_rxc]

set_property -dict {PACKAGE_PIN K22 IOSTANDARD LVCMOS18} [get_ports eth_rxc]
set_property -dict {PACKAGE_PIN K23 IOSTANDARD LVCMOS18} [get_ports eth_rx_ctl]
set_property -dict {PACKAGE_PIN L24 IOSTANDARD LVCMOS18} [get_ports {eth_rxd[0]}]
set_property -dict {PACKAGE_PIN L25 IOSTANDARD LVCMOS18} [get_ports {eth_rxd[1]}]
set_property -dict {PACKAGE_PIN K25 IOSTANDARD LVCMOS18} [get_ports {eth_rxd[2]}]
set_property -dict {PACKAGE_PIN K26 IOSTANDARD LVCMOS18} [get_ports {eth_rxd[3]}]

set_property -dict {PACKAGE_PIN M25 IOSTANDARD LVCMOS18 SLEW FAST} [get_ports eth_txc]
set_property -dict {PACKAGE_PIN M26 IOSTANDARD LVCMOS18 SLEW FAST} [get_ports eth_tx_ctl]
set_property -dict {PACKAGE_PIN L23 IOSTANDARD LVCMOS18 SLEW FAST} [get_ports {eth_txd[0]}]
set_property -dict {PACKAGE_PIN L22 IOSTANDARD LVCMOS18 SLEW FAST} [get_ports {eth_txd[1]}]
set_property -dict {PACKAGE_PIN L20 IOSTANDARD LVCMOS18 SLEW FAST} [get_ports {eth_txd[2]}]
set_property -dict {PACKAGE_PIN K20 IOSTANDARD LVCMOS18 SLEW FAST} [get_ports {eth_txd[3]}]

# 4. Bitstream 压缩与加速配置
set_property BITSTREAM.GENERAL.COMPRESS TRUE [current_design]
set_property BITSTREAM.CONFIG.CONFIGRATE 63.8 [current_design]