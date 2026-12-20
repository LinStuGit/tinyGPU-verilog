// GPU QUEST GENERATED TESTBENCH
`timescale 1ns/1ps
module tb;
  reg clk = 0;
  always #5 clk = ~clk;

  reg reset = 1, start = 0;
  reg [7:0] thread_count = 0;
  reg [1:0] core_done = 0;
  wire [1:0] core_start, core_reset;
  wire [15:0] core_block_id;
  wire [15:0] core_thread_count;
  wire done;

  integer errors = 0, total = 0;
  task chk(input [255:0] nm, input [63:0] got, input [63:0] want);
    begin
      total = total + 1;
      if (got === want) $display("PASS|%0s", nm);
      else begin errors = errors + 1; $display("FAIL|%0s|%0h|%0h", nm, got, want); end
    end
  endtask

  dispatch uut(
    .clk(clk), .reset(reset), .start(start), .thread_count(thread_count),
    .core_done(core_done),
    .core_start(core_start), .core_reset(core_reset),
    .core_block_id(core_block_id), .core_thread_count(core_thread_count),
    .done(done)
  );

  task tick; begin #10; end endtask

  initial begin
    $dumpfile("build/L10.vcd");
    $dumpvars(0, tb.clk);
    $dumpvars(0, tb.start);
    $dumpvars(0, tb.core_done);
    $dumpvars(0, tb.core_start);
    $dumpvars(0, tb.core_reset);
    $dumpvars(0, tb.done);
  end
  initial begin
    reset = 1; #12; reset = 0;
    tick();
    chk("after-reset-both-idle", core_reset, 2'b11);
    chk("after-reset-no-start", core_start, 2'b00);

    // ---- 场景：10 线程 = 3 块 ----
    thread_count = 8'd10; start = 1;
    tick();
    chk("disp-both-started", core_start, 2'b11);
    chk("disp-reset-cleared", core_reset, 2'b00);
    chk("disp-block0", core_block_id[7:0], 8'd0);
    chk("disp-block1", core_block_id[15:8], 8'd1);
    chk("disp-tc0", core_thread_count[7:0], 8'd4);
    chk("disp-tc1", core_thread_count[15:8], 8'd4);
    chk("disp-total-blocks", uut.total_blocks, 8'd3);

    // core0 先完成 -> 会被安排复位，下一拍领第 3 块
    core_done[0] = 1; tick();
    chk("core0-needs-reset", core_reset[0], 1'b1);
    chk("core0-stopped", core_start[0], 1'b0);
    core_done[0] = 0; tick();
    chk("core0-reblocks", core_start[0], 1'b1);
    chk("core0-last-block", core_block_id[7:0], 8'd2);
    chk("last-block-thread-count", core_thread_count[7:0], 8'd2);

    // 三个块陆续完成
    core_done[1] = 1; tick(); core_done[1] = 0; tick();
    core_done[0] = 1; tick(); core_done[0] = 0; tick();
    chk("all-blocks-done", uut.blocks_done, 8'd3);
    tick();
    chk("kernel-done", done, 1'b1);
    start = 0;

    // ---- 场景：4 线程 = 1 块 ----
    reset = 1; #12; reset = 0;
    thread_count = 8'd4; start = 1;
    tick();
    chk("one-block-total", uut.total_blocks, 8'd1);
    chk("one-block-core0", core_start[0], 1'b1);
    chk("one-block-tc", core_thread_count[7:0], 8'd4);
    chk("one-block-no-extra", core_start[1], 1'b0);
    core_done[0] = 1; tick(); core_done[0] = 0; tick();
    chk("one-block-done", done, 1'b1);
    start = 0;

    // ---- 场景：5 线程 = 2 块 (4 + 1) ----
    reset = 1; #12; reset = 0;
    thread_count = 8'd5; start = 1;
    tick();
    chk("five-two-blocks", uut.total_blocks, 8'd2);
    chk("five-block0-tc", core_thread_count[7:0], 8'd4);
    chk("five-block1-tc", core_thread_count[15:8], 8'd1);
    core_done[0] = 1; core_done[1] = 1; tick();
    core_done[0] = 0; core_done[1] = 0; tick();
    chk("five-done", done, 1'b1);

    reset = 1; #10;
    chk("reset-done", done, 1'b0);
    chk("reset-idle", core_reset, 2'b11);
    reset = 0;

    #5;
    $display("SUMMARY|%0d|%0d", total - errors, total);
    $finish;
  end
endmodule
