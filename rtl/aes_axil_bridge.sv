//======================================================================
// aes_axil_bridge.sv
// AXI4-Lite slave -> secworks simple bus (cs / we / address / data)
//
// - 32-bit data, 12-bit byte address (4 KB window).
// - Word address for secworks = byte address [9:2] (256 words).
// - AW and W channels are accepted independently, in any order.
// - One transaction at a time; a ready write has priority over a read.
// - SLVERR when:
//     * byte address >= 0x400 (bits [11:10] != 0)  -> no bus access
//     * write with WSTRB != 4'hF (bus has no byte enables) -> no write
// - Unmapped addresses inside 0x000-0x3FC are forwarded to the DUT
//   as-is (DUT returns 0 / ignores the write) with OKAY.
//======================================================================
module aes_axil_bridge (
  input  logic        aclk,
  input  logic        aresetn,

  // AXI4-Lite write address channel
  input  logic [11:0] s_axil_awaddr,
  input  logic [2:0]  s_axil_awprot,   // unused
  input  logic        s_axil_awvalid,
  output logic        s_axil_awready,

  // AXI4-Lite write data channel
  input  logic [31:0] s_axil_wdata,
  input  logic [3:0]  s_axil_wstrb,
  input  logic        s_axil_wvalid,
  output logic        s_axil_wready,

  // AXI4-Lite write response channel
  output logic [1:0]  s_axil_bresp,
  output logic        s_axil_bvalid,
  input  logic        s_axil_bready,

  // AXI4-Lite read address channel
  input  logic [11:0] s_axil_araddr,
  input  logic [2:0]  s_axil_arprot,   // unused
  input  logic        s_axil_arvalid,
  output logic        s_axil_arready,

  // AXI4-Lite read data channel
  output logic [31:0] s_axil_rdata,
  output logic [1:0]  s_axil_rresp,
  output logic        s_axil_rvalid,
  input  logic        s_axil_rready,

  // secworks simple bus (master side)
  output logic        cs,
  output logic        we,
  output logic [7:0]  address,
  output logic [31:0] write_data,
  input  logic [31:0] read_data
);

  localparam logic [1:0] RESP_OKAY   = 2'b00;
  localparam logic [1:0] RESP_SLVERR = 2'b10;

  typedef enum logic [1:0] {S_IDLE, S_WR_RESP, S_RD_RESP} state_t;
  state_t state;

  // Captured write address / data (AW and W may arrive separately)
  logic        aw_hold, w_hold;
  logic [11:0] aw_addr_q;
  logic [31:0] w_data_q;
  logic [3:0]  w_strb_q;

  // ---------------- handshakes ----------------
  assign s_axil_awready = !aw_hold;
  assign s_axil_wready  = !w_hold;
  // Do not accept a read while a complete write is waiting to be issued
  assign s_axil_arready = (state == S_IDLE) && !(aw_hold && w_hold);

  logic wr_fire, rd_fire, wr_ok, rd_ok;
  assign wr_fire = (state == S_IDLE) && aw_hold && w_hold;
  assign rd_fire = s_axil_arvalid && s_axil_arready;

  assign wr_ok = (aw_addr_q[11:10] == 2'b00) && (w_strb_q == 4'hF);
  assign rd_ok = (s_axil_araddr[11:10] == 2'b00);

  // ---------------- secworks bus (combinational) ----------------
  assign cs         = (wr_fire && wr_ok) || (rd_fire && rd_ok);
  assign we         = wr_fire;
  assign address    = wr_fire ? aw_addr_q[9:2] : s_axil_araddr[9:2];
  assign write_data = w_data_q;

  // ---------------- sequential ----------------
  always_ff @(posedge aclk or negedge aresetn) begin
    if (!aresetn) begin
      state         <= S_IDLE;
      aw_hold       <= 1'b0;
      w_hold        <= 1'b0;
      aw_addr_q     <= '0;
      w_data_q      <= '0;
      w_strb_q      <= '0;
      s_axil_bvalid <= 1'b0;
      s_axil_bresp  <= RESP_OKAY;
      s_axil_rvalid <= 1'b0;
      s_axil_rresp  <= RESP_OKAY;
      s_axil_rdata  <= '0;
    end else begin
      // Capture AW / W independently
      if (s_axil_awvalid && s_axil_awready) begin
        aw_hold   <= 1'b1;
        aw_addr_q <= s_axil_awaddr;
      end
      if (s_axil_wvalid && s_axil_wready) begin
        w_hold   <= 1'b1;
        w_data_q <= s_axil_wdata;
        w_strb_q <= s_axil_wstrb;
      end

      case (state)
        S_IDLE: begin
          if (wr_fire) begin
            // write happens on the bus in this cycle (cs/we combinational)
            aw_hold       <= 1'b0;
            w_hold        <= 1'b0;
            s_axil_bvalid <= 1'b1;
            s_axil_bresp  <= wr_ok ? RESP_OKAY : RESP_SLVERR;
            state         <= S_WR_RESP;
          end else if (rd_fire) begin
            // secworks read is combinational: capture read_data now
            s_axil_rvalid <= 1'b1;
            s_axil_rdata  <= rd_ok ? read_data : 32'h0;
            s_axil_rresp  <= rd_ok ? RESP_OKAY : RESP_SLVERR;
            state         <= S_RD_RESP;
          end
        end

        S_WR_RESP: begin
          if (s_axil_bready) begin
            s_axil_bvalid <= 1'b0;
            state         <= S_IDLE;
          end
        end

        S_RD_RESP: begin
          if (s_axil_rready) begin
            s_axil_rvalid <= 1'b0;
            state         <= S_IDLE;
          end
        end

        default: state <= S_IDLE;
      endcase
    end
  end

endmodule
