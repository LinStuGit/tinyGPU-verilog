<!-- GPU QUEST GENERATED FILE -->
# GPU Quest 路线图

每一关只做一件事；完成后把勾打上。

## 第 0 章

- [ ] T01 CPU 与 GPU：同一道题的两种拆法（theory）
- [ ] T02 tiny-gpu 全景图：6 个部件各管什么（theory）
- [ ] T03 手算一条指令：16 位怎么排（theory）
- [ ] T04 把 11 条指令背成三类：跳转、运算、存取（theory）
- [ ] T05 Kernel 怎么变成 8 份：thread 化与分配（theory）
## 第 1 章

- [ ] L01 算术选择器：一条指令，四种运算（verilog）
- [ ] L02 NZP：把「比大小」压成 3 个 bit（verilog）
- [ ] L03 完整 ALU：加上时钟、使能与状态门控（verilog）
## 第 2 章

- [ ] L04 寄存器堆：16 个格子，谁许你写？（verilog）
- [ ] L05 PC 与 NZP：一条指令走 6 拍，谁来记路（verilog）
- [ ] L06 LSU：线程怎么和 256 字节的内存说话（verilog）
## 第 3 章

- [ ] L07 Decoder 上半场：把 16 位切成 5 个字段（verilog）
- [ ] L08 Decoder 下半场：12 个控制信号的真值表（verilog）
- [ ] L09 Fetcher + Scheduler：6 拍的人生（verilog）
## 第 4 章

- [ ] L10 Dispatcher：把 10 个线程塞进 2 个核（verilog）
- [ ] L12 Core 总装：把 4 个线程和 1 个调度器焊在一起（verilog）
- [ ] L11 Memory Controller：8 个 LSU 抢 4 条通道（verilog）
## 第 5 章

- [ ] L13 GPU 顶层：两颗核、两条总线、一个 done（verilog）
## 第 6 章

- [ ] A01 第一个内核：让 4 个线程各写一个字节（asm）
- [ ] A02 向量加法：复刻 tiny-gpu 的 matadd（asm）
- [ ] A03 循环：在只有 13 个寄存器的机器上做点积（asm）
- [ ] A04 矩阵乘：复刻 tiny-gpu 的 matmul（asm）
## 第 7 章

- [ ] E01 把 GPU 焊到板子上：内存、时钟与数码管（theory）

最终目标：`src/` 下有完整 tiny-gpu 的全部模块，`kernels/` 下有 matadd/matmul。
