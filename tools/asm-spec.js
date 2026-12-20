// GPU QUEST GENERATED TOOL — 汇编关卡判据
'use strict';
const memAt = (addr) => (c) => c.mem[addr];
const memSlice = (from, len) => (c) => Array.from(c.mem.slice(from, from + len));
module.exports = {
  "A01": {
    tpb: 4,
    data: [238,238,238,238,238,238,238,238,238,238,238,238,238,238,238,238,238,238,238,238,238,238,238,238,238,238,238,238,238,238,238,238],
    checks: [
      { name: "mem[16]=0", want: 0, get: memAt(16) },
      { name: "mem[17]=1", want: 1, get: memAt(17) },
      { name: "mem[18]=2", want: 2, get: memAt(18) },
      { name: "mem[19]=3", want: 3, get: memAt(19) },
      { name: "mem[20] 未被写（哨兵）", want: 238, get: memAt(20) },
      { name: "mem[15] 未被写（哨兵）", want: 238, get: memAt(15) },
      { name: "四个线程都执行过", want: 4, get: (c) => c.threads.filter((t) => t.steps > 0).length },
    ]
  },
  "A02": {
    tpb: 4,
    data: [0,1,2,3,4,5,6,7,1,2,3,4,5,6,7,8],
    checks: [
      { name: "C[0]=1", want: 1, get: memAt(16) },
      { name: "C[1]=3", want: 3, get: memAt(17) },
      { name: "C[2]=5", want: 5, get: memAt(18) },
      { name: "C[3]=7", want: 7, get: memAt(19) },
      { name: "C[4]=9", want: 9, get: memAt(20) },
      { name: "C[5]=11", want: 11, get: memAt(21) },
      { name: "C[6]=13", want: 13, get: memAt(22) },
      { name: "C[7]=15", want: 15, get: memAt(23) },
      { name: "A 未被破坏", want: [0,1,2,3,4,5,6,7], get: memSlice(0, 8) },
      { name: "B 未被破坏", want: [1,2,3,4,5,6,7,8], get: memSlice(8, 8) },
      { name: "八个线程都执行过", want: 8, get: (c) => c.threads.filter((t) => t.steps > 0).length },
    ]
  },
  "A03": {
    tpb: 4,
    data: [1,2,3,4,5,6,7,8],
    checks: [
      { name: "C[0]=70", want: 70, get: memAt(16) },
      { name: "C[1]=70", want: 70, get: memAt(17) },
      { name: "C[2]=70", want: 70, get: memAt(18) },
      { name: "C[3]=70", want: 70, get: memAt(19) },
      { name: "A 未被破坏", want: [1,2,3,4], get: memSlice(0, 4) },
      { name: "B 未被破坏", want: [5,6,7,8], get: memSlice(4, 4) },
      { name: "确实循环了（步数 > 20）", want: true, get: (c) => c.threads[0].steps > 20 },
      { name: "四个线程结果一致", want: true, get: (c) => c.mem[16] === c.mem[17] && c.mem[17] === c.mem[18] && c.mem[18] === c.mem[19] },
    ]
  },
  "A04": {
    tpb: 4,
    data: [1,2,3,4,1,2,3,4],
    checks: [
      { name: "C[0,0]=7", want: 7, get: memAt(8) },
      { name: "C[0,1]=10", want: 10, get: memAt(9) },
      { name: "C[1,0]=15", want: 15, get: memAt(10) },
      { name: "C[1,1]=22", want: 22, get: memAt(11) },
      { name: "A 未被破坏", want: [1,2,3,4], get: memSlice(0, 4) },
      { name: "B 未被破坏", want: [1,2,3,4], get: memSlice(4, 4) },
      { name: "四个线程都跑完", want: 4, get: (c) => c.threads.filter((t) => t.steps > 0).length },
    ]
  },
};
