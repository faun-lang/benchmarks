# Results

2026-12-20, Intel(R) Xeon(R) Processor @ 2.30GHz, Linux 6.18.44-fc-v3140, full sizes. [README.md](README.md) says what is measured. Each figure is the median of its samples. `Times` is the time as a multiple of the fastest, `RSS` the peak memory, `Lines` the source's lines that are neither blank nor only comment, and `Gzip` the source compressed.

**Measured without waiting for a quiet machine,** so the times are rough.

## Compilers

Each language's compiler, as it names itself, and the command that builds a program, from [languages.toml](languages.toml). [METHODOLOGY.md](METHODOLOGY.md#compilers) says why each is built so.

- **C**, gcc (GCC) 16.2.0: `cc -O3 -march=x86-64-v3 -ffp-contract=off -s main.c -o '{output}' -lm`
- **C++**, g++ (GCC) 16.2.0: `c++ -std=c++23 -O3 -march=x86-64-v3 -ffp-contract=off -s main.cpp -o '{output}'`
- **Rust**, rustc 1.99.1 (58cf8f9c3 2026-10-13) (built from a source tarball): `rustc --edition=2024 -Copt-level=3 -Ctarget-cpu=x86-64-v3 -Cstrip=symbols main.rs -o '{output}'`
- **Go**, go version go1.27.4 linux/amd64: `go build '-ldflags=-s -w' -o '{output}' main.go`
- **Zig**, zig 0.17.1: `zig build-exe -O ReleaseFast -mcpu=x86_64_v3 -fstrip '-femit-bin={output}' main.zig`
- **Goose**, goose 052dc6f (runtime 7dae532b125a): `sed -E -i 's|^(let [A-Z]+ = )[0-9]+(;.*// BENCH_N)|\1{size}\2|' main.goose; goose -O2 --standalone -o goose.c main.goose; cc -O3 -march=x86-64-v3 -ffp-contract=off -s goose.c -o {output} -pthread -lm -ldl`
- **Faun**, faun 0.1.0 (3c876bf): `faun build --level=x86-64-v3 main.fn -o '{output}'`

## Across patterns

Each language's time, instructions and peak memory as a multiple of C's on each program, so C is 1.00 and less is better. A pattern's row is the geometric mean of the programs that do it, and the last row that of every program, each counted once. Only plain versions are in these tables; tuned ones are under Plain and tuned. A program a language runs at least 100 times faster than every other is left out of that language's means, and marked † in its origin's tables.

Time:

|            | C    | C++  | Rust | Go   | Zig  | Goose | Faun |
| ---------- | ---- | ---- | ---- | ---- | ---- | ----- | ---- |
| Integers   | 1.00 | 0.52 | 1.00 | 1.34 | 1.23 | 1.23  | 1.78 |
| Floats     | 1.00 | -    | 1.04 | 1.44 | 1.15 | 1.24  | 1.76 |
| Arrays     | 1.00 | 0.86 | 1.07 | 1.50 | 1.13 | 1.26  | 1.97 |
| Allocation | 1.00 | 0.99 | 1.25 | 1.33 | 1.01 | 0.53  | 1.21 |
| Strings    | 1.00 | 1.12 | 0.99 | 1.04 | 0.70 | 0.61  | 1.37 |
| Maps       | 1.00 | 1.17 | 1.12 | 1.76 | 0.72 | 0.81  | 1.35 |
| Recursion  | 1.00 | 1.07 | 1.33 | 1.33 | 1.20 | 0.54  | 1.59 |
| Dispatch   | 1.00 | 1.06 | 0.99 | 1.26 | 0.76 | 0.55  | 1.50 |
| I/O        | 1.00 | 0.93 | 0.86 | 1.09 | 0.54 | 0.63  | 1.03 |
| mean       | 1.00 | 0.99 | 1.08 | 1.38 | 0.94 | 0.83  | 1.58 |

Instructions:

|      |
| ---- |
| mean |

Memory:

|            | C    | C++  | Rust | Go   | Zig  | Goose | Faun |
| ---------- | ---- | ---- | ---- | ---- | ---- | ----- | ---- |
| Integers   | 1.00 | 0.16 | 1.00 | 1.27 | 0.69 | 0.99  | 0.36 |
| Floats     | 1.00 | -    | 1.01 | 0.97 | 0.41 | 1.02  | 0.25 |
| Arrays     | 1.00 | 0.70 | 0.87 | 1.09 | 0.52 | 1.01  | 0.93 |
| Allocation | 1.00 | 1.03 | 0.93 | 1.12 | 0.64 | 0.53  | 0.46 |
| Strings    | 1.00 | 1.66 | 1.48 | 4.05 | 0.67 | 2.78  | 3.51 |
| Maps       | 1.00 | 1.36 | 1.88 | 4.04 | 1.66 | 3.78  | 4.75 |
| Recursion  | 1.00 | 1.36 | 0.94 | 1.15 | 0.61 | 0.58  | 0.87 |
| Dispatch   | 1.00 | 1.43 | 1.10 | 1.89 | 0.81 | 1.59  | 0.84 |
| I/O        | 1.00 | 1.65 | 1.61 | 3.32 | 0.59 | 4.28  | 5.77 |
| mean       | 1.00 | 1.13 | 1.06 | 1.51 | 0.57 | 1.18  | 0.71 |

## Plain and tuned

How many times faster each tuned version runs than its language's plain one, on each program that has both, and the geometric mean.

|      | C tuned | Rust tuned |
| ---- | ------- | ---------- |
| blur | 1.00    | 1.08       |
| mean | 1.00    | 1.08       |

## Everyday programs

[Everyday programs](origins/everyday), as its README says. Measured 2026-12-20. Each language's figures as a multiple of C's on each program:

Time:

|                    | C    | C++  | Rust | Go   | Zig  | Goose | Faun |
| ------------------ | ---- | ---- | ---- | ---- | ---- | ----- | ---- |
| access-log         | 1.00 | 0.80 | 0.58 | 1.00 | 0.30 | 0.65  | 1.09 |
| binary-search-tree | 1.00 | 0.96 | 1.03 | 0.86 | 0.99 | 0.54  | 0.89 |
| edit-distance      | 1.00 | 1.02 | 2.04 | 1.38 | 0.81 | 0.61  | 1.67 |
| error-handling     | 1.00 | 0.88 | 0.72 | 1.13 | 0.35 | 0.39  | 0.83 |
| expression-problem | 1.00 | 1.02 | 0.98 | 0.85 | 0.96 | 0.27  | 0.50 |
| game-of-life       | 1.00 | 1.04 | 1.02 | 5.07 | 0.61 | 1.62  | 3.59 |
| group-by           | 1.00 | 1.45 | 1.54 | 3.41 | 0.63 | 0.75  | 1.86 |
| interpreter        | 1.00 | 1.40 | 1.22 | 0.85 | 2.58 | 0.84  | 2.70 |
| primes             | 1.00 | 0.52 | 0.92 | 0.97 | 0.91 | 0.96  | 0.80 |
| run-length         | 1.00 | 1.19 | 0.74 | 0.44 | 0.32 | 0.33  | 0.81 |
| shapes             | 1.00 | 0.64 | 0.54 | 0.82 | 0.29 | 0.33  | 0.50 |
| shortest-path      | 1.00 | 0.88 | 0.92 | 1.40 | 1.09 | 0.99  | 0.86 |
| sudoku             | 1.00 | 0.96 | 1.21 | 1.40 | 0.98 | 1.08  | 1.96 |
| support-ticket     | 1.00 | 1.25 | 1.08 | 1.13 | 0.53 | 0.45  | 0.73 |
| word-frequency     | 1.00 | 1.30 | 0.87 | 1.48 | 0.55 | 0.60  | 1.60 |
| mean               | 1.00 | 0.99 | 0.97 | 1.22 | 0.66 | 0.62  | 1.15 |

Instructions:

|                    |
| ------------------ |
| access-log         |
| binary-search-tree |
| edit-distance      |
| error-handling     |
| expression-problem |
| game-of-life       |
| group-by           |
| interpreter        |
| primes             |
| run-length         |
| shapes             |
| shortest-path      |
| sudoku             |
| support-ticket     |
| word-frequency     |
| mean               |

Memory:

|                    | C    | C++  | Rust  | Go    | Zig   | Goose | Faun   |
| ------------------ | ---- | ---- | ----- | ----- | ----- | ----- | ------ |
| access-log         | 1.00 | 1.64 | 1.02  | 2.54  | 0.36  | 84.32 | 109.15 |
| binary-search-tree | 1.00 | 1.05 | 0.99  | 0.82  | 0.95  | 0.53  | 1.30   |
| edit-distance      | 1.00 | 1.83 | 1.04  | 3.16  | 0.26  | 1.05  | 75.36  |
| error-handling     | 1.00 | 1.78 | 1.02  | 3.04  | 0.25  | 28.79 | 17.69  |
| expression-problem | 1.00 | 1.01 | 1.00  | 0.73  | 0.99  | 0.50  | 0.62   |
| game-of-life       | 1.00 | 1.83 | 1.03  | 0.93  | 0.26  | 1.03  | 0.03   |
| group-by           | 1.00 | 1.68 | 2.22  | 5.34  | 1.48  | 2.62  | 4.38   |
| interpreter        | 1.00 | 1.76 | 1.15  | 2.12  | 2.41  | 1.21  | 0.21   |
| primes             | 1.00 | 0.16 | 1.00  | 1.00  | 0.98  | 1.00  | 0.98   |
| run-length         | 1.00 | 1.83 | 1.06  | 3.18  | 0.26  | 1.05  | 109.75 |
| shapes             | 1.00 | 1.74 | 0.99  | 2.97  | 0.24  | 0.97  | 0.16   |
| shortest-path      | 1.00 | 0.17 | 0.16  | 0.35  | 0.15  | 1.00  | 0.15   |
| sudoku             | 1.00 | 1.83 | 1.04  | 1.45  | 0.26  | 1.05  | 137.46 |
| support-ticket     | 1.00 | 0.94 | 0.89  | 1.42  | 1.67  | 1.28  | 1.99   |
| word-frequency     | 1.00 | 1.32 | 11.85 | 36.52 | 11.78 | 12.13 | 11.82  |
| mean               | 1.00 | 1.13 | 1.12  | 2.02  | 0.63  | 2.02  | 3.14   |

### access-log, 3,000,000

Running, and the source:

|       | Time (s) | Times | Instr. | RSS (MB) | Lines | gz (B) |
| ----- | -------- | ----- | ------ | -------- | ----- | ------ |
| C     | 0.77     | 3.35  | -      | 3.0      | 88    | 1,152  |
| C++   | 0.62     | 2.67  | -      | 4.9      | 71    | 981    |
| Rust  | 0.44     | 1.93  | -      | 3.0      | 55    | 708    |
| Go    | 0.77     | 3.34  | -      | 7.5      | 81    | 774    |
| Zig   | 0.23     | 1.00  | -      | 1.1      | 78    | 1,132  |
| Goose | 0.50     | 2.17  | -      | 249.3    | 43    | 721    |
| Faun  | 0.84     | 3.65  | -      | 322.8    | 32    | 630    |

Compiling, and the binary:

|       | Time (ms) | CPU (ms) | Instr. | Mem. (B) | Binary (kB) |
| ----- | --------- | -------- | ------ | -------- | ----------- |
| C     | 95        | 95       | -      | -        | 15          |
| C++   | 3,946     | 3,934    | -      | -        | 158         |
| Rust  | 362       | 725      | -      | -        | 411         |
| Go    | 111       | 190      | -      | -        | 1,630       |
| Zig   | 4,581     | 4,568    | -      | -        | 281         |
| Goose | 1,001     | 999      | -      | -        | 43          |
| Faun  | 60        | 60       | -      | -        | 28          |

### binary-search-tree, 1,000,000

Running, and the source:

|       | Time (s) | Times | Instr. | RSS (MB) | Lines | gz (B) |
| ----- | -------- | ----- | ------ | -------- | ----- | ------ |
| C     | 0.71     | 1.84  | -      | 34.5     | 40    | 440    |
| C++   | 0.69     | 1.77  | -      | 36.3     | 29    | 442    |
| Rust  | 0.73     | 1.88  | -      | 34.3     | 47    | 469    |
| Go    | 0.61     | 1.57  | -      | 28.4     | 51    | 438    |
| Zig   | 0.70     | 1.81  | -      | 32.6     | 54    | 674    |
| Goose | 0.39     | 1.00  | -      | 18.4     | 43    | 491    |
| Faun  | 0.63     | 1.63  | -      | 44.8     | 22    | 392    |

Compiling, and the binary:

|       | Time (ms) | CPU (ms) | Instr. | Mem. (B) | Binary (kB) |
| ----- | --------- | -------- | ------ | -------- | ----------- |
| C     | 170       | 162      | -      | -        | 19          |
| C++   | 3,297     | 3,290    | -      | -        | 138         |
| Rust  | 204       | 204      | -      | -        | 386         |
| Go    | 102       | 165      | -      | -        | 1,606       |
| Zig   | 3,492     | 3,486    | -      | -        | 240         |
| Goose | 318       | 317      | -      | -        | 23          |
| Faun  | 36        | 36       | -      | -        | 16          |

### edit-distance, 2,000,000

Running, and the source:

|       | Time (s) | Times | Instr. | RSS (MB) | Lines | gz (B) |
| ----- | -------- | ----- | ------ | -------- | ----- | ------ |
| C     | 0.77     | 1.64  | -      | 2.4      | 30    | 421    |
| C++   | 0.79     | 1.67  | -      | 4.3      | 34    | 451    |
| Rust  | 1.58     | 3.36  | -      | 2.5      | 27    | 419    |
| Go    | 1.07     | 2.28  | -      | 7.5      | 45    | 401    |
| Zig   | 0.63     | 1.34  | -      | 0.6      | 35    | 580    |
| Goose | 0.47     | 1.00  | -      | 2.5      | 28    | 378    |
| Faun  | 1.29     | 2.74  | -      | 177.8    | 23    | 442    |

Compiling, and the binary:

|       | Time (ms) | CPU (ms) | Instr. | Mem. (B) | Binary (kB) |
| ----- | --------- | -------- | ------ | -------- | ----------- |
| C     | 79        | 79       | -      | -        | 14          |
| C++   | 3,334     | 3,318    | -      | -        | 138         |
| Rust  | 274       | 274      | -      | -        | 390         |
| Go    | 106       | 170      | -      | -        | 1,598       |
| Zig   | 3,557     | 3,564    | -      | -        | 243         |
| Goose | 303       | 301      | -      | -        | 23          |
| Faun  | 41        | 41       | -      | -        | 13          |

### error-handling, 5,000,000

Running, and the source:

|       | Time (ms) | Times | Instr. | RSS (MB) | Lines | gz (B) |
| ----- | --------- | ----- | ------ | -------- | ----- | ------ |
| C     | 472       | 2.85  | -      | 2.42     | 80    | 977    |
| C++   | 414       | 2.50  | -      | 4.30     | 72    | 919    |
| Rust  | 339       | 2.05  | -      | 2.45     | 69    | 871    |
| Go    | 531       | 3.21  | -      | 7.34     | 90    | 798    |
| Zig   | 166       | 1.00  | -      | 0.61     | 85    | 1,080  |
| Goose | 186       | 1.12  | -      | 69.58    | 69    | 886    |
| Faun  | 394       | 2.38  | -      | 42.76    | 45    | 767    |

Compiling, and the binary:

|       | Time (ms) | CPU (ms) | Instr. | Mem. (B) | Binary (kB) |
| ----- | --------- | -------- | ------ | -------- | ----------- |
| C     | 84        | 83       | -      | -        | 15          |
| C++   | 3,586     | 3,578    | -      | -        | 146         |
| Rust  | 401       | 404      | -      | -        | 390         |
| Go    | 107       | 177      | -      | -        | 1,618       |
| Zig   | 3,323     | 3,311    | -      | -        | 244         |
| Goose | 376       | 374      | -      | -        | 27          |
| Faun  | 52        | 51       | -      | -        | 20          |

### expression-problem, 22

Running, and the source:

|       | Time (s) | Times | Instr. | RSS (MB) | Lines | gz (B) |
| ----- | -------- | ----- | ------ | -------- | ----- | ------ |
| C     | 0.75     | 3.71  | -      | 282      | 77    | 840    |
| C++   | 0.77     | 3.79  | -      | 284      | 74    | 788    |
| Rust  | 0.74     | 3.64  | -      | 282      | 59    | 602    |
| Go    | 0.64     | 3.16  | -      | 206      | 66    | 594    |
| Zig   | 0.73     | 3.57  | -      | 280      | 86    | 952    |
| Goose | 0.20     | 1.00  | -      | 141      | 63    | 695    |
| Faun  | 0.37     | 1.84  | -      | 176      | 43    | 553    |

Compiling, and the binary:

|       | Time (ms) | CPU (ms) | Instr. | Mem. (B) | Binary (kB) |
| ----- | --------- | -------- | ------ | -------- | ----------- |
| C     | 246       | 244      | -      | -        | 19          |
| C++   | 3,206     | 3,199    | -      | -        | 134         |
| Rust  | 186       | 187      | -      | -        | 386         |
| Go    | 101       | 162      | -      | -        | 1,532       |
| Zig   | 3,312     | 3,309    | -      | -        | 241         |
| Goose | 379       | 378      | -      | -        | 23          |
| Faun  | 34        | 34       | -      | -        | 17          |

### game-of-life, 20,000

Running, and the source:

|       | Time (s) | Times | Instr. | RSS (kB) | Lines | gz (B) |
| ----- | -------- | ----- | ------ | -------- | ----- | ------ |
| C     | 0.52     | 1.64  | -      | 2,355    | 62    | 785    |
| C++   | 0.54     | 1.71  | -      | 4,313    | 59    | 734    |
| Rust  | 0.53     | 1.67  | -      | 2,429    | 71    | 768    |
| Go    | 2.63     | 8.31  | -      | 2,187    | 75    | 680    |
| Zig   | 0.32     | 1.00  | -      | 623      | 75    | 1,012  |
| Goose | 0.84     | 2.65  | -      | 2,425    | 56    | 681    |
| Faun  | 1.87     | 5.89  | -      | 74       | 27    | 506    |

Compiling, and the binary:

|       | Time (ms) | CPU (ms) | Instr. | Mem. (B) | Binary (kB) |
| ----- | --------- | -------- | ------ | -------- | ----------- |
| C     | 105       | 105      | -      | -        | 14          |
| C++   | 3,447     | 3,442    | -      | -        | 138         |
| Rust  | 336       | 336      | -      | -        | 394         |
| Go    | 116       | 189      | -      | -        | 1,598       |
| Zig   | 3,376     | 3,374    | -      | -        | 244         |
| Goose | 339       | 339      | -      | -        | 23          |
| Faun  | 39        | 39       | -      | -        | 14          |

### group-by, 3,000,000

Running, and the source:

|       | Time (s) | Times | Instr. | RSS (MB) | Lines | gz (B) |
| ----- | -------- | ----- | ------ | -------- | ----- | ------ |
| C     | 0.55     | 1.59  | -      | 183      | 122   | 1,527  |
| C++   | 0.80     | 2.30  | -      | 306      | 44    | 677    |
| Rust  | 0.86     | 2.46  | -      | 405      | 53    | 658    |
| Go    | 1.89     | 5.43  | -      | 975      | 67    | 750    |
| Zig   | 0.35     | 1.00  | -      | 271      | 98    | 1,322  |
| Goose | 0.41     | 1.19  | -      | 478      | 56    | 905    |
| Faun  | 1.03     | 2.95  | -      | 800      | 23    | 457    |

Compiling, and the binary:

|       | Time (ms) | CPU (ms) | Instr. | Mem. (B) | Binary (kB) |
| ----- | --------- | -------- | ------ | -------- | ----------- |
| C     | 130       | 130      | -      | -        | 15          |
| C++   | 3,924     | 3,918    | -      | -        | 163         |
| Rust  | 468       | 1,004    | -      | -        | 423         |
| Go    | 128       | 233      | -      | -        | 1,651       |
| Zig   | 4,805     | 4,794    | -      | -        | 303         |
| Goose | 1,301     | 1,296    | -      | -        | 52          |
| Faun  | 73        | 73       | -      | -        | 41          |

### interpreter, 4,000

Running, and the source:

|       | Time (s) | Times | Instr. | RSS (MB) | Lines | gz (B) |
| ----- | -------- | ----- | ------ | -------- | ----- | ------ |
| C     | 1.81     | 1.19  | -      | 2.92     | 145   | 1,534  |
| C++   | 2.53     | 1.67  | -      | 5.14     | 114   | 1,442  |
| Rust  | 2.22     | 1.46  | -      | 3.35     | 143   | 1,499  |
| Go    | 1.54     | 1.02  | -      | 6.21     | 161   | 1,297  |
| Zig   | 4.68     | 3.08  | -      | 7.05     | 144   | 1,931  |
| Goose | 1.52     | 1.00  | -      | 3.53     | 133   | 1,449  |
| Faun  | 4.89     | 3.22  | -      | 0.62     | 87    | 1,446  |

Compiling, and the binary:

|       | Time (ms) | CPU (ms) | Instr. | Mem. (B) | Binary (kB) |
| ----- | --------- | -------- | ------ | -------- | ----------- |
| C     | 128       | 127      | -      | -        | 15          |
| C++   | 3,484     | 3,481    | -      | -        | 146         |
| Rust  | 342       | 472      | -      | -        | 402         |
| Go    | 108       | 182      | -      | -        | 1,643       |
| Zig   | 3,659     | 3,666    | -      | -        | 248         |
| Goose | 456       | 455      | -      | -        | 31          |
| Faun  | 58        | 58       | -      | -        | 31          |

### primes, 100,000,000

Running, and the source:

|       | Time (s) | Times | Instr. | RSS (MB) | Lines | gz (B) |
| ----- | -------- | ----- | ------ | -------- | ----- | ------ |
| C     | 0.74     | 1.94  | -      | 102      | 23    | 340    |
| C++   | 0.38     | 1.00  | -      | 16       | 22    | 342    |
| Rust  | 0.68     | 1.79  | -      | 102      | 22    | 331    |
| Go    | 0.72     | 1.88  | -      | 103      | 37    | 334    |
| Zig   | 0.67     | 1.76  | -      | 100      | 27    | 489    |
| Goose | 0.71     | 1.85  | -      | 102      | 24    | 316    |
| Faun  | 0.59     | 1.56  | -      | 100      | 13    | 324    |

Compiling, and the binary:

|       | Time (ms) | CPU (ms) | Instr. | Mem. (B) | Binary (kB) |
| ----- | --------- | -------- | ------ | -------- | ----------- |
| C     | 99        | 96       | -      | -        | 14          |
| C++   | 3,292     | 3,288    | -      | -        | 138         |
| Rust  | 191       | 193      | -      | -        | 386         |
| Go    | 94        | 146      | -      | -        | 1,594       |
| Zig   | 3,482     | 3,485    | -      | -        | 242         |
| Goose | 323       | 320      | -      | -        | 19          |
| Faun  | 27        | 27       | -      | -        | 11          |

### run-length, 2,000,000

Running, and the source:

|       | Time (s) | Times | Instr. | RSS (MB) | Lines | gz (B) |
| ----- | -------- | ----- | ------ | -------- | ----- | ------ |
| C     | 1.61     | 3.15  | -      | 2.4      | 18    | 251    |
| C++   | 1.92     | 3.74  | -      | 4.3      | 18    | 302    |
| Rust  | 1.19     | 2.33  | -      | 2.5      | 16    | 287    |
| Go    | 0.71     | 1.38  | -      | 7.5      | 34    | 355    |
| Zig   | 0.51     | 1.00  | -      | 0.6      | 19    | 377    |
| Goose | 0.54     | 1.04  | -      | 2.5      | 23    | 263    |
| Faun  | 1.31     | 2.56  | -      | 258.9    | 12    | 252    |

Compiling, and the binary:

|       | Time (ms) | CPU (ms) | Instr. | Mem. (B) | Binary (kB) |
| ----- | --------- | -------- | ------ | -------- | ----------- |
| C     | 69        | 68       | -      | -        | 14.5        |
| C++   | 3,101     | 3,097    | -      | -        | 137.9       |
| Rust  | 243       | 244      | -      | -        | 390.1       |
| Go    | 103       | 164      | -      | -        | 1,593.5     |
| Zig   | 3,110     | 3,101    | -      | -        | 238.9       |
| Goose | 291       | 288      | -      | -        | 22.9        |
| Faun  | 32        | 32       | -      | -        | 9.2         |

### shapes, 5,000,000

Running, and the source:

|       | Time (ms) | Times | Instr. | RSS (MB) | Lines | gz (B) |
| ----- | --------- | ----- | ------ | -------- | ----- | ------ |
| C     | 594       | 3.46  | -      | 2.48     | 44    | 554    |
| C++   | 381       | 2.22  | -      | 4.32     | 59    | 763    |
| Rust  | 321       | 1.87  | -      | 2.45     | 46    | 539    |
| Go    | 486       | 2.83  | -      | 7.36     | 58    | 619    |
| Zig   | 172       | 1.00  | -      | 0.61     | 41    | 714    |
| Goose | 195       | 1.14  | -      | 2.40     | 36    | 467    |
| Faun  | 300       | 1.74  | -      | 0.39     | 26    | 468    |

Compiling, and the binary:

|       | Time (ms) | CPU (ms) | Instr. | Mem. (B) | Binary (kB) |
| ----- | --------- | -------- | ------ | -------- | ----------- |
| C     | 68        | 68       | -      | -        | 14          |
| C++   | 3,484     | 3,475    | -      | -        | 138         |
| Rust  | 258       | 261      | -      | -        | 390         |
| Go    | 110       | 184      | -      | -        | 1,614       |
| Zig   | 3,474     | 3,476    | -      | -        | 242         |
| Goose | 289       | 289      | -      | -        | 19          |
| Faun  | 41        | 41       | -      | -        | 15          |

### shortest-path, 8,000

Running, and the source:

|       | Time (s) | Times | Instr. | RSS (MB) | Lines | gz (B) |
| ----- | -------- | ----- | ------ | -------- | ----- | ------ |
| C     | 0.74     | 1.16  | -      | 418      | 39    | 563    |
| C++   | 0.65     | 1.02  | -      | 71       | 39    | 492    |
| Rust  | 0.68     | 1.07  | -      | 66       | 35    | 468    |
| Go    | 1.03     | 1.63  | -      | 147      | 40    | 428    |
| Zig   | 0.80     | 1.26  | -      | 65       | 43    | 706    |
| Goose | 0.73     | 1.16  | -      | 419      | 33    | 395    |
| Faun  | 0.63     | 1.00  | -      | 64       | 22    | 468    |

Compiling, and the binary:

|       | Time (ms) | CPU (ms) | Instr. | Mem. (B) | Binary (kB) |
| ----- | --------- | -------- | ------ | -------- | ----------- |
| C     | 76        | 76       | -      | -        | 14          |
| C++   | 3,229     | 3,227    | -      | -        | 138         |
| Rust  | 177       | 179      | -      | -        | 386         |
| Go    | 96        | 156      | -      | -        | 1,589       |
| Zig   | 3,592     | 3,591    | -      | -        | 243         |
| Goose | 275       | 275      | -      | -        | 19          |
| Faun  | 31        | 31       | -      | -        | 11          |

### sudoku, 10,000

Running, and the source:

|       | Time (s) | Times | Instr. | RSS (MB) | Lines | gz (B) |
| ----- | -------- | ----- | ------ | -------- | ----- | ------ |
| C     | 0.53     | 1.04  | -      | 2.4      | 28    | 390    |
| C++   | 0.51     | 1.00  | -      | 4.3      | 27    | 410    |
| Rust  | 0.64     | 1.25  | -      | 2.5      | 36    | 436    |
| Go    | 0.74     | 1.45  | -      | 3.4      | 48    | 436    |
| Zig   | 0.52     | 1.02  | -      | 0.6      | 38    | 532    |
| Goose | 0.57     | 1.12  | -      | 2.5      | 34    | 423    |
| Faun  | 1.04     | 2.03  | -      | 324.3    | 33    | 529    |

Compiling, and the binary:

|       | Time (ms) | CPU (ms) | Instr. | Mem. (B) | Binary (kB) |
| ----- | --------- | -------- | ------ | -------- | ----------- |
| C     | 90        | 89       | -      | -        | 14.5        |
| C++   | 3,282     | 3,280    | -      | -        | 137.9       |
| Rust  | 206       | 208      | -      | -        | 386.0       |
| Go    | 102       | 170      | -      | -        | 1,589.4     |
| Zig   | 3,267     | 3,259    | -      | -        | 239.8       |
| Goose | 303       | 303      | -      | -        | 22.9        |
| Faun  | 32        | 32       | -      | -        | 9.7         |

### support-ticket, 2,000,000

Running, and the source:

|       | Time (s) | Times | Instr. | RSS (MB) | Lines | gz (B) |
| ----- | -------- | ----- | ------ | -------- | ----- | ------ |
| C     | 0.68     | 2.22  | -      | 61       | 70    | 945    |
| C++   | 0.85     | 2.76  | -      | 57       | 47    | 692    |
| Rust  | 0.74     | 2.40  | -      | 54       | 59    | 685    |
| Go    | 0.77     | 2.50  | -      | 86       | 77    | 664    |
| Zig   | 0.36     | 1.17  | -      | 102      | 63    | 891    |
| Goose | 0.31     | 1.00  | -      | 78       | 61    | 675    |
| Faun  | 0.49     | 1.61  | -      | 121      | 34    | 677    |

Compiling, and the binary:

|       | Time (ms) | CPU (ms) | Instr. | Mem. (B) | Binary (kB) |
| ----- | --------- | -------- | ------ | -------- | ----------- |
| C     | 90        | 88       | -      | -        | 14          |
| C++   | 3,415     | 3,401    | -      | -        | 138         |
| Rust  | 307       | 453      | -      | -        | 398         |
| Go    | 112       | 179      | -      | -        | 1,610       |
| Zig   | 3,901     | 3,881    | -      | -        | 250         |
| Goose | 408       | 405      | -      | -        | 27          |
| Faun  | 62        | 62       | -      | -        | 26          |

### word-frequency, 10,000,000

Running, and the source:

|       | Time (s) | Times | Instr. | RSS (MB) | Lines | gz (B) |
| ----- | -------- | ----- | ------ | -------- | ----- | ------ |
| C     | 0.94     | 1.82  | -      | 7.8      | 70    | 844    |
| C++   | 1.22     | 2.37  | -      | 10.3     | 31    | 459    |
| Rust  | 0.82     | 1.59  | -      | 92.5     | 21    | 404    |
| Go    | 1.38     | 2.68  | -      | 285.2    | 45    | 497    |
| Zig   | 0.52     | 1.00  | -      | 92.0     | 45    | 773    |
| Goose | 0.56     | 1.09  | -      | 94.7     | 23    | 422    |
| Faun  | 1.50     | 2.91  | -      | 92.3     | 17    | 397    |

Compiling, and the binary:

|       | Time (ms) | CPU (ms) | Instr. | Mem. (B) | Binary (kB) |
| ----- | --------- | -------- | ------ | -------- | ----------- |
| C     | 96        | 96       | -      | -        | 15          |
| C++   | 3,449     | 3,445    | -      | -        | 154         |
| Rust  | 396       | 584      | -      | -        | 407         |
| Go    | 111       | 192      | -      | -        | 1,614       |
| Zig   | 4,041     | 4,031    | -      | -        | 275         |
| Goose | 927       | 925      | -      | -        | 43          |
| Faun  | 51        | 51       | -      | -        | 22          |

## Benchmarks game

[Benchmarks game](origins/benchmarks-game), as its README says. Measured 2026-12-20. Each language's figures as a multiple of C's on each program:

Time:

|                | C    | Rust | Go   | Zig  | Goose | Faun  |
| -------------- | ---- | ---- | ---- | ---- | ----- | ----- |
| binary-trees   | 1.00 | 1.26 | 1.35 | 0.92 | 0.12  | 0.00† |
| fannkuch-redux | 1.00 | 1.14 | 1.12 | 1.41 | 1.01  | 1.74  |
| fasta          | 1.00 | 0.79 | 1.06 | 0.87 | 0.93  | 1.04  |
| k-nucleotide   | 1.00 | 2.52 | 3.19 | 1.59 | 1.61  | 2.06  |
| mandelbrot     | 1.00 | 1.01 | 1.00 | 1.01 | 0.99  | 1.01  |
| n-body         | 1.00 | 0.94 | 1.25 | 0.94 | 1.01  | 1.42  |
| spectral-norm  | 1.00 | 2.00 | 3.98 | 2.01 | 1.98  | 2.23  |
| mean           | 1.00 | 1.27 | 1.59 | 1.19 | 0.86  | 1.51  |

Instructions:

|                |
| -------------- |
| binary-trees   |
| fannkuch-redux |
| fasta          |
| k-nucleotide   |
| mandelbrot     |
| n-body         |
| spectral-norm  |
| mean           |

Memory:

|                | C    | Rust | Go   | Zig  | Goose | Faun  |
| -------------- | ---- | ---- | ---- | ---- | ----- | ----- |
| binary-trees   | 1.00 | 1.00 | 1.25 | 0.48 | 0.42  | 0.00† |
| fannkuch-redux | 1.00 | 1.00 | 0.89 | 0.25 | 1.00  | 0.02  |
| fasta          | 1.00 | 1.03 | 0.86 | 0.27 | 1.08  | 19.69 |
| k-nucleotide   | 1.00 | 3.53 | 7.25 | 3.36 | 3.42  | 7.26  |
| mandelbrot     | 1.00 | 0.97 | 0.89 | 0.25 | 1.02  | 0.02  |
| n-body         | 1.00 | 1.01 | 0.89 | 0.26 | 1.01  | 0.02  |
| spectral-norm  | 1.00 | 1.01 | 1.24 | 0.25 | 1.00  | 0.14  |
| mean           | 1.00 | 1.20 | 1.31 | 0.40 | 1.07  | 0.24  |

† Left out of the language's means: at least 100 times faster than every other language on the program, so its compiler worked the program out once ahead of time, and one such program would sway a mean of many.

### binary-trees, 18

Running, and the source:

|       | Time (µs) | Times  | Instr. | RSS (kB) | Lines | gz (B) |
| ----- | --------- | ------ | ------ | -------- | ----- | ------ |
| C     | 1,372,155 | 17,099 | -      | 35,971   | 42    | 515    |
| Rust  | 1,724,583 | 21,490 | -      | 35,840   | 40    | 506    |
| Go    | 1,846,643 | 23,011 | -      | 45,109   | 37    | 403    |
| Zig   | 1,263,192 | 15,741 | -      | 17,392   | 53    | 756    |
| Goose | 162,336   | 2,023  | -      | 14,991   | 38    | 540    |
| Faun  | 80        | 1      | -      | 49       | 27    | 485    |

Compiling, and the binary:

|       | Time (ms) | CPU (ms) | Instr. | Mem. (B) | Binary (kB) |
| ----- | --------- | -------- | ------ | -------- | ----------- |
| C     | 194       | 193      | -      | -        | 19          |
| Rust  | 184       | 186      | -      | -        | 386         |
| Go    | 91        | 148      | -      | -        | 1,536       |
| Zig   | 3,439     | 3,440    | -      | -        | 243         |
| Goose | 344       | 343      | -      | -        | 27          |
| Faun  | 34        | 35       | -      | -        | 15          |

### fannkuch-redux, 11

Running, and the source:

|       | Time (s) | Times | Instr. | RSS (kB) | Lines | gz (B) |
| ----- | -------- | ----- | ------ | -------- | ----- | ------ |
| C     | 1.96     | 1.00  | -      | 2,413    | 41    | 495    |
| Rust  | 2.23     | 1.14  | -      | 2,404    | 40    | 501    |
| Go    | 2.19     | 1.12  | -      | 2,138    | 52    | 447    |
| Zig   | 2.77     | 1.41  | -      | 602      | 47    | 657    |
| Goose | 1.99     | 1.01  | -      | 2,413    | 42    | 493    |
| Faun  | 3.42     | 1.74  | -      | 53       | 35    | 609    |

Compiling, and the binary:

|       | Time (ms) | CPU (ms) | Instr. | Mem. (B) | Binary (kB) |
| ----- | --------- | -------- | ------ | -------- | ----------- |
| C     | 96        | 96       | -      | -        | 14          |
| Rust  | 235       | 233      | -      | -        | 386         |
| Go    | 117       | 190      | -      | -        | 1,536       |
| Zig   | 3,337     | 3,339    | -      | -        | 244         |
| Goose | 319       | 318      | -      | -        | 19          |
| Faun  | 39        | 39       | -      | -        | 17          |

### fasta, 2,500,000

Running, and the source:

|       | Time (s) | Times | Instr. | RSS (MB) | Lines | gz (B) |
| ----- | -------- | ----- | ------ | -------- | ----- | ------ |
| C     | 0.36     | 1.26  | -      | 2.28     | 54    | 786    |
| Rust  | 0.29     | 1.00  | -      | 2.35     | 87    | 947    |
| Go    | 0.38     | 1.33  | -      | 1.95     | 66    | 799    |
| Zig   | 0.31     | 1.10  | -      | 0.62     | 60    | 999    |
| Goose | 0.34     | 1.18  | -      | 2.47     | 50    | 846    |
| Faun  | 0.37     | 1.31  | -      | 44.92    | 41    | 910    |

Compiling, and the binary:

|       | Time (ms) | CPU (ms) | Instr. | Mem. (B) | Binary (kB) |
| ----- | --------- | -------- | ------ | -------- | ----------- |
| C     | 78        | 78       | -      | -        | 14          |
| Rust  | 239       | 239      | -      | -        | 386         |
| Go    | 99        | 161      | -      | -        | 1,348       |
| Zig   | 3,185     | 3,182    | -      | -        | 241         |
| Goose | 345       | 345      | -      | -        | 23          |
| Faun  | 56        | 56       | -      | -        | 13          |

### k-nucleotide, 2,500,000

Running, and the source:

|       | Time (s) | Times | Instr. | RSS (MB) | Lines | gz (B) |
| ----- | -------- | ----- | ------ | -------- | ----- | ------ |
| C     | 0.50     | 1.00  | -      | 32       | 96    | 1,201  |
| Rust  | 1.27     | 2.52  | -      | 111      | 59    | 802    |
| Go    | 1.60     | 3.19  | -      | 229      | 74    | 747    |
| Zig   | 0.80     | 1.59  | -      | 106      | 79    | 1,159  |
| Goose | 0.81     | 1.61  | -      | 108      | 62    | 809    |
| Faun  | 1.03     | 2.06  | -      | 229      | 61    | 866    |

Compiling, and the binary:

|       | Time (ms) | CPU (ms) | Instr. | Mem. (B) | Binary (kB) |
| ----- | --------- | -------- | ------ | -------- | ----------- |
| C     | 134       | 134      | -      | -        | 15          |
| Rust  | 441       | 718      | -      | -        | 435         |
| Go    | 113       | 197      | -      | -        | 1,557       |
| Zig   | 4,496     | 4,486    | -      | -        | 286         |
| Goose | 1,232     | 1,228    | -      | -        | 52          |
| Faun  | 98        | 97       | -      | -        | 28          |

### mandelbrot, 4,000

Running, and the source:

|       | Time (s) | Times | Instr. | RSS (kB) | Lines | gz (B) |
| ----- | -------- | ----- | ------ | -------- | ----- | ------ |
| C     | 0.84     | 1.01  | -      | 2,413    | 26    | 342    |
| Rust  | 0.85     | 1.02  | -      | 2,351    | 32    | 449    |
| Go    | 0.84     | 1.01  | -      | 2,146    | 36    | 390    |
| Zig   | 0.85     | 1.02  | -      | 602      | 38    | 545    |
| Goose | 0.83     | 1.00  | -      | 2,466    | 38    | 425    |
| Faun  | 0.85     | 1.02  | -      | 53       | 33    | 531    |

Compiling, and the binary:

|       | Time (ms) | CPU (ms) | Instr. | Mem. (B) | Binary (kB) |
| ----- | --------- | -------- | ------ | -------- | ----------- |
| C     | 84        | 84       | -      | -        | 14          |
| Rust  | 228       | 230      | -      | -        | 390         |
| Go    | 101       | 157      | -      | -        | 1,536       |
| Zig   | 3,547     | 3,543    | -      | -        | 241         |
| Goose | 312       | 311      | -      | -        | 19          |
| Faun  | 66        | 66       | -      | -        | 17          |

### n-body, 50,000,000

Running, and the source:

|       | Time (s) | Times | Instr. | RSS (kB) | Lines | gz (B) |
| ----- | -------- | ----- | ------ | -------- | ----- | ------ |
| C     | 2.01     | 1.06  | -      | 2,413    | 81    | 1,121  |
| Rust  | 1.89     | 1.00  | -      | 2,429    | 116   | 1,199  |
| Go    | 2.51     | 1.32  | -      | 2,138    | 83    | 1,111  |
| Zig   | 1.89     | 1.00  | -      | 631      | 88    | 1,272  |
| Goose | 2.03     | 1.07  | -      | 2,429    | 87    | 1,159  |
| Faun  | 2.85     | 1.51  | -      | 49       | 83    | 1,390  |

Compiling, and the binary:

|       | Time (ms) | CPU (ms) | Instr. | Mem. (B) | Binary (kB) |
| ----- | --------- | -------- | ------ | -------- | ----------- |
| C     | 119       | 118      | -      | -        | 15          |
| Rust  | 222       | 222      | -      | -        | 411         |
| Go    | 104       | 167      | -      | -        | 1,536       |
| Zig   | 3,715     | 3,712    | -      | -        | 259         |
| Goose | 774       | 771      | -      | -        | 43          |
| Faun  | 77        | 77       | -      | -        | 15          |

### spectral-norm, 5,500

Running, and the source:

|       | Time (s) | Times | Instr. | RSS (MB) | Lines | gz (B) |
| ----- | -------- | ----- | ------ | -------- | ----- | ------ |
| C     | 0.64     | 1.00  | -      | 2.54     | 38    | 387    |
| Rust  | 1.28     | 2.00  | -      | 2.56     | 33    | 422    |
| Go    | 2.54     | 3.98  | -      | 3.14     | 49    | 367    |
| Zig   | 1.28     | 2.01  | -      | 0.63     | 47    | 569    |
| Goose | 1.26     | 1.98  | -      | 2.55     | 45    | 414    |
| Faun  | 1.42     | 2.23  | -      | 0.36     | 27    | 441    |

Compiling, and the binary:

|       | Time (ms) | CPU (ms) | Instr. | Mem. (B) | Binary (kB) |
| ----- | --------- | -------- | ------ | -------- | ----------- |
| C     | 153       | 153      | -      | -        | 14          |
| Rust  | 224       | 225      | -      | -        | 411         |
| Go    | 101       | 163      | -      | -        | 1,536       |
| Zig   | 3,690     | 3,691    | -      | -        | 258         |
| Goose | 821       | 818      | -      | -        | 39          |
| Faun  | 72        | 72       | -      | -        | 16          |

## Goose bench

[Goose bench](origins/goose-bench), as its README says. Measured 2026-12-20. Each language's figures as a multiple of C's on each program:

Time:

|      | C    | Rust | Zig  | Goose | Faun |
| ---- | ---- | ---- | ---- | ----- | ---- |
| blur | 1.00 | 0.82 | 4.09 | 4.66  | 6.55 |
| mean | 1.00 | 0.82 | 4.09 | 4.66  | 6.55 |

Instructions:

|      |
| ---- |
| blur |
| mean |

Memory:

|      | C    | Rust | Zig  | Goose | Faun |
| ---- | ---- | ---- | ---- | ----- | ---- |
| blur | 1.00 | 1.00 | 0.95 | 1.00  | 0.93 |
| mean | 1.00 | 1.00 | 0.95 | 1.00  | 0.93 |

### blur, 4,096

Running, and the source:

|            | Time (s) | Times | Instr. | RSS (MB) | Lines | gz (B) |
| ---------- | -------- | ----- | ------ | -------- | ----- | ------ |
| C          | 0.31     | 1.32  | -      | 35.9     | 35    | 418    |
| Rust       | 0.26     | 1.08  | -      | 35.8     | 40    | 433    |
| Zig        | 1.28     | 5.39  | -      | 34.0     | 39    | 560    |
| Goose      | 1.45     | 6.13  | -      | 36.0     | 34    | 389    |
| Faun       | 2.04     | 8.61  | -      | 33.5     | 33    | 531    |
| C tuned    | 0.31     | 1.31  | -      | 35.9     | 36    | 467    |
| Rust tuned | 0.24     | 1.00  | -      | 35.8     | 43    | 511    |

Compiling, and the binary:

|            | Time (ms) | CPU (ms) | Instr. | Mem. (B) | Binary (kB) |
| ---------- | --------- | -------- | ------ | -------- | ----------- |
| C          | 139       | 137      | -      | -        | 14.5        |
| Rust       | 237       | 239      | -      | -        | 386.0       |
| Zig        | 3,593     | 3,591    | -      | -        | 241.7       |
| Goose      | 468       | 467      | -      | -        | 27.0        |
| Faun       | 34        | 34       | -      | -        | 9.4         |
| C tuned    | 152       | 152      | -      | -        | 14.5        |
| Rust tuned | 249       | 251      | -      | -        | 390.1       |

## Koka

[Koka](origins/koka), as its README says. Measured 2026-12-20. Each language's figures as a multiple of C's on each program:

Time:

|            | C    | Rust | Go   | Zig  | Goose | Faun |
| ---------- | ---- | ---- | ---- | ---- | ----- | ---- |
| deriv      | 1.00 | 1.54 | 3.21 | 1.22 | 0.37  | 0.86 |
| merge-sort | 1.00 | 1.45 | 0.90 | 0.74 | 0.66  | 0.39 |
| nqueens    | 1.00 | 1.41 | 1.16 | 0.80 | 0.75  | 2.10 |
| rbtree     | 1.00 | 1.00 | 1.09 | 1.00 | 1.07  | 2.35 |
| mean       | 1.00 | 1.33 | 1.38 | 0.92 | 0.67  | 1.13 |

Instructions:

|            |
| ---------- |
| deriv      |
| merge-sort |
| nqueens    |
| rbtree     |
| mean       |

Memory:

|            | C    | Rust | Go   | Zig  | Goose | Faun |
| ---------- | ---- | ---- | ---- | ---- | ----- | ---- |
| deriv      | 1.00 | 0.83 | 0.82 | 1.00 | 0.28  | 0.37 |
| merge-sort | 1.00 | 0.99 | 0.57 | 0.48 | 0.42  | 0.26 |
| nqueens    | 1.00 | 0.65 | 0.53 | 0.28 | 0.32  | 1.99 |
| rbtree     | 1.00 | 1.00 | 1.07 | 0.99 | 0.57  | 1.24 |
| mean       | 1.00 | 0.86 | 0.72 | 0.60 | 0.38  | 0.70 |

### deriv, 10

Running, and the source:

|       | Time (s) | Times | Instr. | RSS (MB) | Lines | gz (B) |
| ----- | -------- | ----- | ------ | -------- | ----- | ------ |
| C     | 1.12     | 2.67  | -      | 1,102    | 87    | 817    |
| Rust  | 1.73     | 4.11  | -      | 913      | 82    | 715    |
| Go    | 3.60     | 8.57  | -      | 908      | 107   | 694    |
| Zig   | 1.37     | 3.27  | -      | 1,101    | 89    | 982    |
| Goose | 0.42     | 1.00  | -      | 312      | 104   | 842    |
| Faun  | 0.96     | 2.28  | -      | 403      | 53    | 640    |

Compiling, and the binary:

|       | Time (ms) | CPU (ms) | Instr. | Mem. (B) | Binary (kB) |
| ----- | --------- | -------- | ------ | -------- | ----------- |
| C     | 110       | 110      | -      | -        | 14          |
| Rust  | 227       | 229      | -      | -        | 390         |
| Go    | 102       | 163      | -      | -        | 1,528       |
| Zig   | 3,674     | 3,667    | -      | -        | 244         |
| Goose | 342       | 340      | -      | -        | 19          |
| Faun  | 48        | 49       | -      | -        | 40          |

### merge-sort, 1,000,000

Running, and the source:

|       | Time (ms) | Times | Instr. | RSS (MB) | Lines | gz (B) |
| ----- | --------- | ----- | ------ | -------- | ----- | ------ |
| C     | 401       | 2.59  | -      | 34.41    | 52    | 567    |
| Rust  | 582       | 3.76  | -      | 34.13    | 60    | 626    |
| Go    | 360       | 2.32  | -      | 19.71    | 60    | 491    |
| Zig   | 296       | 1.91  | -      | 16.60    | 59    | 723    |
| Goose | 263       | 1.70  | -      | 14.40    | 51    | 619    |
| Faun  | 155       | 1.00  | -      | 8.99     | 43    | 584    |

Compiling, and the binary:

|       | Time (ms) | CPU (ms) | Instr. | Mem. (B) | Binary (kB) |
| ----- | --------- | -------- | ------ | -------- | ----------- |
| C     | 79        | 79       | -      | -        | 14          |
| Rust  | 185       | 186      | -      | -        | 386         |
| Go    | 100       | 161      | -      | -        | 1,528       |
| Zig   | 3,493     | 3,490    | -      | -        | 242         |
| Goose | 297       | 293      | -      | -        | 19          |
| Faun  | 30        | 30       | -      | -        | 13          |

### nqueens, 13

Running, and the source:

|       | Time (s) | Times | Instr. | RSS (MB) | Lines | gz (B) |
| ----- | -------- | ----- | ------ | -------- | ----- | ------ |
| C     | 0.84     | 1.32  | -      | 302      | 42    | 507    |
| Rust  | 1.19     | 1.87  | -      | 196      | 41    | 446    |
| Go    | 0.98     | 1.54  | -      | 160      | 37    | 370    |
| Zig   | 0.67     | 1.06  | -      | 84       | 41    | 583    |
| Goose | 0.64     | 1.00  | -      | 96       | 33    | 402    |
| Faun  | 1.77     | 2.78  | -      | 599      | 18    | 374    |

Compiling, and the binary:

|       | Time (ms) | CPU (ms) | Instr. | Mem. (B) | Binary (kB) |
| ----- | --------- | -------- | ------ | -------- | ----------- |
| C     | 70        | 70       | -      | -        | 14          |
| Rust  | 188       | 190      | -      | -        | 386         |
| Go    | 93        | 143      | -      | -        | 1,528       |
| Zig   | 3,526     | 3,529    | -      | -        | 241         |
| Goose | 268       | 266      | -      | -        | 19          |
| Faun  | 27        | 27       | -      | -        | 10          |

### rbtree, 4,200,000

Running, and the source:

|       | Time (s) | Times | Instr. | RSS (MB) | Lines | gz (B) |
| ----- | -------- | ----- | ------ | -------- | ----- | ------ |
| C     | 1.17     | 1.00  | -      | 137      | 63    | 631    |
| Rust  | 1.17     | 1.00  | -      | 137      | 79    | 696    |
| Go    | 1.27     | 1.09  | -      | 146      | 77    | 556    |
| Zig   | 1.18     | 1.01  | -      | 135      | 74    | 804    |
| Goose | 1.25     | 1.08  | -      | 78       | 60    | 706    |
| Faun  | 2.75     | 2.36  | -      | 170      | 42    | 680    |

Compiling, and the binary:

|       | Time (ms) | CPU (ms) | Instr. | Mem. (B) | Binary (kB) |
| ----- | --------- | -------- | ------ | -------- | ----------- |
| C     | 132       | 132      | -      | -        | 19          |
| Rust  | 189       | 192      | -      | -        | 386         |
| Go    | 102       | 165      | -      | -        | 1,528       |
| Zig   | 3,512     | 3,511    | -      | -        | 240         |
| Goose | 354       | 354      | -      | -        | 23          |
| Faun  | 36        | 36       | -      | -        | 23          |

## Are We Fast Yet

[Are We Fast Yet](origins/are-we-fast-yet), as its README says. Measured 2026-12-20. Each language's figures as a multiple of C's on each program:

Time:

|           | C    | Rust | Go   | Zig  | Goose | Faun  |
| --------- | ---- | ---- | ---- | ---- | ----- | ----- |
| deltablue | 1.00 | 0.95 | 1.45 | 1.16 | 0.77  | 1.73  |
| json      | 1.00 | 0.99 | 1.50 | 0.73 | 0.40  | 0.72  |
| richards  | 1.00 | 1.21 | 1.75 | 1.15 | 1.07  | 19.61 |
| towers    | 1.00 | 2.40 | 2.27 | 1.97 | 1.61  | 6.08  |
| mean      | 1.00 | 1.29 | 1.72 | 1.17 | 0.85  | 3.49  |

Instructions:

|           |
| --------- |
| deltablue |
| json      |
| richards  |
| towers    |
| mean      |

Memory:

|           | C    | Rust | Go   | Zig  | Goose | Faun |
| --------- | ---- | ---- | ---- | ---- | ----- | ---- |
| deltablue | 1.00 | 0.92 | 1.73 | 2.06 | 0.73  | 1.38 |
| json      | 1.00 | 1.04 | 2.98 | 0.37 | 0.95  | 0.16 |
| richards  | 1.00 | 1.00 | 0.88 | 0.25 | 1.00  | 0.05 |
| towers    | 1.00 | 1.00 | 2.93 | 0.25 | 0.99  | 0.02 |
| mean      | 1.00 | 0.99 | 1.91 | 0.47 | 0.91  | 0.13 |

### deltablue, 500,000

Running, and the source:

|       | Time (s) | Times | Instr. | RSS (MB) | Lines | gz (B) |
| ----- | -------- | ----- | ------ | -------- | ----- | ------ |
| C     | 0.81     | 1.30  | -      | 194      | 269   | 2,662  |
| Rust  | 0.77     | 1.23  | -      | 179      | 348   | 2,841  |
| Go    | 1.18     | 1.89  | -      | 337      | 301   | 2,121  |
| Zig   | 0.94     | 1.51  | -      | 401      | 275   | 2,752  |
| Goose | 0.63     | 1.00  | -      | 141      | 283   | 2,586  |
| Faun  | 1.41     | 2.25  | -      | 268      | 232   | 3,044  |

Compiling, and the binary:

|       | Time (ms) | CPU (ms) | Instr. | Mem. (B) | Binary (kB) |
| ----- | --------- | -------- | ------ | -------- | ----------- |
| C     | 201       | 200      | -      | -        | 19          |
| Rust  | 393       | 721      | -      | -        | 411         |
| Go    | 108       | 190      | -      | -        | 1,557       |
| Zig   | 4,679     | 4,679    | -      | -        | 289         |
| Goose | 1,165     | 1,163    | -      | -        | 60          |
| Faun  | 195       | 194      | -      | -        | 127         |

### json, 8,000

Running, and the source:

|       | Time (s) | Times | Instr. | RSS (MB) | Lines | gz (B) |
| ----- | -------- | ----- | ------ | -------- | ----- | ------ |
| C     | 1.15     | 2.51  | -      | 2.67     | 177   | 1,417  |
| Rust  | 1.14     | 2.49  | -      | 2.77     | 138   | 1,305  |
| Go    | 1.72     | 3.76  | -      | 7.96     | 153   | 998    |
| Zig   | 0.83     | 1.82  | -      | 0.98     | 148   | 1,582  |
| Goose | 0.46     | 1.00  | -      | 2.54     | 116   | 1,198  |
| Faun  | 0.82     | 1.80  | -      | 0.42     | 86    | 1,073  |

Compiling, and the binary:

|       | Time (ms) | CPU (ms) | Instr. | Mem. (B) | Binary (kB) |
| ----- | --------- | -------- | ------ | -------- | ----------- |
| C     | 137       | 137      | -      | -        | 15          |
| Rust  | 318       | 320      | -      | -        | 394         |
| Go    | 109       | 184      | -      | -        | 1,610       |
| Zig   | 3,753     | 3,752    | -      | -        | 250         |
| Goose | 433       | 432      | -      | -        | 31          |
| Faun  | 62        | 62       | -      | -        | 34          |

### richards, 20,000,000

Running, and the source:

|       | Time (s) | Times | Instr. | RSS (kB) | Lines | gz (B) |
| ----- | -------- | ----- | ------ | -------- | ----- | ------ |
| C     | 0.50     | 1.00  | -      | 2,413    | 144   | 1,299  |
| Rust  | 0.61     | 1.21  | -      | 2,404    | 216   | 1,564  |
| Go    | 0.88     | 1.75  | -      | 2,130    | 179   | 1,176  |
| Zig   | 0.58     | 1.15  | -      | 602      | 159   | 1,490  |
| Goose | 0.53     | 1.07  | -      | 2,408    | 147   | 1,331  |
| Faun  | 9.82     | 19.61 | -      | 131      | 102   | 1,708  |

Compiling, and the binary:

|       | Time (ms) | CPU (ms) | Instr. | Mem. (B) | Binary (kB) |
| ----- | --------- | -------- | ------ | -------- | ----------- |
| C     | 114       | 114      | -      | -        | 14          |
| Rust  | 237       | 238      | -      | -        | 386         |
| Go    | 100       | 173      | -      | -        | 1,532       |
| Zig   | 3,561     | 3,560    | -      | -        | 243         |
| Goose | 340       | 339      | -      | -        | 23          |
| Faun  | 53        | 53       | -      | -        | 33          |

### towers, 100,000

Running, and the source:

|       | Time (s) | Times | Instr. | RSS (kB) | Lines | gz (B) |
| ----- | -------- | ----- | ------ | -------- | ----- | ------ |
| C     | 1.52     | 1.00  | -      | 2,413    | 47    | 496    |
| Rust  | 3.65     | 2.40  | -      | 2,404    | 52    | 593    |
| Go    | 3.45     | 2.27  | -      | 7,057    | 51    | 449    |
| Zig   | 2.99     | 1.97  | -      | 602      | 54    | 693    |
| Goose | 2.45     | 1.61  | -      | 2,400    | 51    | 594    |
| Faun  | 9.25     | 6.08  | -      | 53       | 38    | 593    |

Compiling, and the binary:

|       | Time (ms) | CPU (ms) | Instr. | Mem. (B) | Binary (kB) |
| ----- | --------- | -------- | ------ | -------- | ----------- |
| C     | 128       | 127      | -      | -        | 14          |
| Rust  | 196       | 199      | -      | -        | 386         |
| Go    | 99        | 158      | -      | -        | 1,528       |
| Zig   | 3,673     | 3,665    | -      | -        | 242         |
| Goose | 306       | 305      | -      | -        | 19          |
| Faun  | 33        | 33       | -      | -        | 14          |

## plb2

[plb2](origins/plb2), as its README says. Measured 2026-12-20. Each language's figures as a multiple of C's on each program:

Time:

|        | C    | Rust | Go   | Zig  | Goose | Faun |
| ------ | ---- | ---- | ---- | ---- | ----- | ---- |
| matmul | 1.00 | 1.06 | 1.47 | 1.62 | 1.97  | 1.70 |
| mean   | 1.00 | 1.06 | 1.47 | 1.62 | 1.97  | 1.70 |

Instructions:

|        |
| ------ |
| matmul |
| mean   |

Memory:

|        | C    | Rust | Go   | Zig  | Goose | Faun |
| ------ | ---- | ---- | ---- | ---- | ----- | ---- |
| matmul | 1.00 | 1.00 | 1.01 | 0.97 | 1.00  | 0.67 |
| mean   | 1.00 | 1.00 | 1.01 | 0.97 | 1.00  | 0.67 |

### matmul, 1,500

Running, and the source:

|       | Time (s) | Times | Instr. | RSS (MB) | Lines | gz (B) |
| ----- | -------- | ----- | ------ | -------- | ----- | ------ |
| C     | 1.15     | 1.00  | -      | 56.3     | 27    | 362    |
| Rust  | 1.22     | 1.06  | -      | 56.2     | 31    | 331    |
| Go    | 1.70     | 1.47  | -      | 56.7     | 34    | 322    |
| Zig   | 1.87     | 1.62  | -      | 54.4     | 41    | 543    |
| Goose | 2.28     | 1.97  | -      | 56.4     | 30    | 347    |
| Faun  | 1.96     | 1.70  | -      | 37.7     | 20    | 399    |

Compiling, and the binary:

|       | Time (ms) | CPU (ms) | Instr. | Mem. (B) | Binary (kB) |
| ----- | --------- | -------- | ------ | -------- | ----------- |
| C     | 117       | 117      | -      | -        | 14          |
| Rust  | 203       | 204      | -      | -        | 406         |
| Go    | 96        | 154      | -      | -        | 1,536       |
| Zig   | 3,869     | 3,863    | -      | -        | 258         |
| Goose | 710       | 705      | -      | -        | 39          |
| Faun  | 73        | 72       | -      | -        | 19          |

## PolyBench

[PolyBench](origins/polybench), as its README says. Measured 2026-12-20. Each language's figures as a multiple of C's on each program:

Time:

|           | C    | Rust | Go   | Zig  | Goose | Faun |
| --------- | ---- | ---- | ---- | ---- | ----- | ---- |
| jacobi-2d | 1.00 | 0.99 | 1.96 | 1.37 | 1.59  | 2.89 |
| mean      | 1.00 | 0.99 | 1.96 | 1.37 | 1.59  | 2.89 |

Instructions:

|           |
| --------- |
| jacobi-2d |
| mean      |

Memory:

|           | C    | Rust | Go   | Zig  | Goose | Faun |
| --------- | ---- | ---- | ---- | ---- | ----- | ---- |
| jacobi-2d | 1.00 | 1.00 | 1.01 | 0.95 | 1.01  | 0.94 |
| mean      | 1.00 | 1.00 | 1.01 | 0.95 | 1.01  | 0.94 |

### jacobi-2d, 1,500

Running, and the source:

|       | Time (s) | Times | Instr. | RSS (MB) | Lines | gz (B) |
| ----- | -------- | ----- | ------ | -------- | ----- | ------ |
| C     | 0.28     | 1.01  | -      | 38.2     | 27    | 375    |
| Rust  | 0.27     | 1.00  | -      | 38.2     | 32    | 348    |
| Go    | 0.54     | 1.97  | -      | 38.7     | 33    | 325    |
| Zig   | 0.38     | 1.38  | -      | 36.4     | 34    | 517    |
| Goose | 0.44     | 1.60  | -      | 38.4     | 30    | 350    |
| Faun  | 0.80     | 2.91  | -      | 36.0     | 23    | 428    |

Compiling, and the binary:

|       | Time (ms) | CPU (ms) | Instr. | Mem. (B) | Binary (kB) |
| ----- | --------- | -------- | ------ | -------- | ----------- |
| C     | 119       | 117      | -      | -        | 14          |
| Rust  | 215       | 216      | -      | -        | 406         |
| Go    | 101       | 159      | -      | -        | 1,536       |
| Zig   | 3,873     | 3,872    | -      | -        | 258         |
| Goose | 665       | 660      | -      | -        | 35          |
| Faun  | 73        | 73       | -      | -        | 19          |

## hbench

[hbench](origins/hbench), as its README says. Measured 2026-12-20. Each language's figures as a multiple of C's on each program:

Time:

|           | C    | Rust | Go   | Zig  | Goose | Faun |
| --------- | ---- | ---- | ---- | ---- | ----- | ---- |
| dijkstra  | 1.00 | 1.43 | 2.16 | 1.01 | 1.16  | 1.82 |
| fft       | 1.00 | 0.87 | 1.01 | 0.84 | 1.01  | 2.62 |
| hashmap   | 1.00 | 0.84 | 1.06 | 0.86 | 0.82  | 0.92 |
| lz77      | 1.00 | 1.25 | 2.71 | 1.34 | 1.29  | 1.87 |
| quicksort | 1.00 | 0.87 | 0.89 | 0.87 | 0.95  | 1.57 |
| raytrace  | 1.00 | 0.96 | 1.18 | 0.98 | 0.93  | 2.15 |
| regex-nfa | 1.00 | 0.97 | 1.17 | 1.01 | 1.16  | 1.96 |
| sha256    | 1.00 | 0.87 | 1.27 | 0.97 | 0.97  | 2.24 |
| mean      | 1.00 | 0.99 | 1.33 | 0.97 | 1.03  | 1.82 |

Instructions:

|           |
| --------- |
| dijkstra  |
| fft       |
| hashmap   |
| lz77      |
| quicksort |
| raytrace  |
| regex-nfa |
| sha256    |
| mean      |

Memory:

|           | C    | Rust | Go   | Zig  | Goose | Faun |
| --------- | ---- | ---- | ---- | ---- | ----- | ---- |
| dijkstra  | 1.00 | 1.00 | 1.94 | 0.97 | 1.00  | 0.98 |
| fft       | 1.00 | 1.06 | 1.00 | 0.69 | 1.01  | 0.68 |
| hashmap   | 1.00 | 1.00 | 1.34 | 0.99 | 0.95  | 0.66 |
| lz77      | 1.00 | 1.00 | 2.57 | 1.00 | 1.00  | 1.00 |
| quicksort | 1.00 | 1.00 | 1.00 | 0.98 | 1.00  | 0.97 |
| raytrace  | 1.00 | 1.01 | 0.89 | 0.26 | 1.01  | 0.03 |
| regex-nfa | 1.00 | 0.99 | 3.03 | 0.25 | 1.00  | 0.02 |
| sha256    | 1.00 | 1.00 | 0.89 | 0.25 | 1.00  | 0.02 |
| mean      | 1.00 | 1.01 | 1.41 | 0.57 | 0.99  | 0.21 |

### dijkstra, 1,000,000

Running, and the source:

|       | Time (s) | Times | Instr. | RSS (MB) | Lines | gz (B) |
| ----- | -------- | ----- | ------ | -------- | ----- | ------ |
| C     | 0.49     | 1.00  | -      | 72       | 78    | 909    |
| Rust  | 0.70     | 1.43  | -      | 72       | 54    | 633    |
| Go    | 1.05     | 2.16  | -      | 140      | 69    | 719    |
| Zig   | 0.49     | 1.01  | -      | 70       | 56    | 848    |
| Goose | 0.56     | 1.16  | -      | 72       | 45    | 610    |
| Faun  | 0.88     | 1.82  | -      | 71       | 65    | 1,033  |

Compiling, and the binary:

|       | Time (ms) | CPU (ms) | Instr. | Mem. (B) | Binary (kB) |
| ----- | --------- | -------- | ------ | -------- | ----------- |
| C     | 151       | 150      | -      | -        | 14          |
| Rust  | 242       | 240      | -      | -        | 390         |
| Go    | 100       | 157      | -      | -        | 1,532       |
| Zig   | 3,610     | 3,612    | -      | -        | 243         |
| Goose | 323       | 322      | -      | -        | 19          |
| Faun  | 36        | 36       | -      | -        | 15          |

### fft, 120

Running, and the source:

|       | Time (s) | Times | Instr. | RSS (MB) | Lines | gz (B) |
| ----- | -------- | ----- | ------ | -------- | ----- | ------ |
| C     | 0.91     | 1.19  | -      | 6.64     | 53    | 655    |
| Rust  | 0.79     | 1.03  | -      | 7.04     | 88    | 783    |
| Go    | 0.92     | 1.21  | -      | 6.64     | 54    | 607    |
| Zig   | 0.77     | 1.00  | -      | 4.60     | 50    | 754    |
| Goose | 0.92     | 1.20  | -      | 6.70     | 65    | 649    |
| Faun  | 2.39     | 3.12  | -      | 4.53     | 51    | 868    |

Compiling, and the binary:

|       | Time (ms) | CPU (ms) | Instr. | Mem. (B) | Binary (kB) |
| ----- | --------- | -------- | ------ | -------- | ----------- |
| C     | 104       | 104      | -      | -        | 14          |
| Rust  | 205       | 207      | -      | -        | 427         |
| Go    | 98        | 159      | -      | -        | 1,540       |
| Zig   | 3,934     | 3,919    | -      | -        | 269         |
| Goose | 708       | 704      | -      | -        | 39          |
| Faun  | 183       | 180      | -      | -        | 42          |

### hashmap, 3,000,000

Running, and the source:

|       | Time (s) | Times | Instr. | RSS (MB) | Lines | gz (B) |
| ----- | -------- | ----- | ------ | -------- | ----- | ------ |
| C     | 0.72     | 1.21  | -      | 304      | 61    | 777    |
| Rust  | 0.61     | 1.02  | -      | 304      | 88    | 842    |
| Go    | 0.76     | 1.28  | -      | 406      | 78    | 630    |
| Zig   | 0.62     | 1.04  | -      | 303      | 77    | 1,000  |
| Goose | 0.60     | 1.00  | -      | 288      | 73    | 705    |
| Faun  | 0.67     | 1.12  | -      | 201      | 54    | 829    |

Compiling, and the binary:

|       | Time (ms) | CPU (ms) | Instr. | Mem. (B) | Binary (kB) |
| ----- | --------- | -------- | ------ | -------- | ----------- |
| C     | 101       | 99       | -      | -        | 14          |
| Rust  | 231       | 229      | -      | -        | 386         |
| Go    | 101       | 164      | -      | -        | 1,528       |
| Zig   | 3,609     | 3,594    | -      | -        | 243         |
| Goose | 367       | 366      | -      | -        | 23          |
| Faun  | 45        | 45       | -      | -        | 15          |

### lz77, 256

Running, and the source:

|       | Time (s) | Times | Instr. | RSS (MB) | Lines | gz (B) |
| ----- | -------- | ----- | ------ | -------- | ----- | ------ |
| C     | 0.51     | 1.00  | -      | 568      | 98    | 1,216  |
| Rust  | 0.64     | 1.25  | -      | 568      | 99    | 1,121  |
| Go    | 1.39     | 2.71  | -      | 1,459    | 93    | 1,013  |
| Zig   | 0.68     | 1.34  | -      | 566      | 97    | 1,421  |
| Goose | 0.66     | 1.29  | -      | 568      | 90    | 1,082  |
| Faun  | 0.95     | 1.87  | -      | 568      | 61    | 1,235  |

Compiling, and the binary:

|       | Time (ms) | CPU (ms) | Instr. | Mem. (B) | Binary (kB) |
| ----- | --------- | -------- | ------ | -------- | ----------- |
| C     | 163       | 161      | -      | -        | 19          |
| Rust  | 262       | 260      | -      | -        | 386         |
| Go    | 109       | 177      | -      | -        | 1,528       |
| Zig   | 3,606     | 3,597    | -      | -        | 243         |
| Goose | 463       | 458      | -      | -        | 31          |
| Faun  | 40        | 40       | -      | -        | 12          |

### quicksort, 10,000,000

Running, and the source:

|       | Time (s) | Times | Instr. | RSS (MB) | Lines | gz (B) |
| ----- | -------- | ----- | ------ | -------- | ----- | ------ |
| C     | 1.06     | 1.15  | -      | 82.3     | 38    | 512    |
| Rust  | 0.92     | 1.00  | -      | 82.2     | 44    | 453    |
| Go    | 0.94     | 1.02  | -      | 82.5     | 45    | 398    |
| Zig   | 0.93     | 1.00  | -      | 80.5     | 38    | 612    |
| Goose | 1.01     | 1.10  | -      | 82.4     | 33    | 405    |
| Faun  | 1.67     | 1.81  | -      | 80.0     | 29    | 573    |

Compiling, and the binary:

|       | Time (ms) | CPU (ms) | Instr. | Mem. (B) | Binary (kB) |
| ----- | --------- | -------- | ------ | -------- | ----------- |
| C     | 109       | 108      | -      | -        | 14          |
| Rust  | 250       | 250      | -      | -        | 386         |
| Go    | 121       | 196      | -      | -        | 1,528       |
| Zig   | 3,598     | 3,596    | -      | -        | 243         |
| Goose | 346       | 336      | -      | -        | 19          |
| Faun  | 34        | 33       | -      | -        | 12          |

### raytrace, 4,096

Running, and the source:

|       | Time (s) | Times | Instr. | RSS (kB) | Lines | gz (B) |
| ----- | -------- | ----- | ------ | -------- | ----- | ------ |
| C     | 1.12     | 1.07  | -      | 2,417    | 109   | 1,495  |
| Rust  | 1.07     | 1.03  | -      | 2,429    | 182   | 1,667  |
| Go    | 1.32     | 1.27  | -      | 2,159    | 123   | 1,395  |
| Zig   | 1.09     | 1.05  | -      | 627      | 135   | 1,732  |
| Goose | 1.04     | 1.00  | -      | 2,429    | 107   | 1,484  |
| Faun  | 2.41     | 2.31  | -      | 66       | 102   | 1,754  |

Compiling, and the binary:

|       | Time (ms) | CPU (ms) | Instr. | Mem. (B) | Binary (kB) |
| ----- | --------- | -------- | ------ | -------- | ----------- |
| C     | 158       | 157      | -      | -        | 19          |
| Rust  | 227       | 227      | -      | -        | 411         |
| Go    | 113       | 185      | -      | -        | 1,540       |
| Zig   | 3,681     | 3,672    | -      | -        | 260         |
| Goose | 760       | 754      | -      | -        | 43          |
| Faun  | 113       | 111      | -      | -        | 31          |

### regex-nfa, 1,000,000

Running, and the source:

|       | Time (s) | Times | Instr. | RSS (kB) | Lines | gz (B) |
| ----- | -------- | ----- | ------ | -------- | ----- | ------ |
| C     | 1.17     | 1.03  | -      | 2,421    | 79    | 1,071  |
| Rust  | 1.13     | 1.00  | -      | 2,408    | 90    | 1,074  |
| Go    | 1.36     | 1.20  | -      | 7,336    | 87    | 914    |
| Zig   | 1.17     | 1.04  | -      | 602      | 104   | 1,253  |
| Goose | 1.35     | 1.19  | -      | 2,413    | 73    | 956    |
| Faun  | 2.29     | 2.02  | -      | 45       | 63    | 1,057  |

Compiling, and the binary:

|       | Time (ms) | CPU (ms) | Instr. | Mem. (B) | Binary (kB) |
| ----- | --------- | -------- | ------ | -------- | ----------- |
| C     | 308       | 305      | -      | -        | 23          |
| Rust  | 280       | 264      | -      | -        | 386         |
| Go    | 106       | 161      | -      | -        | 1,528       |
| Zig   | 3,526     | 3,497    | -      | -        | 241         |
| Goose | 365       | 362      | -      | -        | 31          |
| Faun  | 50        | 45       | -      | -        | 12          |

### sha256, 4,000,000

Running, and the source:

|       | Time (s) | Times | Instr. | RSS (kB) | Lines | gz (B) |
| ----- | -------- | ----- | ------ | -------- | ----- | ------ |
| C     | 0.88     | 1.15  | -      | 2,413    | 76    | 1,361  |
| Rust  | 0.77     | 1.00  | -      | 2,404    | 83    | 1,380  |
| Go    | 1.12     | 1.46  | -      | 2,138    | 75    | 1,252  |
| Zig   | 0.86     | 1.12  | -      | 598      | 68    | 1,471  |
| Goose | 0.85     | 1.11  | -      | 2,408    | 73    | 1,358  |
| Faun  | 1.97     | 2.57  | -      | 49       | 58    | 1,425  |

Compiling, and the binary:

|       | Time (ms) | CPU (ms) | Instr. | Mem. (B) | Binary (kB) |
| ----- | --------- | -------- | ------ | -------- | ----------- |
| C     | 94        | 93       | -      | -        | 14          |
| Rust  | 236       | 236      | -      | -        | 386         |
| Go    | 110       | 166      | -      | -        | 1,536       |
| Zig   | 3,555     | 3,553    | -      | -        | 240         |
| Goose | 345       | 345      | -      | -        | 23          |
| Faun  | 40        | 40       | -      | -        | 13          |
