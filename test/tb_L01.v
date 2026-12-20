// GPU QUEST GENERATED TESTBENCH
`timescale 1ns/1ps
module tb;
  reg clk = 0;
  always #5 clk = ~clk;
  reg reset = 1;
  reg [1:0] op;
  reg [7:0] rs;
  reg [7:0] rt;
  wire [7:0] y;
  integer errors = 0, total = 0;

  alu_arith uut(
    .op(op),
    .rs(rs),
    .rt(rt),
    .y(y)
  );
  task chk(input [255:0] nm, input [63:0] got, input [63:0] want);
    begin
      total = total + 1;
      if (got === want) $display("PASS|%0s", nm);
      else begin
        errors = errors + 1;
        $display("FAIL|%0s|%0h|%0h", nm, got, want);
      end
    end
  endtask
  initial begin
    $dumpfile("build/L01.vcd");
    $dumpvars(0, tb.op);
    $dumpvars(0, tb.rs);
    $dumpvars(0, tb.rt);
    $dumpvars(0, tb.y);
  end
  initial begin
    reset = 1;
    #12;
    reset = 0;
    op = 2'd0;
    rs = 8'd3;
    rt = 8'd4;
    #10;
    chk("L01-0-y", y, 8'd7);
    op = 2'd1;
    rs = 8'd10;
    rt = 8'd4;
    #10;
    chk("L01-1-y", y, 8'd6);
    op = 2'd2;
    rs = 8'd6;
    rt = 8'd7;
    #10;
    chk("L01-2-y", y, 8'd42);
    op = 2'd3;
    rs = 8'd100;
    rt = 8'd7;
    #10;
    chk("L01-3-y", y, 8'd14);
    op = 2'd0;
    rs = 8'd200;
    rt = 8'd100;
    #10;
    chk("L01-4-y", y, 8'd44);
    op = 2'd1;
    rs = 8'd3;
    rt = 8'd10;
    #10;
    chk("L01-5-y", y, 8'd249);
    op = 2'd2;
    rs = 8'd16;
    rt = 8'd16;
    #10;
    chk("L01-6-y", y, 8'd0);
    op = 2'd3;
    rs = 8'd255;
    rt = 8'd2;
    #10;
    chk("L01-7-y", y, 8'd127);

    #5;
    $display("SUMMARY|%0d|%0d", total - errors, total);
    if (total == 0) $display("FAIL|TB-NO-CHECKS|0|0");
    $finish;
  end
endmodule
