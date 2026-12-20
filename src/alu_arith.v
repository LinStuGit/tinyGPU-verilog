// L01 · 算术选择器：一条指令，四种运算
// 目标模块：alu_arith
// 接口与行为要求见侧边栏微课。请从零实现，不要复制参考实现。

module alu_arith (
    input [1:0] op,
    input [7:0] rs,
    input [7:0] rt,

    output reg [7:0] y
);

always @* begin
    case (op)
        2'b00: y = rs + rt;   // ADD
        2'b01: y = rs - rt;   // SUB
        2'b10: y = rs * rt;   // MUL
        2'b11: y = rs / rt;   // DIV
    endcase
end
    
endmodule