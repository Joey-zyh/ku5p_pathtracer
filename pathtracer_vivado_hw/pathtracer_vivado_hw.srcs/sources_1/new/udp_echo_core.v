//Made by Gemini Neon
`timescale 1ns / 1ps

module udp_echo_core (
    (* X_INTERFACE_INFO = "xilinx.com:signal:clock:1.0 clk_125m CLK" *)
    (* X_INTERFACE_PARAMETER = "ASSOCIATED_BUSIF tx_udp_payload:rx_udp_payload, ASSOCIATED_RESET rst_125m" *)
    input  wire        clk_125m,
    (* X_INTERFACE_INFO = "xilinx.com:signal:reset:1.0 rst_125m RST" *)
    (* X_INTERFACE_PARAMETER = "POLARITY ACTIVE_HIGH" *)
    input  wire        rst_125m,
    input  wire [1:0]  eth_speed,

    // 接 eth_udp_wrapper 的 TX 口
    output wire        tx_udp_hdr_valid,
    input  wire        tx_udp_hdr_ready,
    output wire [31:0] tx_udp_dest_ip,
    output wire [15:0] tx_udp_src_port,
    output wire [15:0] tx_udp_dest_port,
    output wire [15:0] tx_udp_length,
    output wire [7:0]  tx_udp_payload_tdata,
    output wire        tx_udp_payload_tvalid,
    input  wire        tx_udp_payload_tready,
    output wire        tx_udp_payload_tlast,
    output wire        tx_udp_payload_tuser,

    // 接 eth_udp_wrapper 的 RX 口
    input  wire        rx_udp_hdr_valid,
    output wire        rx_udp_hdr_ready,
    input  wire [31:0] rx_udp_src_ip,
    input  wire [15:0] rx_udp_src_port,
    input  wire [15:0] rx_udp_dest_port,
    input  wire [15:0] rx_udp_length,
    input  wire [7:0]  rx_udp_payload_tdata,
    input  wire        rx_udp_payload_tvalid,
    output wire        rx_udp_payload_tready,
    input  wire        rx_udp_payload_tlast,
    input  wire        rx_udp_payload_tuser,

    output wire [3:0]  led
);

    reg in_payload_q, drop_pkt_q, rx_blink_q;
    wire port_match = (rx_udp_dest_port == 16'd1234);

    assign tx_udp_dest_ip        = rx_udp_src_ip;
    assign tx_udp_src_port       = 16'd1234;
    assign tx_udp_dest_port      = rx_udp_src_port;
    assign tx_udp_length         = rx_udp_length;
    assign tx_udp_hdr_valid      = (!in_payload_q) && rx_udp_hdr_valid && port_match;
    assign rx_udp_hdr_ready      = (!in_payload_q) && (port_match ? tx_udp_hdr_ready : 1'b1);

    assign tx_udp_payload_tdata  = rx_udp_payload_tdata;
    assign tx_udp_payload_tvalid = in_payload_q && (!drop_pkt_q) && rx_udp_payload_tvalid;
    assign tx_udp_payload_tlast  = rx_udp_payload_tlast;
    assign tx_udp_payload_tuser  = rx_udp_payload_tuser;
    assign rx_udp_payload_tready = in_payload_q && (drop_pkt_q ? 1'b1 : tx_udp_payload_tready);

    always @(posedge clk_125m) begin
        if (rst_125m) begin
            in_payload_q <= 1'b0;
            drop_pkt_q   <= 1'b0;
            rx_blink_q   <= 1'b0;
        end else if (!in_payload_q) begin
            if (rx_udp_hdr_valid && rx_udp_hdr_ready) begin
                in_payload_q <= 1'b1;
                drop_pkt_q   <= !port_match;
                if (port_match)
                    rx_blink_q <= ~rx_blink_q;
            end
        end else if (rx_udp_payload_tvalid && rx_udp_payload_tready && rx_udp_payload_tlast) begin
            in_payload_q <= 1'b0;
        end
    end

    reg [26:0] hb_cnt;
    always @(posedge clk_125m) begin
        if (rst_125m) hb_cnt <= 27'd0;
        else          hb_cnt <= hb_cnt + 1'b1;
    end

    assign led[0]   = hb_cnt[26];
    assign led[2:1] = eth_speed;
    assign led[3]   = rx_blink_q;

endmodule