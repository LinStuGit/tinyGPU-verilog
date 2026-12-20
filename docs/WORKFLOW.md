<!-- GPU QUEST GENERATED FILE -->
# 从零复刻 tiny-gpu：工作流

本仓库的目标：每一关往 `src/` 里新增或修改一个模块，最后得到完整的 tiny-gpu。
`test/`、`tools/`、`docs/` 是项目提供的基础教程代码；**GPU 实现代码全部由你写**。

## 三个命令

```bash
iverilog -s tb -o build/L01.vvp test/tb_L01.v src/alu_arith.v
vvp build/L01.vvp
gtkwave build/L01.vcd
```

- `iverilog`：把测试台 + 你写的源码编译成仿真可执行文件。
  `` 打开 Verilog HDL 子集；`-s tb` 指定顶层是测试台。
- `vvp`：跑仿真。测试台会打印 `PASS|...` / `FAIL|...` 和 `SUMMARY`。
- `gtkwave`：打开 VCD 波形。先在左上角选中信号，再点右下角播放/缩放。

Windows 若 `iverilog` 不在 PATH，用完整路径，例如：

```powershell
& "C:\iverilog\bin\iverilog.exe" -s tb -o build/L01.vvp test/tb_L01.v src/alu_arith.v
```

## 关卡命令表

| 关卡 | 你要写的文件 |  rtl 命令 |
|---|---|---|
| L01 | `src/alu_arith.v` | `iverilog -s tb -o build/L01.vvp test/tb_L01.v src/alu_arith.v` → `vvp build/L01.vvp` |
| L02 | `src/nzp_gen.v` | `iverilog -s tb -o build/L02.vvp test/tb_L02.v src/nzp_gen.v` → `vvp build/L02.vvp` |
| L03 | `src/alu.v` | `iverilog -s tb -o build/L03.vvp test/tb_L03.v src/alu_arith.v src/nzp_gen.v src/alu.v` → `vvp build/L03.vvp` |
| L04 | `src/regfile.v` | `iverilog -s tb -o build/L04.vvp test/tb_L04.v src/regfile.v` → `vvp build/L04.vvp` |
| L05 | `src/pc_unit.v` | `iverilog -s tb -o build/L05.vvp test/tb_L05.v src/pc_unit.v` → `vvp build/L05.vvp` |
| L06 | `src/lsu.v` | `iverilog -s tb -o build/L06.vvp test/tb_L06.v src/lsu.v` → `vvp build/L06.vvp` |
| L07 | `src/decoder_fields.v` | `iverilog -s tb -o build/L07.vvp test/tb_L07.v src/decoder_fields.v` → `vvp build/L07.vvp` |
| L08 | `src/decoder_ctrl.v` | `iverilog -s tb -o build/L08.vvp test/tb_L08.v src/decoder_fields.v src/decoder_ctrl.v` → `vvp build/L08.vvp` |
| L09 | `src/fetch_unit.v` | `iverilog -s tb -o build/L09.vvp test/tb_L09.v src/fetch_unit.v` → `vvp build/L09.vvp` |
| L10 | `src/dispatch.v` | `iverilog -s tb -o build/L10.vvp test/tb_L10.v src/dispatch.v` → `vvp build/L10.vvp` |
| L12 | `src/core.v` | `iverilog -s tb -o build/L12.vvp test/tb_L12.v src/alu_arith.v src/nzp_gen.v src/alu.v src/regfile.v src/pc_unit.v src/lsu.v src/decoder_fields.v src/decoder_ctrl.v src/fetch_unit.v src/core.v` → `vvp build/L12.vvp` |
| L11 | `src/mem_controller.v` | `iverilog -s tb -o build/L11.vvp test/tb_L11.v src/mem_controller.v` → `vvp build/L11.vvp` |
| L13 | `src/gpu.v` | `iverilog -s tb -o build/L13.vvp test/tb_L13.v src/alu_arith.v src/nzp_gen.v src/alu.v src/regfile.v src/pc_unit.v src/lsu.v src/decoder_fields.v src/decoder_ctrl.v src/fetch_unit.v src/core.v src/dispatch.v src/mem_controller.v src/gpu.v` → `vvp build/L13.vvp` |

汇编关用 `node tools/check-asm.js <关卡ID> kernels/<关卡ID>.asm`。
