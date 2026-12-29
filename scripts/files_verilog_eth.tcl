# 自动获取项目根目录（scripts/ 的上一级目录）
set PROJ_ROOT [file normalize [file join [file dirname [info script]] ..]]
set ETH_DIR   "${PROJ_ROOT}/third_party/verilog-ethernet"

# 1. verilog-ethernet 1G RGMII + UDP/IP/ARP 核心源码 (33 个文件)
set ETH_RTL_FILES [list \
    "${ETH_DIR}/rtl/iddr.v" \
    "${ETH_DIR}/rtl/oddr.v" \
    "${ETH_DIR}/rtl/ssio_ddr_in.v" \
    "${ETH_DIR}/rtl/rgmii_phy_if.v" \
    "${ETH_DIR}/rtl/eth_mac_1g_rgmii_fifo.v" \
    "${ETH_DIR}/rtl/eth_mac_1g_rgmii.v" \
    "${ETH_DIR}/rtl/eth_mac_1g.v" \
    "${ETH_DIR}/rtl/axis_gmii_rx.v" \
    "${ETH_DIR}/rtl/axis_gmii_tx.v" \
    "${ETH_DIR}/rtl/lfsr.v" \
    "${ETH_DIR}/rtl/eth_axis_rx.v" \
    "${ETH_DIR}/rtl/eth_axis_tx.v" \
    "${ETH_DIR}/rtl/udp_complete.v" \
    "${ETH_DIR}/rtl/udp_checksum_gen.v" \
    "${ETH_DIR}/rtl/udp.v" \
    "${ETH_DIR}/rtl/udp_ip_rx.v" \
    "${ETH_DIR}/rtl/udp_ip_tx.v" \
    "${ETH_DIR}/rtl/ip_complete.v" \
    "${ETH_DIR}/rtl/ip.v" \
    "${ETH_DIR}/rtl/ip_eth_rx.v" \
    "${ETH_DIR}/rtl/ip_eth_tx.v" \
    "${ETH_DIR}/rtl/ip_arb_mux.v" \
    "${ETH_DIR}/rtl/arp.v" \
    "${ETH_DIR}/rtl/arp_cache.v" \
    "${ETH_DIR}/rtl/arp_eth_rx.v" \
    "${ETH_DIR}/rtl/arp_eth_tx.v" \
    "${ETH_DIR}/rtl/eth_arb_mux.v" \
    "${ETH_DIR}/lib/axis/rtl/arbiter.v" \
    "${ETH_DIR}/lib/axis/rtl/priority_encoder.v" \
    "${ETH_DIR}/lib/axis/rtl/axis_fifo.v" \
    "${ETH_DIR}/lib/axis/rtl/axis_async_fifo.v" \
    "${ETH_DIR}/lib/axis/rtl/axis_async_fifo_adapter.v" \
    "${ETH_DIR}/lib/axis/rtl/axis_adapter.v" \
]

# 2. 对应的 RGMII 与跨时钟域 (CDC) 动态约束脚本 (4 个文件)
set ETH_CONSTR_FILES [list \
    "${ETH_DIR}/syn/vivado/rgmii_phy_if.tcl" \
    "${ETH_DIR}/syn/vivado/eth_mac_1g_rgmii.tcl" \
    "${ETH_DIR}/syn/vivado/eth_mac_fifo.tcl" \
    "${ETH_DIR}/lib/axis/syn/vivado/axis_async_fifo.tcl" \
]

add_files -fileset sources_1 -norecurse $ETH_RTL_FILES
add_files -fileset constrs_1 -norecurse $ETH_CONSTR_FILES

update_compile_order -fileset sources_1
puts "\[OK\] 已成功引入 [llength $ETH_RTL_FILES] 个 verilog-ethernet 源码和 [llength $ETH_CONSTR_FILES] 个约束 Tcl！"
