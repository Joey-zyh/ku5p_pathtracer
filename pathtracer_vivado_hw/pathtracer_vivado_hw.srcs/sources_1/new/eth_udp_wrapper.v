//Made by Gemini Neon
`timescale 1ns / 1ps

module eth_udp_wrapper #(
    parameter [47:0] LOCAL_MAC   = 48'h02_00_00_00_00_00,
    parameter [31:0] LOCAL_IP    = {8'd192, 8'd168, 8'd1, 8'd10},
    parameter [31:0] GATEWAY_IP  = {8'd192, 8'd168, 8'd1, 8'd1},
    parameter [31:0] SUBNET_MASK = {8'd255, 8'd255, 8'd255, 8'd0}
) (
    (* X_INTERFACE_INFO = "xilinx.com:signal:clock:1.0 clk_125m CLK" *)
    (* X_INTERFACE_PARAMETER = "ASSOCIATED_BUSIF tx_udp_payload:rx_udp_payload, ASSOCIATED_RESET rst_125m" *)
    input  wire        clk_125m,
    (* X_INTERFACE_INFO = "xilinx.com:signal:reset:1.0 rst_125m RST" *)
    (* X_INTERFACE_PARAMETER = "POLARITY ACTIVE_HIGH" *)
    input  wire        rst_125m,

    // RGMII 物理管脚 (接 RTL8211F)
    input  wire        eth_rxc,
    input  wire        eth_rx_ctl,
    input  wire [3:0]  eth_rxd,
    output wire        eth_txc,
    output wire        eth_tx_ctl,
    output wire [3:0]  eth_txd,

    // 状态指示
    output wire [1:0]  eth_speed,          // 2'b10 = 1000Mbps

    // UDP 发送接口 (用户 → PC)
    input  wire        tx_udp_hdr_valid,
    output wire        tx_udp_hdr_ready,
    input  wire [31:0] tx_udp_dest_ip,
    input  wire [15:0] tx_udp_src_port,
    input  wire [15:0] tx_udp_dest_port,
    input  wire [15:0] tx_udp_length,      // 注意：= 8 + payload 字节数
    input  wire [7:0]  tx_udp_payload_tdata,
    input  wire        tx_udp_payload_tvalid,
    output wire        tx_udp_payload_tready,
    input  wire        tx_udp_payload_tlast,
    input  wire        tx_udp_payload_tuser,

    // UDP 接收接口 (PC → 用户)
    output wire        rx_udp_hdr_valid,
    input  wire        rx_udp_hdr_ready,
    output wire [31:0] rx_udp_src_ip,
    output wire [15:0] rx_udp_src_port,
    output wire [15:0] rx_udp_dest_port,
    output wire [15:0] rx_udp_length,      // 注意：= 8 + payload 字节数
    output wire [7:0]  rx_udp_payload_tdata,
    output wire        rx_udp_payload_tvalid,
    input  wire        rx_udp_payload_tready,
    output wire        rx_udp_payload_tlast,
    output wire        rx_udp_payload_tuser
);

    // MAC <-> eth_axis 内部连线
    wire [7:0]  mac_rx_tdata, mac_tx_tdata;
    wire        mac_rx_tvalid, mac_rx_tready, mac_rx_tlast, mac_rx_tuser;
    wire        mac_tx_tvalid, mac_tx_tready, mac_tx_tlast, mac_tx_tuser;

    // eth_axis <-> udp_complete 内部连线
    wire        rx_eth_hdr_valid, rx_eth_hdr_ready;
    wire [47:0] rx_eth_dest_mac, rx_eth_src_mac;
    wire [15:0] rx_eth_type;
    wire [7:0]  rx_eth_payload_tdata;
    wire        rx_eth_payload_tvalid, rx_eth_payload_tready, rx_eth_payload_tlast, rx_eth_payload_tuser;

    wire        tx_eth_hdr_valid, tx_eth_hdr_ready;
    wire [47:0] tx_eth_dest_mac, tx_eth_src_mac;
    wire [15:0] tx_eth_type;
    wire [7:0]  tx_eth_payload_tdata;
    wire        tx_eth_payload_tvalid, tx_eth_payload_tready, tx_eth_payload_tlast, tx_eth_payload_tuser;

    // 1. 1G RGMII MAC + 异步 FIFO（针对 RK-XCKU5P-F V1.2 特调参数）
    eth_mac_1g_rgmii_fifo #(
        .TARGET            ("XILINX"),
        .IODDR_STYLE       ("IODDR"),   // UltraScale+ 必选
        .CLOCK_INPUT_STYLE ("BUFG"),    // UltraScale+ 必选
        .USE_CLK90         ("FALSE"),   // 板载 RTL8211F 硬件上拉了 TXDLY，内部自带 2ns 延时
        .AXIS_DATA_WIDTH   (8),
        .ENABLE_PADDING    (1),
        .MIN_FRAME_LENGTH  (64),
        .TX_FIFO_DEPTH     (8192),
        .TX_FRAME_FIFO     (1),
        .RX_FIFO_DEPTH     (4096),
        .RX_FRAME_FIFO     (1)
    ) u_eth_mac (
        .gtx_clk        (clk_125m),
        .gtx_clk90      (clk_125m),
        .gtx_rst        (rst_125m),
        .logic_clk      (clk_125m),
        .logic_rst      (rst_125m),

        .tx_axis_tdata  (mac_tx_tdata),
        .tx_axis_tkeep  (1'b1),
        .tx_axis_tvalid (mac_tx_tvalid),
        .tx_axis_tready (mac_tx_tready),
        .tx_axis_tlast  (mac_tx_tlast),
        .tx_axis_tuser  (mac_tx_tuser),

        .rx_axis_tdata  (mac_rx_tdata),
        .rx_axis_tkeep  (),
        .rx_axis_tvalid (mac_rx_tvalid),
        .rx_axis_tready (mac_rx_tready),
        .rx_axis_tlast  (mac_rx_tlast),
        .rx_axis_tuser  (mac_rx_tuser),

        .rgmii_rx_clk   (eth_rxc),
        .rgmii_rxd      (eth_rxd),
        .rgmii_rx_ctl   (eth_rx_ctl),
        .rgmii_tx_clk   (eth_txc),
        .rgmii_txd      (eth_txd),
        .rgmii_tx_ctl   (eth_tx_ctl),

        .speed          (eth_speed),
        .cfg_ifg        (8'd12),
        .cfg_tx_enable  (1'b1),
        .cfg_rx_enable  (1'b1)
    );

    // 2. 以太网帧头解析 / 封装
    eth_axis_rx #(.DATA_WIDTH(8)) u_eth_rx (
        .clk                       (clk_125m),
        .rst                       (rst_125m),
        .s_axis_tdata              (mac_rx_tdata),
        .s_axis_tkeep              (1'b1),
        .s_axis_tvalid             (mac_rx_tvalid),
        .s_axis_tready             (mac_rx_tready),
        .s_axis_tlast              (mac_rx_tlast),
        .s_axis_tuser              (mac_rx_tuser),
        .m_eth_hdr_valid           (rx_eth_hdr_valid),
        .m_eth_hdr_ready           (rx_eth_hdr_ready),
        .m_eth_dest_mac            (rx_eth_dest_mac),
        .m_eth_src_mac             (rx_eth_src_mac),
        .m_eth_type                (rx_eth_type),
        .m_eth_payload_axis_tdata  (rx_eth_payload_tdata),
        .m_eth_payload_axis_tkeep  (),
        .m_eth_payload_axis_tvalid (rx_eth_payload_tvalid),
        .m_eth_payload_axis_tready (rx_eth_payload_tready),
        .m_eth_payload_axis_tlast  (rx_eth_payload_tlast),
        .m_eth_payload_axis_tuser  (rx_eth_payload_tuser)
    );

    eth_axis_tx #(.DATA_WIDTH(8)) u_eth_tx (
        .clk                       (clk_125m),
        .rst                       (rst_125m),
        .s_eth_hdr_valid           (tx_eth_hdr_valid),
        .s_eth_hdr_ready           (tx_eth_hdr_ready),
        .s_eth_dest_mac            (tx_eth_dest_mac),
        .s_eth_src_mac             (tx_eth_src_mac),
        .s_eth_type                (tx_eth_type),
        .s_eth_payload_axis_tdata  (tx_eth_payload_tdata),
        .s_eth_payload_axis_tkeep  (1'b1),
        .s_eth_payload_axis_tvalid (tx_eth_payload_tvalid),
        .s_eth_payload_axis_tready (tx_eth_payload_tready),
        .s_eth_payload_axis_tlast  (tx_eth_payload_tlast),
        .s_eth_payload_axis_tuser  (tx_eth_payload_tuser),
        .m_axis_tdata              (mac_tx_tdata),
        .m_axis_tkeep              (),
        .m_axis_tvalid             (mac_tx_tvalid),
        .m_axis_tready             (mac_tx_tready),
        .m_axis_tlast              (mac_tx_tlast),
        .m_axis_tuser              (mac_tx_tuser)
    );

    // 3. IPv4 + ARP + UDP 完整协议栈
    udp_complete #(
        .ARP_CACHE_ADDR_WIDTH           (9),
        .ARP_REQUEST_RETRY_COUNT        (4),
        .ARP_REQUEST_RETRY_INTERVAL     (36'd125000000 * 36'd2),
        .ARP_REQUEST_TIMEOUT            (36'd125000000 * 36'd3),
        .UDP_CHECKSUM_GEN_ENABLE        (1),
        .UDP_CHECKSUM_PAYLOAD_FIFO_DEPTH(2048),
        .UDP_CHECKSUM_HEADER_FIFO_DEPTH (8)
    ) u_udp_complete (
        .clk                       (clk_125m),
        .rst                       (rst_125m),

        // 接 eth_axis_rx / eth_axis_tx
        .s_eth_hdr_valid           (rx_eth_hdr_valid),
        .s_eth_hdr_ready           (rx_eth_hdr_ready),
        .s_eth_dest_mac            (rx_eth_dest_mac),
        .s_eth_src_mac             (rx_eth_src_mac),
        .s_eth_type                (rx_eth_type),
        .s_eth_payload_axis_tdata  (rx_eth_payload_tdata),
        .s_eth_payload_axis_tvalid (rx_eth_payload_tvalid),
        .s_eth_payload_axis_tready (rx_eth_payload_tready),
        .s_eth_payload_axis_tlast  (rx_eth_payload_tlast),
        .s_eth_payload_axis_tuser  (rx_eth_payload_tuser),

        .m_eth_hdr_valid           (tx_eth_hdr_valid),
        .m_eth_hdr_ready           (tx_eth_hdr_ready),
        .m_eth_dest_mac            (tx_eth_dest_mac),
        .m_eth_src_mac             (tx_eth_src_mac),
        .m_eth_type                (tx_eth_type),
        .m_eth_payload_axis_tdata  (tx_eth_payload_tdata),
        .m_eth_payload_axis_tvalid (tx_eth_payload_tvalid),
        .m_eth_payload_axis_tready (tx_eth_payload_tready),
        .m_eth_payload_axis_tlast  (tx_eth_payload_tlast),
        .m_eth_payload_axis_tuser  (tx_eth_payload_tuser),

        // 未使用的裸 IP 接口：必须正确端接以防阻塞
        .s_ip_hdr_valid            (1'b0),
        .s_ip_dscp                 (6'd0),
        .s_ip_ecn                  (2'd0),
        .s_ip_length               (16'd0),
        .s_ip_ttl                  (8'd0),
        .s_ip_protocol             (8'd0),
        .s_ip_source_ip            (32'd0),
        .s_ip_dest_ip              (32'd0),
        .s_ip_payload_axis_tdata   (8'd0),
        .s_ip_payload_axis_tvalid  (1'b0),
        .s_ip_payload_axis_tlast   (1'b0),
        .s_ip_payload_axis_tuser   (1'b0),
        .m_ip_hdr_ready            (1'b1),
        .m_ip_payload_axis_tready  (1'b1),

        // UDP TX (用户 → 网络)
        .s_udp_hdr_valid           (tx_udp_hdr_valid),
        .s_udp_hdr_ready           (tx_udp_hdr_ready),
        .s_udp_ip_dscp             (6'd0),
        .s_udp_ip_ecn              (2'd0),
        .s_udp_ip_ttl              (8'd64),
        .s_udp_ip_source_ip        (LOCAL_IP),
        .s_udp_ip_dest_ip          (tx_udp_dest_ip),
        .s_udp_source_port         (tx_udp_src_port),
        .s_udp_dest_port           (tx_udp_dest_port),
        .s_udp_length              (tx_udp_length),
        .s_udp_checksum            (16'd0),
        .s_udp_payload_axis_tdata  (tx_udp_payload_tdata),
        .s_udp_payload_axis_tvalid (tx_udp_payload_tvalid),
        .s_udp_payload_axis_tready (tx_udp_payload_tready),
        .s_udp_payload_axis_tlast  (tx_udp_payload_tlast),
        .s_udp_payload_axis_tuser  (tx_udp_payload_tuser),

        // UDP RX (网络 → 用户)
        .m_udp_hdr_valid           (rx_udp_hdr_valid),
        .m_udp_hdr_ready           (rx_udp_hdr_ready),
        .m_udp_ip_source_ip        (rx_udp_src_ip),
        .m_udp_source_port         (rx_udp_src_port),
        .m_udp_dest_port           (rx_udp_dest_port),
        .m_udp_length              (rx_udp_length),
        .m_udp_payload_axis_tdata  (rx_udp_payload_tdata),
        .m_udp_payload_axis_tvalid (rx_udp_payload_tvalid),
        .m_udp_payload_axis_tready (rx_udp_payload_tready),
        .m_udp_payload_axis_tlast  (rx_udp_payload_tlast),
        .m_udp_payload_axis_tuser  (rx_udp_payload_tuser),

        // 本机网络配置
        .local_mac                 (LOCAL_MAC),
        .local_ip                  (LOCAL_IP),
        .gateway_ip                (GATEWAY_IP),
        .subnet_mask               (SUBNET_MASK),
        .clear_arp_cache           (1'b0)
    );

endmodule