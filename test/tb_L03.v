// GPU QUEST GENERATED TESTBENCH
`timescale 1ns/1ps
module tb;
  reg clk = 0;
  always #5 clk = ~clk;

  reg reset = 1, enable = 1;
  reg [2:0] core_state = 3'b000;
  reg [1:0] decoded_alu_arithmetic_mux = 2'b00;
  reg decoded_alu_output_mux = 0;
  reg [7:0] rs = 0, rt = 0;
  wire [7:0] alu_out;

  alu uut(
    .clk(clk), .reset(reset), .enable(enable),
    .core_state(core_state),
    .decoded_alu_arithmetic_mux(decoded_alu_arithmetic_mux),
    .decoded_alu_output_mux(decoded_alu_output_mux),
    .rs(rs), .rt(rt), .alu_out(alu_out)
  );

  integer errors = 0, total = 0;
  task chk(input [255:0] nm, input [63:0] got, input [63:0] want);
    begin
      total = total + 1;
      if (got === want) $display("PASS|%0s", nm);
      else begin errors = errors + 1; $display("FAIL|%0s|%0h|%0h", nm, got, want); end
    end
  endtask

  // 一个 EXECUTE 拍：摆输入，等一个上升沿，查输出
  task exec(input [1:0] amux, input omux, input [7:0] a, input [7:0] b);
    begin
      core_state = 3'b101;
      decoded_alu_arithmetic_mux = amux;
      decoded_alu_output_mux = omux;
      rs = a; rt = b;
      #10;
    end
  endtask

  initial begin
    $dumpfile("build/L03.vcd");
    $dumpvars(0, tb.clk);
    $dumpvars(0, tb.reset);
    $dumpvars(0, tb.enable);
    $dumpvars(0, tb.core_state);
    $dumpvars(0, tb.alu_out);
  end
  initial begin
    reset = 1; core_state = 3'b000; #12; reset = 0;

    exec(2'b00, 0, 8'd3, 8'd4);   chk("ADD", alu_out, 8'd7);
    exec(2'b01, 0, 8'd10, 8'd4);  chk("SUB", alu_out, 8'd6);
    exec(2'b10, 0, 8'd6, 8'd7);   chk("MUL", alu_out, 8'd42);
    exec(2'b11, 0, 8'd100, 8'd7); chk("DIV", alu_out, 8'd14);
    exec(2'b00, 0, 8'd200, 8'd100); chk("ADD-trunc", alu_out, 8'd44);
    exec(2'b01, 0, 8'd3, 8'd10);  chk("SUB-wrap", alu_out, 8'd249);

    // CMP 路径：输出 {5'b0, p, z, n}，n 实际是「不相等」
    exec(2'b00, 1, 8'd5, 8'd3);   chk("CMP-不等", alu_out, 8'h04);
    exec(2'b00, 1, 8'd3, 8'd5);   chk("CMP-不等(反向)", alu_out, 8'h04);
    exec(2'b00, 1, 8'd7, 8'd7);   chk("CMP-相等", alu_out, 8'h02);

    // 非 EXECUTE 拍：必须保持
    core_state = 3'b001; rs = 8'd99; rt = 8'd99; decoded_alu_output_mux = 0; #10;
    chk("hold-非EXECUTE", alu_out, 8'h02);

    // enable=0：必须保持
    core_state = 3'b101; enable = 0; rs = 8'd1; rt = 8'd2; #10;
    chk("hold-enable0", alu_out, 8'h02);
    enable = 1;

    // reset 优先于一切
    reset = 1; #10; chk("reset", alu_out, 8'h00);
    reset = 0;

    #5;
    $display("SUMMARY|%0d|%0d", total - errors, total);
    $finish;
  end
endmodule
