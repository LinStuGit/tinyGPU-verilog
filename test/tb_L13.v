// GPU QUEST GENERATED TESTBENCH
`timescale 1ns/1ps
module tb;
  integer k, cyc;
  reg clk = 0;
  always #5 clk = ~clk;

  reg reset = 1, start = 0;
  reg [7:0] thread_count = 8;

  wire done;
  wire [7:0] pm_addr;
  wire pm_valid;
  reg pm_ready = 0;
  reg [15:0] pm_data = 0;

  reg [15:0] prog [0:255];
  reg [7:0] data_mem [0:255];

  wire [3:0] dm_rv, dm_wv;
  wire [31:0] dm_ra;
  wire [31:0] dm_wa;
  wire [31:0] dm_wd;
  reg [3:0] dm_rr = 0, dm_wr = 0;
  reg [31:0] dm_rd;

  integer errors = 0, total = 0;
  task chk(input [255:0] nm, input [63:0] got, input [63:0] want);
    begin
      total = total + 1;
      if (got === want) $display("PASS|%0s", nm);
      else begin errors = errors + 1; $display("FAIL|%0s|%0h|%0h", nm, got, want); end
    end
  endtask

  gpu uut(
    .clk(clk), .reset(reset), .start(start), .thread_count(thread_count),
    .done(done),
    .program_mem_read_address(pm_addr), .program_mem_read_valid(pm_valid),
    .program_mem_read_ready(pm_ready), .program_mem_read_data(pm_data),
    .data_mem_read_valid(dm_rv), .data_mem_read_address(dm_ra),
    .data_mem_read_ready(dm_rr), .data_mem_read_data(dm_rd),
    .data_mem_write_valid(dm_wv), .data_mem_write_address(dm_wa),
    .data_mem_write_data(dm_wd), .data_mem_write_ready(dm_wr)
  );

  always @(posedge clk) begin
    pm_ready <= 0;
    if (pm_valid) begin
      pm_data <= prog[pm_addr];
      pm_ready <= 1;
    end
  end

  always @(posedge clk) begin
    dm_rr <= 0; dm_wr <= 0;
    for (k = 0; k < 4; k = k + 1) begin
      if (dm_rv[k]) begin dm_rd[k*8 +: 8] <= data_mem[dm_ra[k*8 +: 8]]; dm_rr[k] <= 1; end
      if (dm_wv[k]) begin data_mem[dm_wa[k*8 +: 8]] <= dm_wd[k*8 +: 8]; dm_wr[k] <= 1; end
    end
  end

  // matadd：C[i] = A[i] + B[i]，i = blockIdx*blockDim + threadIdx
  task load_kernel;
    begin
      prog[0]  = 16'b0101_0000_1101_1110; // MUL R0, %blockIdx, %blockDim
      prog[1]  = 16'b0011_0000_0000_1111; // ADD R0, R0, %threadIdx
      prog[2]  = 16'h9100;                // CONST R1, #0   baseA
      prog[3]  = 16'h9208;                // CONST R2, #8   baseB
      prog[4]  = 16'h9310;                // CONST R3, #16  baseC
      prog[5]  = 16'b0011_0100_0001_0000; // ADD R4, R1, R0
      prog[6]  = 16'b0111_0100_0100_0000; // LDR R4, R4
      prog[7]  = 16'b0011_0101_0010_0000; // ADD R5, R2, R0
      prog[8]  = 16'b0111_0101_0101_0000; // LDR R5, R5
      prog[9]  = 16'b0011_0110_0100_0101; // ADD R6, R4, R5
      prog[10] = 16'b0011_0111_0011_0000; // ADD R7, R3, R0
      prog[11] = 16'b1000_0000_0111_0110; // STR R7, R6
      prog[12] = 16'hF000;                // RET
    end
  endtask

  task wait_done(input integer limit);
    begin
      for (cyc = 0; cyc < limit; cyc = cyc + 1) begin
        if (done) cyc = limit;
        else #10;
      end
    end
  endtask

  initial begin
    $dumpfile("build/L13.vcd");
    $dumpvars(0, tb.clk);
    $dumpvars(0, tb.start);
    $dumpvars(0, tb.done);
    $dumpvars(0, tb.core_start);
    $dumpvars(0, tb.core_reset);
    $dumpvars(0, tb.core_done);
  end
  initial begin
    for (k = 0; k < 256; k = k + 1) data_mem[k] = 0;
    for (k = 0; k < 8; k = k + 1) begin
      data_mem[k] = k;           // A = 0..7
      data_mem[8 + k] = k;       // B = 0..7
    end
    load_kernel();
    reset = 1; #12; reset = 0;
    #30;                       // 先让 DCR 锁存 thread_count（真实驱动也是先写 DCR 再 start）
    start = 1;
    wait_done(6000);

    chk("gpu-done", done, 1'b1);
    chk("dcr-latched", uut.dcr_thread_count, 8'd8);
    // C[i] = A[i] + B[i] = 2i （8 个线程 = 2 个 block，两核各跑一块）
    chk("C0", data_mem[16], 8'd0);
    chk("C1", data_mem[17], 8'd2);
    chk("C2", data_mem[18], 8'd4);
    chk("C3", data_mem[19], 8'd6);
    chk("C4", data_mem[20], 8'd8);
    chk("C5", data_mem[21], 8'd10);
    chk("C6", data_mem[22], 8'd12);
    chk("C7", data_mem[23], 8'd14);
    // A/B 不能被内核破坏
    chk("A-intact", data_mem[3], 8'd3);
    chk("B-intact", data_mem[11], 8'd3);
    // 两个块都被派发过（block 0 与 block 1 都出现过）
    chk("two-cores-used", (uut.core_block_id[7:0] != uut.core_block_id[15:8]), 1'b1);

    // 单线程
    start = 0;
    reset = 1; #12; reset = 0;
    for (k = 0; k < 256; k = k + 1) data_mem[k] = 0;
    data_mem[0] = 8'd5; data_mem[8] = 8'd9;
    thread_count = 1;
    #30;                       // 等 DCR 锁存新值
    start = 1;
    wait_done(6000);
    chk("1thread-done", done, 1'b1);
    chk("1thread-C0", data_mem[16], 8'd14);
    chk("1thread-C1-untouched", data_mem[17], 8'd0);

    #5;
    $display("SUMMARY|%0d|%0d", total - errors, total);
    $finish;
  end
endmodule
