// GPU QUEST GENERATED TESTBENCH
`timescale 1ns/1ps
module tb;
  reg clk = 0;
  always #5 clk = ~clk;

  reg reset = 1, enable = 1;
  reg [2:0] core_state = 3'b000;
  reg [7:0] current_pc = 0;
  reg [15:0] mem_read_data = 0;
  reg mem_read_ready = 0;
  wire [7:0] mem_read_address;
  wire mem_read_valid;
  wire [15:0] instruction;
  wire instruction_valid;

  integer errors = 0, total = 0;
  task chk(input [255:0] nm, input [63:0] got, input [63:0] want);
    begin
      total = total + 1;
      if (got === want) $display("PASS|%0s", nm);
      else begin errors = errors + 1; $display("FAIL|%0s|%0h|%0h", nm, got, want); end
    end
  endtask

  fetch_unit uut(
    .clk(clk), .reset(reset), .enable(enable), .core_state(core_state),
    .current_pc(current_pc), .mem_read_data(mem_read_data),
    .mem_read_ready(mem_read_ready),
    .mem_read_address(mem_read_address), .mem_read_valid(mem_read_valid),
    .instruction(instruction), .instruction_valid(instruction_valid)
  );

  task tick; begin #10; end endtask

  initial begin
    $dumpfile("build/L09.vcd");
    $dumpvars(0, tb.clk);
    $dumpvars(0, tb.core_state);
    $dumpvars(0, tb.mem_read_valid);
    $dumpvars(0, tb.mem_read_ready);
    $dumpvars(0, tb.instruction);
    $dumpvars(0, tb.instruction_valid);
  end
  initial begin
    reset = 1; #12; reset = 0;

    // 空闲：不举手
    core_state = 3'b000; tick();
    chk("idle-no-valid", mem_read_valid, 1'b0);

    // 进入 FETCH：举手，地址 = current_pc
    current_pc = 8'd12; core_state = 3'b001;
    tick();
    chk("fetch-valid", mem_read_valid, 1'b1);
    chk("fetch-addr", mem_read_address, 8'd12);
    chk("fetch-no-instr-yet", instruction_valid, 1'b0);

    // 程序内存回包
    mem_read_data = 16'b0101000011011110; mem_read_ready = 1;
    tick();
    chk("fetch-instr", instruction, 16'b0101000011011110);
    chk("fetch-instr-valid", instruction_valid, 1'b1);
    chk("fetch-valid-off", mem_read_valid, 1'b0);
    mem_read_ready = 0;

    // FETCHED 等待 DECODE
    core_state = 3'b001; tick();
    chk("fetched-hold", instruction_valid, 1'b1);
    chk("fetched-still-valid", mem_read_valid, 1'b0);

    // DECODE 拍交棒
    core_state = 3'b010; tick();
    chk("decode-handoff", instruction_valid, 1'b0);

    // 能连续取第二条
    current_pc = 8'd13; core_state = 3'b001; tick();
    chk("second-fetch-addr", mem_read_address, 8'd13);
    chk("second-fetch-valid", mem_read_valid, 1'b1);
    mem_read_data = 16'b0011000000001111; mem_read_ready = 1;
    tick();
    chk("second-instr", instruction, 16'b0011000000001111);
    mem_read_ready = 0; core_state = 3'b010; tick();
    chk("second-handoff", instruction_valid, 1'b0);

    reset = 1; tick();
    chk("reset-valid", mem_read_valid, 1'b0);
    chk("reset-instr-valid", instruction_valid, 1'b0);
    reset = 0;

    #5;
    $display("SUMMARY|%0d|%0d", total - errors, total);
    $finish;
  end
endmodule
