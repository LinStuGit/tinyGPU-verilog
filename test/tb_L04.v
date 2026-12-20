// GPU QUEST GENERATED TESTBENCH
`timescale 1ns/1ps
module tb;
  reg clk = 0;
  always #5 clk = ~clk;

  reg reset = 1, enable = 1;
  reg [2:0] core_state = 3'b000;
  reg [3:0] rd = 0, rs_addr = 0, rt_addr = 0;
  reg write_enable = 0;
  reg [1:0] reg_input_mux = 2'b00;
  reg [7:0] alu_out = 0, mem_read_data = 0, immediate = 0;
  reg [3:0] block_id = 0;
  reg [7:0] thread_id = 0;
  wire [7:0] rs, rt;

  integer errors = 0, total = 0;
  task chk(input [255:0] nm, input [63:0] got, input [63:0] want);
    begin
      total = total + 1;
      if (got === want) $display("PASS|%0s", nm);
      else begin errors = errors + 1; $display("FAIL|%0s|%0h|%0h", nm, got, want); end
    end
  endtask

  regfile uut(
    .clk(clk), .reset(reset), .enable(enable), .core_state(core_state),
    .decoded_rd_address(rd), .decoded_rs_address(rs_addr), .decoded_rt_address(rt_addr),
    .decoded_reg_write_enable(write_enable), .decoded_reg_input_mux(reg_input_mux),
    .alu_out(alu_out), .mem_read_data(mem_read_data), .decoded_immediate(immediate),
    .block_id(block_id), .thread_id(thread_id),
    .rs(rs), .rt(rt)
  );

  task write_reg(input [3:0] r, input [1:0] sel, input [7:0] v);
    begin
      rd = r; reg_input_mux = sel; write_enable = 1;
      alu_out = v; mem_read_data = v; immediate = v;
      core_state = 3'b110; #10;
      write_enable = 0; core_state = 3'b000; #5;
    end
  endtask

  task read_reg(input [3:0] a, input [3:0] b);
    begin
      rs_addr = a; rt_addr = b; core_state = 3'b011; #10;
      core_state = 3'b000; #5;
    end
  endtask

  initial begin
    $dumpfile("build/L04.vcd");
    $dumpvars(0, tb.clk);
    $dumpvars(0, tb.core_state);
    $dumpvars(0, tb.decoded_rd_address);
    $dumpvars(0, tb.alu_out);
    $dumpvars(0, tb.rs);
    $dumpvars(0, tb.rt);
  end
  initial begin
    block_id = 4'd2; thread_id = 8'd6;
    reset = 1; #12; reset = 0;

    #10;
    chk("ident-blockIdx", (uut.registers[13]), 8'd2);
    chk("ident-blockDim", (uut.registers[14]), 8'd4);
    chk("ident-threadIdx", (uut.registers[15]), 8'd6);

    write_reg(4'd3, 2'b00, 8'd42);
    read_reg(4'd3, 4'd0);
    chk("write-alu-then-read", rs, 8'd42);

    write_reg(4'd5, 2'b01, 8'd77);
    read_reg(4'd0, 4'd5);
    chk("write-mem-then-read", rt, 8'd77);

    write_reg(4'd7, 2'b10, 8'd19);
    read_reg(4'd7, 4'd0);
    chk("write-imm-then-read", rs, 8'd19);

    // 只读守卫
    rd = 4'd13; write_enable = 1; alu_out = 8'd99; core_state = 3'b110; #10;
    chk("guard-rd13", (uut.registers[13]), 8'd2);
    rd = 4'd14; #10; chk("guard-rd14", (uut.registers[14]), 8'd4);
    rd = 4'd15; #10; chk("guard-rd15", (uut.registers[15]), 8'd6);
    write_enable = 0; core_state = 3'b000; #5;

    // write_enable=0 不写
    rd = 4'd4; alu_out = 8'd55; core_state = 3'b110; #10;
    core_state = 3'b000; #5;
    read_reg(4'd4, 4'd0);
    chk("no-write-without-enable", rs, 8'd0);

    // 非 REQUEST 拍不刷新 rs/rt
    read_reg(4'd7, 4'd0);
    chk("read-before-hold", rs, 8'd19);
    rs_addr = 4'd3; rt_addr = 4'd5; core_state = 3'b101; #10;
    chk("hold-outside-request", rs, 8'd19);
    core_state = 3'b000; #5;

    // 非 UPDATE 拍不写回
    rd = 4'd9; write_enable = 1; alu_out = 8'd88; core_state = 3'b101; #10;
    core_state = 3'b000; write_enable = 0; #5;
    chk("no-write-outside-update", (uut.registers[9]), 8'd0);

    // enable=0 冻结
    enable = 0; write_reg(4'd10, 2'b00, 8'd1); enable = 1;
    chk("enable0-freezes", (uut.registers[10]), 8'd0);

    reset = 1; #10;
    chk("reset-clears", (uut.registers[3]), 8'd0);
    reset = 0;

    #5;
    $display("SUMMARY|%0d|%0d", total - errors, total);
    $finish;
  end
endmodule
