// L02 · NZP：把「比大小」压成 3 个 bit
// 目标模块：nzp_gen
// 接口与行为要求见侧边栏微课。请从零实现，不要复制参考实现。

module nzp_gen (
    input [7:0] rs,
    input [7:0] rt,

    output reg [2:0] nzp
);

always @(*) begin
    nzp[0] = 0;
    nzp[1] = rs == rt;
    nzp[2] = rs != rt;
end
    
endmodule