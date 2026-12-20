<!-- GPU QUEST GENERATED FILE -->
# tiny-gpu ISA（16 位）

字段：`opcode[15:12]`、`nzp[11:9]`、`rd[11:8]`、`rs[7:4]`、`rt[3:0]`。
`CONST` 的立即数与 `BRnzp` 的地址都在 `[7:0]`。`CMP` 的两个源在 `[7:4]` 和 `[3:0]`。

| opcode | 指令 | 说明 |
|---|---|---|
| 0000 | NOP | 空操作 |
| 0001 | BRnzp addr | NZP 命中则跳转 |
| 0010 | CMP Rs, Rt | 比较结果写 NZP |
| 0011 | ADD Rd, Rs, Rt | 加 |
| 0100 | SUB Rd, Rs, Rt | 减 |
| 0101 | MUL Rd, Rs, Rt | 乘 |
| 0110 | DIV Rd, Rs, Rt | 除 |
| 0111 | LDR Rd, Rs | 从 `[Rs]` 读 |
| 1000 | STR Rs, Rt | 把 `Rt` 写到 `[Rs]` |
| 1001 | CONST Rd, #imm | 立即数 |
| 1111 | RET | 线程结束 |

寄存器：R0–R12 读写；R13=`%blockIdx`、R14=`%blockDim`、R15=`%threadIdx` 只读。

**坑**：寄存器无符号，`(rs-rt<0)` 恒假，所以 `nzp[2]` 实际是「不相等」，`nzp[0]` 恒 0。
