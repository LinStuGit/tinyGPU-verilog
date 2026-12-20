// GPU QUEST GENERATED TESTBENCH
`timescale 1ns/1ps
module tb;
  reg clk = 0;
  always #5 clk = ~clk;

  reg reset = 1, enable = 1;
  reg [2:0] core_state = 3'b000;
  reg [2:0] decoded_nzp = 3'b000;
  reg [7:0] decoded_immediate = 0;
  reg nzp_write_enable = 0, pc_mux = 0;
  reg [7:0] alu_out = 0;
  wire [7:0] current_pc, next_pc;

  integer errors = 0, total = 0;
  task chk(input [255:0] nm, input [63:0] got, input [63:0] want);
    begin
      total = total + 1;
      if (got === want) $display("PASS|%0s", nm);
      else begin errors = errors + 1; $display("FAIL|%0s|%0h|%0h", nm, got, want); end
    end
  endtask

  pc_unit uut(
    .clk(clk), .reset(reset), .enable(enable), .core_state(core_state),
    .decoded_nzp(decoded_nzp), .decoded_immediate(decoded_immediate),
    .decoded_nzp_write_enable(nzp_write_enable), .decoded_pc_mux(pc_mux),
    .alu_out(alu_out), .current_pc(current_pc), .next_pc(next_pc)
  );

  task step(input mux, input [2:0] dnzp, input [7:0] imm, input nwe, input [7:0] aout);
    begin
      pc_mux = mux; decoded_nzp = dnzp; decoded_immediate = imm;
      nzp_write_enable = nwe; alu_out = aout;
      core_state = 3'b101; #10;
      core_state = 3'b110; #10;
      core_state = 3'b001; #10;
    end
  endtask

  initial begin
    $dumpfile("build/L05.vcd");
    $dumpvars(0, tb.clk);
    $dumpvars(0, tb.core_state);
    $dumpvars(0, tb.current_pc);
    $dumpvars(0, tb.next_pc);
    $dumpvars(0, tb.decoded_pc_mux);
  end
  initial begin
    reset = 1; #12; reset = 0;

    step(0, 3'b000, 8'd0, 0, 8'd0);
    chk("seq-0-to-1", current_pc, 8'd1);
    step(0, 3'b000, 8'd0, 0, 8'd0);
    chk("seq-1-to-2", current_pc, 8'd2);
    step(0, 3'b000, 8'd0, 0, 8'd0);
    chk("seq-next-pc", next_pc, 8'd3);

    // CMP 写入 NZP：不相等 => 100
    step(0, 3'b000, 8'd0, 1, 8'h04);
    chk("nzp-latch-neq", (uut.nzp), 3'b100);

    // BRn(mask 100) 命中
    step(1, 3'b100, 8'd40, 0, 8'd0);
    chk("brn-taken", current_pc, 8'd40);

    // BRz(mask 010) 不命中
    step(1, 3'b010, 8'd200, 0, 8'd0);
    chk("brz-not-taken", current_pc, 8'd41);

    // CMP 相等 => 010
    step(0, 3'b000, 8'd0, 1, 8'h02);
    chk("nzp-latch-eq", (uut.nzp), 3'b010);
    step(1, 3'b010, 8'd7, 0, 8'd0);
    chk("brz-taken", current_pc, 8'd7);

    // 混合 mask 110 命中（z 位）
    step(1, 3'b110, 8'd99, 0, 8'd0);
    chk("brnz-taken", current_pc, 8'd99);

    // 无 pc_mux 时即便 nzp 命中也不跳
    step(0, 3'b111, 8'd5, 0, 8'd0);
    chk("no-mux-no-jump", current_pc, 8'd100);

    // 非 EXECUTE/UPDATE 拍 PC 冻结
    core_state = 3'b010; #20;
    chk("freeze-in-decode", current_pc, 8'd100);

    // nzp_write_enable=0 不改 nzp
    step(0, 3'b000, 8'd0, 0, 8'h07);
    chk("nzp-hold", (uut.nzp), 3'b010);

    reset = 1; #10;
    chk("reset-pc", current_pc, 8'd0);
    reset = 0;

    #5;
    $display("SUMMARY|%0d|%0d", total - errors, total);
    $finish;
  end
endmodule
