// GPU QUEST GENERATED TESTBENCH
`timescale 1ns/1ps
module tb;
  reg clk = 0;
  always #5 clk = ~clk;
  reg reset = 1;
  reg [7:0] rs;
  reg [7:0] rt;
  wire [2:0] nzp;
  integer errors = 0, total = 0;

  nzp_gen uut(
    .rs(rs),
    .rt(rt),
    .nzp(nzp)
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
    $dumpfile("build/L02.vcd");
    $dumpvars(0, tb.rs);
    $dumpvars(0, tb.rt);
    $dumpvars(0, tb.nzp);
  end
  initial begin
    reset = 1;
    #12;
    reset = 0;
    rs = 8'd5;
    rt = 8'd3;
    #10;
    chk("L02-0-nzp", nzp, 3'd4);
    rs = 8'd3;
    rt = 8'd5;
    #10;
    chk("L02-1-nzp", nzp, 3'd4);
    rs = 8'd7;
    rt = 8'd7;
    #10;
    chk("L02-2-nzp", nzp, 3'd2);
    rs = 8'd0;
    rt = 8'd255;
    #10;
    chk("L02-3-nzp", nzp, 3'd4);
    rs = 8'd255;
    rt = 8'd0;
    #10;
    chk("L02-4-nzp", nzp, 3'd4);
    rs = 8'd0;
    rt = 8'd0;
    #10;
    chk("L02-5-nzp", nzp, 3'd2);

    #5;
    $display("SUMMARY|%0d|%0d", total - errors, total);
    if (total == 0) $display("FAIL|TB-NO-CHECKS|0|0");
    $finish;
  end
endmodule
