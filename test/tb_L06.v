// GPU QUEST GENERATED TESTBENCH
`timescale 1ns/1ps
module tb;
  reg clk = 0;
  always #5 clk = ~clk;

  reg reset = 1, enable = 1;
  reg [2:0] core_state = 3'b000;
  reg mem_read_enable = 0, mem_write_enable = 0;
  reg [7:0] rs = 0, rt = 0;
  reg mem_read_ready = 0, mem_write_ready = 0;
  reg [7:0] mem_read_data = 0;
  wire mem_read_valid, mem_write_valid;
  wire [7:0] mem_read_address, mem_write_address, mem_write_data, lsu_out;
  wire [1:0] lsu_state;

  integer errors = 0, total = 0;
  task chk(input [255:0] nm, input [63:0] got, input [63:0] want);
    begin
      total = total + 1;
      if (got === want) $display("PASS|%0s", nm);
      else begin errors = errors + 1; $display("FAIL|%0s|%0h|%0h", nm, got, want); end
    end
  endtask

  lsu uut(
    .clk(clk), .reset(reset), .enable(enable), .core_state(core_state),
    .decoded_mem_read_enable(mem_read_enable),
    .decoded_mem_write_enable(mem_write_enable),
    .rs(rs), .rt(rt),
    .mem_read_valid(mem_read_valid), .mem_read_address(mem_read_address),
    .mem_read_ready(mem_read_ready), .mem_read_data(mem_read_data),
    .mem_write_valid(mem_write_valid), .mem_write_address(mem_write_address),
    .mem_write_data(mem_write_data), .mem_write_ready(mem_write_ready),
    .lsu_state(lsu_state), .lsu_out(lsu_out)
  );

  task tick; begin #10; end endtask

  initial begin
    $dumpfile("build/L06.vcd");
    $dumpvars(0, tb.clk);
    $dumpvars(0, tb.core_state);
    $dumpvars(0, tb.lsu_state);
    $dumpvars(0, tb.mem_read_valid);
    $dumpvars(0, tb.mem_read_ready);
    $dumpvars(0, tb.lsu_out);
  end
  initial begin
    reset = 1; #12; reset = 0;

    tick();
    chk("idle-no-valid", {mem_read_valid, mem_write_valid}, 2'b00);

    // ---- LDR ----
    rs = 8'd20; rt = 8'd0;
    core_state = 3'b011; mem_read_enable = 1;
    tick();                       // IDLE -> REQUESTING
    chk("ldr-state-requesting", lsu_state, 2'b01);
    tick();                       // REQUESTING -> WAITING
    chk("ldr-addr", mem_read_address, 8'd20);
    chk("ldr-valid", mem_read_valid, 1'b1);
    chk("ldr-no-write-valid", mem_write_valid, 1'b0);
    chk("ldr-state-waiting", lsu_state, 2'b10);

    // ready 未到：保持
    core_state = 3'b100; mem_read_data = 8'd55; tick();
    chk("ldr-hold-valid", mem_read_valid, 1'b1);
    chk("ldr-no-data-yet", lsu_out, 8'd0);

    // ready 到来：锁数据、撤 valid、进 DONE
    mem_read_ready = 1; tick();
    chk("ldr-data", lsu_out, 8'd55);
    chk("ldr-valid-off", mem_read_valid, 1'b0);
    chk("ldr-state-done", lsu_state, 2'b11);

    // DONE 必须等 UPDATE 才回 IDLE
    mem_read_ready = 0; core_state = 3'b101; tick();
    chk("ldr-wait-update", lsu_state, 2'b11);
    core_state = 3'b110; tick();
    chk("ldr-back-idle", lsu_state, 2'b00);
    mem_read_enable = 0; core_state = 3'b000; tick();

    // ---- STR ----
    rs = 8'd33; rt = 8'd77;
    core_state = 3'b011; mem_write_enable = 1;
    tick();
    chk("str-state-requesting", lsu_state, 2'b01);
    tick();
    chk("str-addr", mem_write_address, 8'd33);
    chk("str-data", mem_write_data, 8'd77);
    chk("str-valid", mem_write_valid, 1'b1);
    chk("str-no-read-valid", mem_read_valid, 1'b0);

    core_state = 3'b100; tick();
    chk("str-hold-valid", mem_write_valid, 1'b1);
    mem_write_ready = 1; tick();
    chk("str-valid-off", mem_write_valid, 1'b0);
    chk("str-state-done", lsu_state, 2'b11);
    core_state = 3'b110; mem_write_ready = 0; tick();
    chk("str-back-idle", lsu_state, 2'b00);
    mem_write_enable = 0; core_state = 3'b000; tick();

    // ---- 第二次读（复用）----
    rs = 8'd9; core_state = 3'b011; mem_read_enable = 1;
    tick(); tick();
    chk("reuse-addr", mem_read_address, 8'd9);
    chk("reuse-valid", mem_read_valid, 1'b1);
    mem_read_ready = 1; tick();
    chk("reuse-data", lsu_out, 8'd55);
    mem_read_enable = 0; mem_read_ready = 0; core_state = 3'b110; tick();

    // reset
    reset = 1; tick();
    chk("reset-state", lsu_state, 2'b00);
    chk("reset-valid", mem_read_valid, 1'b0);
    reset = 0;

    #5;
    $display("SUMMARY|%0d|%0d", total - errors, total);
    $finish;
  end
endmodule
