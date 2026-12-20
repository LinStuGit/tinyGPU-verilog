// GPU QUEST GENERATED TESTBENCH
`timescale 1ns/1ps
module tb;
  reg clk = 0;
  always #5 clk = ~clk;

  reg reset = 1, enable = 1;
  reg [2:0] core_state = 3'b000;
  reg [15:0] instruction = 0;
  wire [3:0] rd_address, rs_address, rt_address;
  wire [2:0] nzp;
  wire [7:0] immediate;

  integer errors = 0, total = 0;
  task chk(input [255:0] nm, input [63:0] got, input [63:0] want);
    begin
      total = total + 1;
      if (got === want) $display("PASS|%0s", nm);
      else begin errors = errors + 1; $display("FAIL|%0s|%0h|%0h", nm, got, want); end
    end
  endtask

  decoder_fields uut(
    .clk(clk), .reset(reset), .enable(enable), .core_state(core_state),
    .instruction(instruction),
    .rd_address(rd_address), .rs_address(rs_address), .rt_address(rt_address),
    .nzp(nzp), .immediate(immediate)
  );

  task decode(input [15:0] inst);
    begin
      instruction = inst; core_state = 3'b010; #10;
      core_state = 3'b000; #5;
    end
  endtask

  initial begin
    $dumpfile("build/L07.vcd");
    $dumpvars(0, tb.clk);
    $dumpvars(0, tb.core_state);
    $dumpvars(0, tb.instruction);
    $dumpvars(0, tb.rd_address);
    $dumpvars(0, tb.rs_address);
    $dumpvars(0, tb.rt_address);
    $dumpvars(0, tb.immediate);
  end
  initial begin
    reset = 1; #12; reset = 0;

    // MUL R0, %blockIdx, %blockDim = 0101 0000 1101 1110
    decode(16'b0101000011011110);
    chk("mul-rd", rd_address, 4'd0);
    chk("mul-rs", rs_address, 4'd13);
    chk("mul-rt", rt_address, 4'd14);

    // ADD R6, R4, R5 = 0011 0110 0100 0101
    decode(16'b0011011001000101);
    chk("add-rd", rd_address, 4'd6);
    chk("add-rs", rs_address, 4'd4);
    chk("add-rt", rt_address, 4'd5);

    // CONST R3, #16 = 1001 0011 0001 0000
    decode(16'b1001001100010000);
    chk("const-rd", rd_address, 4'd3);
    chk("const-imm", immediate, 8'd16);

    // BRn LOOP -> 0001 1000 0000 1100 （nzp=100, addr=12）
    decode(16'b0001100000001100);
    chk("br-nzp", nzp, 3'b100);
    chk("br-addr", immediate, 8'd12);

    // LDR R4, R4 = 0111 0100 0100 0000
    decode(16'b0111010001000000);
    chk("ldr-rd", rd_address, 4'd4);
    chk("ldr-rs", rs_address, 4'd4);

    // STR R7, R6 = 1000 0000 0111 0110
    decode(16'b1000000001110110);
    chk("str-rs", rs_address, 4'd7);
    chk("str-rt", rt_address, 4'd6);

    // 非 DECODE 拍不更新
    instruction = 16'hFFFF; core_state = 3'b001; #10;
    chk("hold-outside-decode", immediate, 8'h76);
    core_state = 3'b000; #5;

    reset = 1; #10;
    chk("reset-clears", {rd_address, rs_address, rt_address}, 12'd0);
    reset = 0;

    #5;
    $display("SUMMARY|%0d|%0d", total - errors, total);
    $finish;
  end
endmodule
