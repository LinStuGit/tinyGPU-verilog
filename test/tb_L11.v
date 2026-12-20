// GPU QUEST GENERATED TESTBENCH
`timescale 1ns/1ps
module tb;
  integer i, q;
  reg clk = 0;
  always #5 clk = ~clk;

  reg reset = 1;
  reg [7:0] rv = 0, wv = 0;
  reg [63:0] raddr;
  reg [63:0] waddr;
  reg [63:0] wdata;
  wire [7:0] rready, wready;
  wire [63:0] rdata;
  reg [3:0] m_rready = 0, m_wready = 0;
  reg [31:0] m_rdata;
  wire [3:0] m_rvalid, m_wvalid;
  wire [31:0] m_raddr;
  wire [31:0] m_waddr;
  wire [31:0] m_wdata;

  integer errors = 0, total = 0;
  task chk(input [255:0] nm, input [63:0] got, input [63:0] want);
    begin
      total = total + 1;
      if (got === want) $display("PASS|%0s", nm);
      else begin errors = errors + 1; $display("FAIL|%0s|%0h|%0h", nm, got, want); end
    end
  endtask

  mem_controller uut(
    .clk(clk), .reset(reset),
    .consumer_read_valid(rv), .consumer_write_valid(wv),
    .consumer_read_address(raddr), .consumer_write_address(waddr),
    .consumer_write_data(wdata),
    .consumer_read_ready(rready), .consumer_write_ready(wready),
    .consumer_read_data(rdata),
    .mem_read_valid(m_rvalid), .mem_read_address(m_raddr),
    .mem_read_ready(m_rready), .mem_read_data(m_rdata),
    .mem_write_valid(m_wvalid), .mem_write_address(m_waddr),
    .mem_write_data(m_wdata), .mem_write_ready(m_wready)
  );

  task tick; begin #10; end endtask

  initial begin
    $dumpfile("build/L11.vcd");
    $dumpvars(0, tb.clk);
    $dumpvars(0, tb.consumer_read_valid);
    $dumpvars(0, tb.channel_serving_consumer);
    $dumpvars(0, tb.mem_read_valid);
    $dumpvars(0, tb.consumer_read_ready);
  end
  initial begin
    for (i = 0; i < 8; i = i + 1) begin
      raddr[i*8 +: 8] = 8'd10 * (i + 1);
      waddr[i*8 +: 8] = 8'd100 + i;
      wdata[i*8 +: 8] = 8'd80 + i;
    end
    reset = 1; #12; reset = 0;

    // ---- 单个读：只有通道0服务消费者0 ----
    rv = 8'h01; tick();
    chk("one-valid-ch0", m_rvalid[0], 1'b1);
    chk("one-addr", m_raddr[7:0], 8'd10);
    chk("one-no-ready", rready, 8'h00);
    chk("one-serving-1only", uut.channel_serving_consumer, 8'h01);
    m_rdata[7:0] = 8'd55; m_rready[0] = 1; tick();
    chk("one-data", rdata[7:0], 8'd55);
    chk("one-ready", rready[0], 1'b1);
    chk("one-valid-off", m_rvalid[0], 1'b0);
    m_rready[0] = 0; rv = 8'h00; tick();
    chk("one-released", uut.channel_serving_consumer, 8'h00);
    chk("one-idle", uut.controller_state[0], 3'b000);

    // ---- 8 个同时举手：只有 4 条通道，只能服务 4 个 ----
    rv = 8'hFF; tick();
    chk("eight-four-served", m_rvalid, 4'b1111);
    chk("eight-serving-mask", uut.channel_serving_consumer, 8'h0F);
    chk("eight-addr0", m_raddr[7:0], 8'd10);
    chk("eight-addr3", m_raddr[31:24], 8'd40);

    // 4 条通道回包
    for (q = 0; q < 4; q = q + 1) m_rdata[q*8 +: 8] = 8'd111; m_rready = 4'b1111; tick();
    chk("eight-ready-nibble", rready, 8'h0F);
    chk("eight-data0", rdata[7:0], 8'd111);
    m_rready = 4'b0000;

    // 前 4 个松手 -> 通道腾出来服务后 4 个
    rv = 8'hF0; tick(); tick();
    chk("next-four-serving", uut.channel_serving_consumer, 8'hF0);
    chk("next-four-valid", m_rvalid, 4'b1111);
    chk("next-four-addr4", m_raddr[7:0], 8'd50);
    chk("next-four-addr7", m_raddr[31:24], 8'd80);

    m_rready = 4'b1111; tick(); m_rready = 4'b0000;
    rv = 8'h00; tick();
    chk("all-clear", uut.channel_serving_consumer, 8'h00);
    tick();

    // ---- 写请求 ----
    wv = 8'h01; tick();
    chk("write-valid", m_wvalid[0], 1'b1);
    chk("write-addr", m_waddr[7:0], 8'd100);
    chk("write-data", m_wdata[7:0], 8'd80);
    chk("write-no-ready", wready, 8'h00);
    m_wready[0] = 1; tick();
    chk("write-ready", wready[0], 1'b1);
    chk("write-valid-off", m_wvalid[0], 1'b0);
    m_wready[0] = 0; wv = 8'h00; tick();
    chk("write-idle", uut.controller_state[0], 3'b000);

    // ---- 重复服务防护 ----
    rv = 8'h01; tick();
    m_rdata[7:0] = 8'd12; m_rready[0] = 1; tick(); m_rready[0] = 0;
    tick();
    chk("no-double-service", m_rvalid[0], 1'b0);
    chk("in-relaying", uut.controller_state[0], 3'b100);
    rv = 8'h00; tick();
    chk("relay-released", uut.controller_state[0], 3'b000);

    reset = 1; tick();
    chk("reset-clean", uut.channel_serving_consumer, 8'h00);
    reset = 0;

    #5;
    $display("SUMMARY|%0d|%0d", total - errors, total);
    $finish;
  end
endmodule
