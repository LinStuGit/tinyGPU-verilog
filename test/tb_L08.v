// GPU QUEST GENERATED TESTBENCH
`timescale 1ns/1ps
module tb;
  reg clk = 0;
  always #5 clk = ~clk;

  reg reset = 1, enable = 1;
  reg [2:0] core_state = 3'b000;
  reg [15:0] instruction = 0;
  wire reg_we, mem_re, mem_we, nzp_we, alu_out_mux, pc_mux, ret;
  wire [1:0] reg_in_mux, alu_arith_mux;

  integer errors = 0, total = 0;
  task chk(input [255:0] nm, input [63:0] got, input [63:0] want);
    begin
      total = total + 1;
      if (got === want) $display("PASS|%0s", nm);
      else begin errors = errors + 1; $display("FAIL|%0s|%0h|%0h", nm, got, want); end
    end
  endtask

  decoder_ctrl uut(
    .clk(clk), .reset(reset), .enable(enable), .core_state(core_state),
    .instruction(instruction),
    .reg_write_enable(reg_we),
    .mem_read_enable(mem_re), .mem_write_enable(mem_we),
    .nzp_write_enable(nzp_we),
    .reg_input_mux(reg_in_mux),
    .alu_arithmetic_mux(alu_arith_mux),
    .alu_output_mux(alu_out_mux),
    .pc_mux(pc_mux), .ret(ret)
  );

  // 把 9 个控制位打包成一个 16 位向量，便于一次性比对
  wire [15:0] ctrl = {reg_we, mem_re, mem_we, nzp_we, reg_in_mux, alu_arith_mux, alu_out_mux, pc_mux, ret};

  task dec(input [15:0] inst);
    begin
      instruction = inst; core_state = 3'b010; #10;
      core_state = 3'b000; #5;
    end
  endtask

  initial begin
    $dumpfile("build/L08.vcd");
    $dumpvars(0, tb.clk);
    $dumpvars(0, tb.core_state);
    $dumpvars(0, tb.instruction);
    $dumpvars(0, tb.reg_write_enable);
    $dumpvars(0, tb.mem_read_enable);
    $dumpvars(0, tb.mem_write_enable);
    $dumpvars(0, tb.pc_mux);
  end
  initial begin
    reset = 1; #12; reset = 0;

    // {reg_we, mem_re, mem_we, nzp_we, reg_in[1:0], arith[1:0], alu_out, pc_mux, ret}
    dec(16'h0000); chk("NOP",   ctrl, 16'b0_0_0_0_00_00_0_0_0);
    dec(16'h1000); chk("BRnzp", ctrl, 16'b0_0_0_0_00_00_0_1_0);
    dec(16'h2000); chk("CMP",   ctrl, 16'b0_0_0_1_00_00_1_0_0);
    dec(16'h3000); chk("ADD",   ctrl, 16'b1_0_0_0_00_00_0_0_0);
    dec(16'h4000); chk("SUB",   ctrl, 16'b1_0_0_0_00_01_0_0_0);
    dec(16'h5000); chk("MUL",   ctrl, 16'b1_0_0_0_00_10_0_0_0);
    dec(16'h6000); chk("DIV",   ctrl, 16'b1_0_0_0_00_11_0_0_0);
    dec(16'h7000); chk("LDR",   ctrl, 16'b1_1_0_0_01_00_0_0_0);
    dec(16'h8000); chk("STR",   ctrl, 16'b0_0_1_0_00_00_0_0_0);
    dec(16'h9000); chk("CONST", ctrl, 16'b1_0_0_0_10_00_0_0_0);
    dec(16'hF000); chk("RET",   ctrl, 16'b0_0_0_0_00_00_0_0_1);

    // 上一条的控制位不能泄漏到下一条：先 STR 再 NOP
    dec(16'h8000);
    dec(16'h0000); chk("no-leak-nop-after-str", ctrl, 16'b0);

    // 非 DECODE 拍冻结
    instruction = 16'hF000; core_state = 3'b101; #10;
    chk("hold-outside-decode", ctrl, 16'b0);
    core_state = 3'b000; #5;

    reset = 1; #10;
    chk("reset-clears", ctrl, 16'b0);
    reset = 0;

    #5;
    $display("SUMMARY|%0d|%0d", total - errors, total);
    $finish;
  end
endmodule
