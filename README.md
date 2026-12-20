<!-- GPU QUEST GENERATED FILE -->
# tiny-gpu（GPU Quest 增量项目）

这是一个**由你逐步写出来**的 tiny-gpu 仓库。

- `src/`：GPU 实现代码，**全部由玩家编写**
- `kernels/`：汇编内核，**全部由玩家编写**
- `test/`：项目提供的测试台（基础教程代码）
- `docs/`：ISA、工作流、路线图
- `tools/`：汇编检查脚本
- `build/`：仿真输出

从侧边栏的「GPU Quest 关卡」开始，按关卡顺序写。
每关在可见终端里跑 `iverilog` / `vvp`，用 `gtkwave` 看波形。
命令见 [docs/WORKFLOW.md](docs/WORKFLOW.md)。
