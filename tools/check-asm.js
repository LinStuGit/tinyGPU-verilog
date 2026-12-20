#!/usr/bin/env node
// GPU QUEST GENERATED TOOL — 汇编内核检查
'use strict';
const fs = require('fs');
const G = require('./gq-gpu.js');
const id = process.argv[2];
const file = process.argv[3];
if (!id || !file) { console.error('用法: node tools/check-asm.js <关卡ID> kernels/<关卡ID>.asm'); process.exit(1); }
const code = fs.readFileSync(file, 'utf8');
const spec = require('./asm-spec.js')[id];
if (!spec) { console.error('未知关卡: ' + id); process.exit(1); }
let prog;
try { prog = G.assemble(code); } catch (e) { console.error("编译失败: " + e.message); process.exit(1); }
if (spec.data) prog.data = spec.data.slice();
const sim = G.run(prog, { tpb: spec.tpb || 4 });
let pass = 0;
for (const c of spec.checks || []) {
  let got;
  try { got = c.get({ prog, sim, mem: sim.mem, threads: sim.threads }); } catch (e) { got = "ERR:" + e.message; }
  const want = c.want;
  const ok = Array.isArray(want) ? Array.isArray(got) && want.length === got.length && want.every((w, i) => w === got[i]) : got === want;
  if (ok) pass++;
  console.log((ok ? "PASS|" : "FAIL|") + c.name + (ok ? "" : "|" + got + "|" + want));
}
const total = (spec.checks || []).length;
console.log("SUMMARY|" + pass + "|" + total);
process.exit(pass === total ? 0 : 1);
