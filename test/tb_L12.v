// GPU QUEST GENERATED TESTBENCH
`timescale 1ns/1ps
module tb;
  integer k, cyc;
  reg clk = 0;
  always #5 clk = ~clk;

  reg reset = 1, start = 0;
  reg [7:0] block_id = 0, thread_count = 4;
  wire done;

  // 程序内存（同步单通道）
  reg [15:0] prog [0:255];
  reg [7:0] prog_addr;
  wire [7:0] mem_read_address;
  wire mem_read_valid;
  reg mem_read_ready = 0;
  reg [15:0] mem_read_data = 0;
  reg [7:0] prog_read_addr;

  // 数据内存（4 通道）
  reg [7:0] data_mem [0:255];
  wire [3:0] dm_rv, dm_wv;
  wire [31:0] dm_ra;
  wire [31:0] dm_wa;
  wire [31:0] dm_wd;
  reg [3:0] dm_rr = 0, dm_wr = 0;
  reg [31:0] dm_rd;

  core uut(
    .clk(clk), .reset(reset), .start(start),
    .block_id(block_id), .thread_count(thread_count), .done(done),
    .mem_read_address(mem_read_address), .mem_read_valid(mem_read_valid),
    .mem_read_ready(mem_read_ready), .mem_read_data(mem_read_data),
    .data_mem_read_valid(dm_rv), .data_mem_read_address(dm_ra),
    .data_mem_read_ready(dm_rr), .data_mem_read_data(dm_rd),
    .data_mem_write_valid(dm_wv), .data_mem_write_address(dm_wa),
    .data_mem_write_data(dm_wd), .data_mem_write_ready(dm_wr)
  );

  integer errors = 0, total = 0;
  task chk(input [255:0] nm, input [63:0] got, input [63:0] want);
    begin
      total = total + 1;
      if (got === want) $display("PASS|%0s", nm);
      else begin errors = errors + 1; $display("FAIL|%0s|%0h|%0h", nm, got, want); end
    end
  endtask

  // 程序内存模型：valid 后一拍给数据
  always @(posedge clk) begin
    mem_read_ready <= 0;
    if (mem_read_valid) begin
      prog_read_addr <= mem_read_address;
      mem_read_data <= prog[mem_read_address];
      mem_read_ready <= 1;
    end
  end

  // 数据内存模型：读/写各通道独立，valid 后一拍 ready
  always @(posedge clk) begin
    dm_rr <= 0;
    dm_wr <= 0;
    for (k = 0; k < 4; k = k + 1) begin
      if (dm_rv[k]) begin
        dm_rd[k*8 +: 8] <= data_mem[dm_ra[k*8 +: 8]];
        dm_rr[k] <= 1;
      end
      if (dm_wv[k]) begin
        data_mem[dm_wa[k*8 +: 8]] <= dm_wd[k*8 +: 8];
        dm_wr[k] <= 1;
      end
    end
  end

  // 程序：单个线程把 R1 算成 7（MUL 3*2 + CONST），然后 RET
  // 用 4 条指令覆盖取指/译码/算术/退出的完整路径
  task load_prog;
    begin
      // MUL R1, %blockIdx, %blockDim    （block 0 => R1 = 0）
      prog[0] = 16'b0101_0001_1101_1110;
      // CONST R2, #6
      prog[1] = 16'b1001_0010_0000_0110;
      // ADD R3, R2, R1                  R3 = 6 + 0
      prog[2] = 16'b0011_0011_0010_0001;
      // RET
      prog[3] = 16'hF000;
    end
  endtask

  initial begin
    $dumpfile("build/L12.vcd");
    $dumpvars(0, tb.clk);
    $dumpvars(0, tb.core_state);
    $dumpvars(0, tb.instruction);
    $dumpvars(0, tb.pc_0);
    $dumpvars(0, tb.thread_count);
  end
  initial begin
    for (k = 0; k < 256; k = k + 1) data_mem[k] = 0;
    load_prog();
    reset = 1; #12; reset = 0;
    start = 1;

    // 给足够周期直到 done
    for (cyc = 0; cyc < 400; cyc = cyc + 1) begin
      if (done) cyc = 400;
      else #10;
    end

    chk("core-done", done, 1'b1);
    chk("thread0-state-done", uut.core_state, 3'b111);
    // 线程 0 的 R3 应该是 6
    chk("thread0-r3", uut.thread[0].registers.registers[3], 8'd6);
    // 线程 1 的 R3 也是 6（同样的程序，R1=0）
    chk("thread1-r3", uut.thread[1].registers.registers[3], 8'd6);
    // 线程 3 也跑了
    chk("thread3-r3", uut.thread[3].registers.registers[3], 8'd6);
    // %blockDim 应该是 4
    chk("blockDim", uut.thread[0].registers.registers[14], 8'd4);
    // %threadIdx 分别是 0..3
    chk("threadIdx0", uut.thread[0].registers.registers[15], 8'd0);
    chk("threadIdx3", uut.thread[3].registers.registers[15], 8'd3);

    // 只开 2 个线程：多余的两套必须保持全 0
    reset = 1; #12; reset = 0;
    for (k = 0; k < 256; k = k + 1) data_mem[k] = 0;
    thread_count = 2; start = 1;
    for (cyc = 0; cyc < 400; cyc = cyc + 1) begin
      if (done) cyc = 400;
      else #10;
    end
    chk("2threads-done", done, 1'b1);
    chk("thread0-ran", uut.thread[0].registers.registers[3], 8'd6);
    chk("thread2-disabled", uut.thread[2].registers.registers[3], 8'd0);

    #5;
    $display("SUMMARY|%0d|%0d", total - errors, total);
    $finish;
  end
endmodule
