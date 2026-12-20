/*
 * GPU Quest — tiny-gpu ISA 的汇编器与参考模拟器
 *
 * 为什么游戏里要自带一个软件模型：
 *   tiny-gpu 的汇编关卡（内核编程）不可能每次都跑完整的 RTL + 内存模型，
 *   所以这里按 tiny-gpu 的确切语义写一个逐指令解释器，作为汇编关卡的判题器。
 *   语义严格对齐 src/decoder.sv / alu.sv / pc.sv / lsu.sv / registers.sv：
 *   - 8 位数据、16 位指令、13 个自由寄存器 + 3 个只读寄存器
 *   - CMP 把 (rs-rt) 的无符号比较结果写 NZP：P=非零、Z=相等、N 恒 0
 *     （tiny-gpu 里 rs/rt 是无符号 reg，`rs - rt > 0` 对无符号就是「不相等」，
 *      所以 BRn 实际是「branch if not equal」——这是原版一个著名的小坑）
 *   - 每条 RET 结束该线程；线程按 block 顺序dispatch，%blockDim 取 THREADS_PER_BLOCK
 */
'use strict';

(function (root, factory) {
  if (typeof module === 'object' && module.exports) module.exports = factory();
  else root.GQ_GPU = factory();
})(typeof self !== 'undefined' ? self : this, function () {
  const OP = {
    NOP: 0b0000, BRnzp: 0b0001, CMP: 0b0010,
    ADD: 0b0011, SUB: 0b0100, MUL: 0b0101, DIV: 0b0110,
    LDR: 0b0111, STR: 0b1000, CONST: 0b1001, RET: 0b1111
  };
  const OPNAME = Object.fromEntries(Object.entries(OP).map(([k, v]) => [v, k]));

  // 特殊寄存器
  const REGNAME = { '%blockIdx': 13, '%blockDim': 14, '%threadIdx': 15 };
  const regName = (n) => (n < 13 ? 'R' + n : n === 13 ? '%blockIdx' : n === 14 ? '%blockDim' : '%threadIdx');

  function parseReg(tok) {
    const t = tok.trim();
    if (REGNAME[t] !== undefined) return REGNAME[t];
    const m = /^R(\d+)$/i.exec(t);
    if (m) {
      const n = Number(m[1]);
      if (n < 0 || n > 15) throw new Error(`寄存器越界: ${t}（tiny-gpu 只有 R0-R12 可写）`);
      return n;
    }
    throw new Error(`无法识别的寄存器: ${t}`);
  }

  function parseImm(tok) {
    const t = tok.trim().replace(/^#/, '');
    if (/^\d+$/.test(t)) {
      const v = Number(t);
      if (v < 0 || v > 255) throw new Error(`8 位立即数越界: ${t}（0..255）`);
      return v;
    }
    if (/^0x[0-9a-f]+$/i.test(t)) return parseInt(t, 16) & 0xff;
    if (/^'.'$/.test(t)) return t.charCodeAt(1) & 0xff;
    throw new Error(`无法识别的立即数: ${tok}`);
  }

  function encodeNzp(cond) {
    // 位 [2]=N [1]=Z [0]=P
    let bits = 0;
    for (const ch of cond.toLowerCase()) {
      if (ch === 'n') bits |= 4;
      else if (ch === 'z') bits |= 2;
      else if (ch === 'p') bits |= 1;
      else throw new Error(`BRnzp 条件非法: ${cond}`);
    }
    if (!bits) throw new Error('BRnzp 条件不能为空');
    return bits;
  }

  /**
   * 汇编源码 → { words:number[], data:number[], threads:number, labels:Map, listing:[] }
   * 语法：`.threads N` / `.data 1 2 3` / `LABEL:` / 指令。
   */
  function assemble(src) {
    const lines = String(src || '').split(/\r?\n/);
    const data = [];
    let threads = null;
    const items = []; // {label?, text, lineNo}

    for (let i = 0; i < lines.length; i++) {
      let line = lines[i];
      const hash = line.indexOf(';');
      if (hash >= 0) line = line.slice(0, hash);
      line = line.trim();
      if (!line) continue;

      if (/^\.threads\b/i.test(line)) {
        threads = parseImm(line.replace(/^\.threads\s*/i, ''));
        continue;
      }
      if (/^\.data\b/i.test(line)) {
        const rest = line.replace(/^\.data\s*/i, '').trim();
        if (rest) {
          for (const tok of rest.split(/[\s,]+/)) {
            if (!tok) continue;
            const v = parseImm(tok);
            if (data.length >= 256) throw new Error('数据内存只有 256 行（8 位地址）');
            data.push(v);
          }
        }
        continue;
      }
      // 标签（可以单独一行，也可以和指令同行）
      let label = null;
      const lm = /^([A-Za-z_]\w*)\s*:(.*)$/.exec(line);
      if (lm) {
        label = lm[1];
        line = lm[2].trim();
      }
      if (!line) { if (label) items.push({ label, text: '', lineNo: i + 1 }); continue; }
      items.push({ label, text: line, lineNo: i + 1 });
    }

    // 两遍：先定位标签地址
    const labels = new Map();
    let addr = 0;
    for (const it of items) {
      if (it.label) {
        if (labels.has(it.label)) throw new Error(`重复标签: ${it.label}`);
        labels.set(it.label, addr);
      }
      if (it.text) addr++;
    }
    if (addr > 256) throw new Error(`程序内存只有 256 条（8 位 PC），当前 ${addr} 条`);
    if (threads === null) throw new Error('缺少 `.threads N` 声明：内核要用几个线程');

    const words = [];
    const listing = [];
    for (const it of items) {
      if (!it.text) continue;
      try {
        const w = encodeLine(it.text, labels);
        words.push(w);
        listing.push({ addr: words.length - 1, word: w, text: it.text });
      } catch (e) {
        throw new Error(`第 ${it.lineNo} 行「${it.text}」: ${e.message}`);
      }
    }
    return { words, data, threads, labels, listing };
  }

  function splitArgs(s) {
    return s.split(',').map((x) => x.trim()).filter((x) => x.length);
  }

  function target(args, labels) {
    const raw = args[args.length - 1];
    if (/^\d+$/.test(raw)) return parseImm(raw);
    if (!labels.has(raw)) throw new Error(`找不到标签 ${raw}`);
    const a = labels.get(raw);
    if (a > 255) throw new Error(`分支目标超出 8 位地址: ${raw}`);
    return a;
  }

  function encodeLine(text, labels) {
    const m = /^([A-Za-z_]\w*)\s*(.*)$/.exec(text);
    if (!m) throw new Error('不是合法指令');
    const mnem = m[1];
    const rest = m[2].trim();
    const args = rest ? splitArgs(rest) : [];
    const up = mnem.toUpperCase();

    if (up === 'NOP') return (OP.NOP << 12);
    if (up === 'RET') return (OP.RET << 12);

    if (up === 'CMP') {
      // 注意：CMP 的两个源寄存器在 [7:4] 和 [3:0]，[11:8] 段闲置
      if (args.length !== 2) throw new Error('CMP 需要 2 个操作数: CMP Rs, Rt');
      return (OP.CMP << 12) | (parseReg(args[0]) << 4) | parseReg(args[1]);
    }
    if (['ADD', 'SUB', 'MUL', 'DIV'].includes(up)) {
      if (args.length !== 3) throw new Error(`${up} 需要 3 个操作数: ${up} Rd, Rs, Rt`);
      return (OP[up] << 12) | (parseReg(args[0]) << 8) | (parseReg(args[1]) << 4) | parseReg(args[2]);
    }
    if (up === 'LDR') {
      if (args.length !== 2) throw new Error('LDR 需要 2 个操作数: LDR Rd, Rs');
      return (OP.LDR << 12) | (parseReg(args[0]) << 8) | (parseReg(args[1]) << 4);
    }
    if (up === 'STR') {
      if (args.length !== 2) throw new Error('STR 需要 2 个操作数: STR Rs, Rt（地址在 Rs，数据在 Rt）');
      return (OP.STR << 12) | (parseReg(args[0]) << 4) | parseReg(args[1]);
    }
    if (up === 'CONST') {
      if (args.length !== 2) throw new Error('CONST 需要 2 个操作数: CONST Rd, #imm');
      return (OP.CONST << 12) | (parseReg(args[0]) << 8) | parseImm(args[1]);
    }
    // BRnzp / BRn / BRz / BRp / BRnz ...
    const bm = /^BR([NZP]+)$/i.exec(mnem);
    if (bm) {
      const cond = bm[1];
      const nzp = encodeNzp(cond);
      if (args.length === 1) return (OP.BRnzp << 12) | (nzp << 9) | target(args, labels);
      if (args.length === 2) {
        const extra = encodeNzp(args[0]);
        if (extra !== nzp) throw new Error(`条件重复/冲突: BR${cond} ${args[0]}, ...`);
        return (OP.BRnzp << 12) | (nzp << 9) | target(args, labels);
      }
      throw new Error('BR 需要 1 或 2 个操作数');
    }
    if (up === 'BRNZP') {
      if (args.length !== 2) throw new Error('BRnzp 需要 2 个操作数: BRnzp nzp, label');
      return (OP.BRnzp << 12) | (encodeNzp(args[0]) << 9) | target(args, labels);
    }
    throw new Error(`未知指令: ${mnem}`);
  }

  function decode(word) {
    const opcode = (word >> 12) & 0xf;
    return {
      opcode,
      name: OPNAME[opcode] || 'UNKNOWN',
      rd: (word >> 8) & 0xf,
      rs: (word >> 4) & 0xf,
      rt: word & 0xf,
      nzp: (word >> 9) & 0x7,
      imm: word & 0xff
    };
  }

  function disasm(word) {
    const d = decode(word);
    switch (d.opcode) {
      case OP.NOP: return 'NOP';
      case OP.RET: return 'RET';
      case OP.CMP: return `CMP ${regName(d.rs)}, ${regName(d.rt)}`;
      case OP.ADD: case OP.SUB: case OP.MUL: case OP.DIV:
        return `${d.name} ${regName(d.rd)}, ${regName(d.rs)}, ${regName(d.rt)}`;
      case OP.LDR: return `LDR ${regName(d.rd)}, ${regName(d.rs)}`;
      case OP.STR: return `STR ${regName(d.rs)}, ${regName(d.rt)}`;
      case OP.CONST: return `CONST ${regName(d.rd)}, #${d.imm}`;
      case OP.BRnzp: {
        const c = (d.nzp & 4 ? 'n' : '') + (d.nzp & 2 ? 'z' : '') + (d.nzp & 1 ? 'p' : '');
        return `BR${c || 'nzp'} ${d.imm}`;
      }
      default: return `0x${word.toString(16).padStart(4, '0')}`;
    }
  }

  /**
   * 逐指令执行内核（RTL 语义的软件等价物）。
   * opts: { tpb = 4, cores = 2, maxSteps = 200000 }
   * 返回 { mem, threads:[{id, blockId, blockDim, threadIdx, regs, steps}], cycles, done, error }
   */
  function run(prog, opts) {
    const o = Object.assign({ tpb: 4, cores: 2, maxSteps: 200000 }, opts || {});
    const words = prog.words;
    const mem = new Uint8Array(256);
    for (let i = 0; i < prog.data.length && i < 256; i++) mem[i] = prog.data[i] & 0xff;
    const threadCount = prog.threads;
    if (!threadCount) return { error: '.threads 必须 >= 1', mem, threads: [] };

    const totalBlocks = Math.ceil(threadCount / o.tpb);
    const threads = [];
    let steps = 0;
    let error = null;

    for (let b = 0; b < totalBlocks && !error; b++) {
      const inBlock = b === totalBlocks - 1
        ? threadCount - b * o.tpb
        : o.tpb;
      for (let t = 0; t < inBlock && !error; t++) {
        const tid = b * o.tpb + t;
        const regs = new Uint8Array(16);
        regs[13] = b;              // %blockIdx
        regs[14] = o.tpb;          // %blockDim
        regs[15] = t;              // %threadIdx = block 内局部编号（tiny-gpu 的 THREAD_ID 参数）
        let pc = 0;
        let nzp = 0;
        let mySteps = 0;
        let finished = false;

        while (!finished) {
          if (mySteps > o.maxSteps) { error = `线程 ${tid} 超过 ${o.maxSteps} 步仍未 RET（死循环？）`; break; }
          if (pc < 0 || pc >= 256) { error = `线程 ${tid} 的 PC 越界: ${pc}`; break; }
          const word = words[pc] || 0;
          const d = decode(word);
          let nextPc = pc + 1;
          mySteps++; steps++;

          switch (d.opcode) {
            case OP.NOP: break;
            case OP.RET: finished = true; break;
            case OP.CMP: {
              const diff = (regs[d.rs] - regs[d.rt]) & 0xff;
              // 对齐 alu.sv：nzp[2]=(rs-rt>0) → 无符号下等价于「不相等」
              // nzp[1]=(rs-rt==0)，nzp[0]=(rs-rt<0) 恒 0（8 位无符号减法不会为负）
              nzp = (diff !== 0 ? 4 : 0) | (diff === 0 ? 2 : 0);
              break;
            }
            case OP.ADD: regs[d.rd] = (regs[d.rs] + regs[d.rt]) & 0xff; break;
            case OP.SUB: regs[d.rd] = (regs[d.rs] - regs[d.rt]) & 0xff; break;
            case OP.MUL: regs[d.rd] = (regs[d.rs] * regs[d.rt]) & 0xff; break;
            case OP.DIV:
              if (regs[d.rt] === 0) { error = `线程 ${tid}: DIV 除零（RTL 里会得到 x）`; break; }
              regs[d.rd] = Math.floor(regs[d.rs] / regs[d.rt]) & 0xff;
              break;
            case OP.LDR: regs[d.rd] = mem[regs[d.rs] & 0xff]; break;
            case OP.STR: mem[regs[d.rs] & 0xff] = regs[d.rt] & 0xff; break;
            case OP.CONST: if (d.rd < 13) regs[d.rd] = d.imm; break;
            case OP.BRnzp:
              if (nzp & d.nzp) nextPc = d.imm;
              break;
            default:
              error = `线程 ${tid}: 未知指令 0x${word.toString(16)} @ ${pc}`;
          }
          if (error) break;
          pc = nextPc;
        }
        threads.push({
          id: tid, blockId: b, blockDim: o.tpb, threadIdx: tid,
          regs: Array.from(regs), steps: mySteps
        });
      }
    }
    return { mem, threads, steps, done: !error, error, threadCount, tpb: o.tpb, blocks: totalBlocks };
  }

  return { assemble, decode, disasm, run, OP, OPNAME, regName };
});