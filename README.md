# 16-bit pipelined RISC CPU

Verilog implementation of a small 16-bit RISC processor. Byte-addressable memory, 16-bit words (little-endian), 16 registers (`r0`–`r15`).

`r0` is special: reads always return 0, and a write treats the low 8 bits as an ASCII character and prints it.

The pipeline does forwarding, a 2-bit branch predictor, and cracks `ldp`/`stp` into two memory ops. Illegal instructions assert `halt` and stop the sim.

## ISA

All instructions are 16 bits.

| encoding           | instruction  | what it does |
|--------------------|--------------|--------------|
| `0000aaaabbbbtttt` | `sub rt,ra,rb` | `regs[t] = regs[a] - regs[b]` |
| `1000iiiiiiiitttt` | `movl rt,i`    | `regs[t] = sign_extend(i)` |
| `1001iiiiiiiitttt` | `movh rt,i`    | `regs[t] = (regs[t] & 0xff) \| (i << 8)` |
| `1110aaaa0000tttt` | `jz rt,ra`     | `pc = (regs[ra] == 0) ? regs[rt] : pc + 2` |
| `1110aaaa0001tttt` | `jnz rt,ra`    | `pc = (regs[ra] != 0) ? regs[rt] : pc + 2` |
| `1110aaaa0010tttt` | `js rt,ra`     | `pc = (regs[ra] < 0) ? regs[rt] : pc + 2` |
| `1110aaaa0011tttt` | `jns rt,ra`    | `pc = (regs[ra] >= 0) ? regs[rt] : pc + 2` |
| `1111aaaa0000tttt` | `ld rt,ra`     | `regs[t] = mem[regs[a]]` |
| `1111aaaa0001tttt` | `st rt,ra`     | `mem[regs[a]] = regs[t]` |
| `1111aaaa0010tttt` | `ldp rt,ra`    | load two words: `rt` and `(rt+1)%16` |
| `1111aaaa0011tttt` | `stp rt,ra`    | store two words: `rt` and `(rt+1)%16` |

## Layout

```
cpu.v        pipeline
mem.v        memory
regs.v       register file
clock.v      sim clock
counter.v    cycle count + halt
Makefile
test/        programs (*.hex) and expected output (*.ok)
```

`mem.v` and `regs.v` have a fixed interface and timing. Don't change those.

## Run

Needs [Icarus Verilog](https://steveicarus.github.io/iverilog/).

```
make
make test
make clean
```

`make test` copies each `test/*.hex` into `mem.hex`, runs the CPU, and diffs the printed output against the matching `.ok` file.

Notes on the design (forwarding, predictor, pair ops) are in `REPORT.txt`.
