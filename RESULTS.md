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
- **Faun**, faun 0.1.0 (2076336): `faun build --level=x86-64-v3 main.fn -o '{output}'`

## Across patterns

Each language's time, instructions and peak memory as a multiple of C's on each program, so C is 1.00 and less is better. A pattern's row is the geometric mean of the programs that do it, and the last row that of every program, each counted once. A program a language runs at least 100 times faster than every other is left out of that language's means, and marked † in its origin's tables.

Time:

|            | C    | C++  | Rust | Go   | Zig  | Goose | Faun |
| ---------- | ---- | ---- | ---- | ---- | ---- | ----- | ---- |
| Integers   | 1.00 | 0.52 | 0.91 | 1.47 | 1.09 | 1.03  | 2.33 |
| Floats     | 1.00 | 0.51 | 1.09 | 1.40 | 1.03 | 0.96  | 2.09 |
| Arrays     | 1.00 | 0.86 | 1.03 | 1.53 | 1.15 | 1.06  | 2.37 |
| Allocation | 1.00 | 0.99 | 1.29 | 1.36 | 1.13 | 0.64  | 1.72 |
| Strings    | 1.00 | 0.98 | 0.96 | 1.02 | 0.74 | 0.70  | 1.96 |
| Maps       | 1.00 | 1.17 | 1.21 | 1.91 | 0.94 | 0.83  | 1.58 |
| Recursion  | 1.00 | 1.07 | 1.29 | 1.26 | 1.22 | 0.57  | 1.86 |
| Dispatch   | 1.00 | 1.06 | 1.01 | 1.29 | 0.79 | 0.58  | 1.64 |
| I/O        | 1.00 | 0.84 | 0.82 | 1.07 | 0.52 | 0.63  | 1.21 |
| mean       | 1.00 | 0.95 | 1.07 | 1.42 | 0.99 | 0.85  | 1.93 |

Instructions:

|      |
| ---- |
| mean |

Memory:

|            | C    | C++  | Rust | Go   | Zig  | Goose | Faun |
| ---------- | ---- | ---- | ---- | ---- | ---- | ----- | ---- |
| Integers   | 1.00 | 0.16 | 0.95 | 1.21 | 0.64 | 0.96  | 0.48 |
| Floats     | 1.00 | 1.03 | 1.00 | 1.13 | 0.61 | 1.03  | 0.57 |
| Arrays     | 1.00 | 0.70 | 0.93 | 1.20 | 0.67 | 0.99  | 0.85 |
| Allocation | 1.00 | 1.03 | 0.96 | 1.26 | 0.85 | 0.59  | 0.70 |
| Strings    | 1.00 | 1.54 | 1.31 | 2.73 | 0.75 | 1.95  | 2.72 |
| Maps       | 1.00 | 1.36 | 1.53 | 2.86 | 1.33 | 2.34  | 2.95 |
| Recursion  | 1.00 | 1.36 | 0.98 | 1.38 | 0.67 | 0.66  | 0.73 |
| Dispatch   | 1.00 | 1.43 | 1.11 | 1.75 | 0.84 | 1.33  | 0.91 |
| I/O        | 1.00 | 1.53 | 1.53 | 3.21 | 0.63 | 4.13  | 6.14 |
| mean       | 1.00 | 1.12 | 1.03 | 1.42 | 0.65 | 1.08  | 0.79 |

## Everyday programs

[Everyday programs](origins/everyday), as its README says. Measured 2026-12-20 with faun 0.1.0 (3c876bf). Each language's figures as a multiple of C's on each program:

Time:

|                    | C    | C++  | Rust | Go   | Zig  | Goose | Faun |
| ------------------ | ---- | ---- | ---- | ---- | ---- | ----- | ---- |
| access-log         | 1.00 | 0.80 | 0.58 | 1.00 | 0.30 | 0.65  | 1.09 |
| binary-search-tree | 1.00 | 0.96 | 1.03 | 0.86 | 0.99 | 0.54  | 0.89 |
| csv-stats          | 1.00 | 0.51 | 0.57 | 0.95 | 0.39 | 0.62  | 3.51 |
| edit-distance      | 1.00 | 1.02 | 2.04 | 1.38 | 0.81 | 0.61  | 1.67 |
| error-handling     | 1.00 | 0.88 | 0.72 | 1.13 | 0.35 | 0.39  | 1.01 |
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
| mean               | 1.00 | 0.95 | 0.94 | 1.20 | 0.64 | 0.62  | 1.24 |

Instructions:

|                    |
| ------------------ |
| access-log         |
| binary-search-tree |
| csv-stats          |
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
| csv-stats          | 1.00 | 1.03 | 1.00  | 2.45  | 0.98  | 3.07  | 10.16  |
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
| mean               | 1.00 | 1.12 | 1.11  | 2.05  | 0.65  | 2.07  | 3.38   |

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

### csv-stats, 2,000,000

Running, and the source:

|       | Time (s) | Times | Instr. | RSS (MB) | Lines | gz (B) |
| ----- | -------- | ----- | ------ | -------- | ----- | ------ |
| C     | 0.59     | 2.58  | -      | 66       | 52    | 654    |
| C++   | 0.30     | 1.32  | -      | 68       | 32    | 519    |
| Rust  | 0.33     | 1.47  | -      | 66       | 26    | 433    |
| Go    | 0.56     | 2.45  | -      | 161      | 48    | 464    |
| Zig   | 0.23     | 1.00  | -      | 64       | 43    | 722    |
| Goose | 0.36     | 1.59  | -      | 202      | 42    | 521    |
| Faun  | 2.06     | 9.05  | -      | 668      | 22    | 460    |

Compiling, and the binary:

|       | Time (ms) | CPU (ms) | Instr. | Mem. (B) | Binary (kB) |
| ----- | --------- | -------- | ------ | -------- | ----------- |
| C     | 105       | 104      | -      | -        | 15          |
| C++   | 3,974     | 3,967    | -      | -        | 138         |
| Rust  | 338       | 339      | -      | -        | 431         |
| Go    | 137       | 215      | -      | -        | 1,622       |
| Zig   | 5,232     | 5,214    | -      | -        | 292         |
| Goose | 1,736     | 1,720    | -      | -        | 68          |
| Faun  | 180       | 171      | -      | -        | 54          |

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
| Faun  | 475       | 2.87  | -      | 42.76    | 45    | 770    |

Compiling, and the binary:

|       | Time (ms) | CPU (ms) | Instr. | Mem. (B) | Binary (kB) |
| ----- | --------- | -------- | ------ | -------- | ----------- |
| C     | 84        | 83       | -      | -        | 15          |
| C++   | 3,586     | 3,578    | -      | -        | 146         |
| Rust  | 401       | 404      | -      | -        | 390         |
| Go    | 107       | 177      | -      | -        | 1,618       |
| Zig   | 3,323     | 3,311    | -      | -        | 244         |
| Goose | 376       | 374      | -      | -        | 27          |
| Faun  | 65        | 65       | -      | -        | 20          |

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

[Benchmarks game](origins/benchmarks-game), as its README says. Measured 2026-12-20 with faun 0.1.0 (3c876bf). Each language's figures as a multiple of C's on each program:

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

[Goose bench](origins/goose-bench), as its README says. Measured 2026-12-20 with faun 0.1.0 (11efeaf). Each language's figures as a multiple of C's on each program:

Time:

|           | C    | Rust | Go    | Zig  | Goose | Faun  |
| --------- | ---- | ---- | ----- | ---- | ----- | ----- |
| blur      | 1.00 | 0.82 | 14.11 | 4.09 | 4.66  | 14.62 |
| graph     | 1.00 | 1.39 | 1.32  | 1.25 | 2.83  | 1.59  |
| particles | 1.00 | 1.44 | 1.62  | 1.41 | 0.94  | 0.54  |
| records   | 1.00 | 1.26 | 1.51  | 1.12 | 0.86  | 2.83  |
| respond   | 1.00 | 0.97 | 0.92  | 0.73 | 0.42  | 1.49  |
| scene     | 1.00 | 1.48 | 0.63  | 0.79 | 0.50  | 2.04  |
| mean      | 1.00 | 1.20 | 1.73  | 1.29 | 1.15  | 2.18  |

Instructions:

|           |
| --------- |
| blur      |
| graph     |
| particles |
| records   |
| respond   |
| scene     |
| mean      |

Memory:

|           | C    | Rust | Go   | Zig  | Goose | Faun |
| --------- | ---- | ---- | ---- | ---- | ----- | ---- |
| blur      | 1.00 | 1.00 | 1.01 | 0.95 | 1.00  | 0.93 |
| graph     | 1.00 | 1.04 | 1.04 | 2.75 | 0.75  | 1.68 |
| particles | 1.00 | 1.00 | 1.01 | 0.94 | 1.00  | 0.91 |
| records   | 1.00 | 1.25 | 0.97 | 1.09 | 0.32  | 1.78 |
| respond   | 1.00 | 0.98 | 3.16 | 0.26 | 0.99  | 0.05 |
| scene     | 1.00 | 0.89 | 0.86 | 1.04 | 0.63  | 2.23 |
| mean      | 1.00 | 1.02 | 1.19 | 0.94 | 0.73  | 0.80 |

### blur, 4,096

Running, and the source:

|       | Time (s) | Times | Instr. | RSS (MB) | Lines | gz (B) |
| ----- | -------- | ----- | ------ | -------- | ----- | ------ |
| C     | 0.31     | 1.22  | -      | 35.9     | 35    | 418    |
| Rust  | 0.26     | 1.00  | -      | 35.8     | 40    | 433    |
| Go    | 4.40     | 17.23 | -      | 36.2     | 41    | 371    |
| Zig   | 1.28     | 5.00  | -      | 34.0     | 39    | 560    |
| Goose | 1.45     | 5.69  | -      | 36.0     | 34    | 389    |
| Faun  | 4.56     | 17.85 | -      | 33.5     | 33    | 531    |

Compiling, and the binary:

|       | Time (ms) | CPU (ms) | Instr. | Mem. (B) | Binary (kB) |
| ----- | --------- | -------- | ------ | -------- | ----------- |
| C     | 139       | 137      | -      | -        | 14.5        |
| Rust  | 237       | 239      | -      | -        | 386.0       |
| Go    | 117       | 160      | -      | -        | 1,528.0     |
| Zig   | 3,593     | 3,591    | -      | -        | 241.7       |
| Goose | 468       | 467      | -      | -        | 27.0        |
| Faun  | 35        | 35       | -      | -        | 9.3         |

### graph, 1,000,000

Running, and the source:

|       | Time (s) | Times | Instr. | RSS (MB) | Lines | gz (B) |
| ----- | -------- | ----- | ------ | -------- | ----- | ------ |
| C     | 0.81     | 1.00  | -      | 105      | 59    | 759    |
| Rust  | 1.13     | 1.39  | -      | 109      | 45    | 596    |
| Go    | 1.07     | 1.32  | -      | 109      | 49    | 491    |
| Zig   | 1.01     | 1.25  | -      | 288      | 57    | 750    |
| Goose | 2.29     | 2.83  | -      | 78       | 58    | 627    |
| Faun  | 1.29     | 1.59  | -      | 176      | 41    | 785    |

Compiling, and the binary:

|       | Time (ms) | CPU (ms) | Instr. | Mem. (B) | Binary (kB) |
| ----- | --------- | -------- | ------ | -------- | ----------- |
| C     | 92        | 92       | -      | -        | 14          |
| Rust  | 271       | 261      | -      | -        | 386         |
| Go    | 121       | 156      | -      | -        | 1,528       |
| Zig   | 4,904     | 4,893    | -      | -        | 243         |
| Goose | 355       | 348      | -      | -        | 19          |
| Faun  | 45        | 44       | -      | -        | 17          |

### particles, 500,000

Running, and the source:

|       | Time (s) | Times | Instr. | RSS (MB) | Lines | gz (B) |
| ----- | -------- | ----- | ------ | -------- | ----- | ------ |
| C     | 0.78     | 1.85  | -      | 26.2     | 49    | 601    |
| Rust  | 1.13     | 2.66  | -      | 26.1     | 60    | 621    |
| Go    | 1.27     | 2.99  | -      | 26.5     | 51    | 505    |
| Zig   | 1.11     | 2.61  | -      | 24.5     | 71    | 800    |
| Goose | 0.74     | 1.74  | -      | 26.3     | 46    | 554    |
| Faun  | 0.43     | 1.00  | -      | 23.9     | 41    | 682    |

Compiling, and the binary:

|       | Time (ms) | CPU (ms) | Instr. | Mem. (B) | Binary (kB) |
| ----- | --------- | -------- | ------ | -------- | ----------- |
| C     | 117       | 117      | -      | -        | 14          |
| Rust  | 242       | 243      | -      | -        | 386         |
| Go    | 130       | 205      | -      | -        | 1,528       |
| Zig   | 4,422     | 4,406    | -      | -        | 242         |
| Goose | 382       | 377      | -      | -        | 19          |
| Faun  | 75        | 71       | -      | -        | 16          |

### records, 8,000,000

Running, and the source:

|       | Time (s) | Times | Instr. | RSS (MB) | Lines | gz (B) |
| ----- | -------- | ----- | ------ | -------- | ----- | ------ |
| C     | 0.82     | 1.16  | -      | 258      | 76    | 792    |
| Rust  | 1.04     | 1.47  | -      | 322      | 65    | 743    |
| Go    | 1.24     | 1.76  | -      | 249      | 78    | 672    |
| Zig   | 0.92     | 1.31  | -      | 282      | 67    | 938    |
| Goose | 0.71     | 1.00  | -      | 82       | 59    | 684    |
| Faun  | 2.33     | 3.30  | -      | 459      | 68    | 813    |

Compiling, and the binary:

|       | Time (ms) | CPU (ms) | Instr. | Mem. (B) | Binary (kB) |
| ----- | --------- | -------- | ------ | -------- | ----------- |
| C     | 149       | 147      | -      | -        | 14          |
| Rust  | 365       | 367      | -      | -        | 386         |
| Go    | 139       | 212      | -      | -        | 1,532       |
| Zig   | 3,867     | 3,854    | -      | -        | 241         |
| Goose | 396       | 379      | -      | -        | 19          |
| Faun  | 64        | 64       | -      | -        | 17          |

### respond, 1,000,000

Running, and the source:

|       | Time (s) | Times | Instr. | RSS (kB) | Lines | gz (B) |
| ----- | -------- | ----- | ------ | -------- | ----- | ------ |
| C     | 1.09     | 2.36  | -      | 2,355    | 110   | 1,295  |
| Rust  | 1.06     | 2.29  | -      | 2,302    | 98    | 1,081  |
| Go    | 1.00     | 2.17  | -      | 7,438    | 96    | 952    |
| Zig   | 0.80     | 1.73  | -      | 606      | 91    | 1,295  |
| Goose | 0.46     | 1.00  | -      | 2,327    | 77    | 980    |
| Faun  | 1.62     | 3.51  | -      | 111      | 67    | 1,123  |

Compiling, and the binary:

|       | Time (ms) | CPU (ms) | Instr. | Mem. (B) | Binary (kB) |
| ----- | --------- | -------- | ------ | -------- | ----------- |
| C     | 292       | 252      | -      | -        | 23          |
| Rust  | 393       | 378      | -      | -        | 390         |
| Go    | 233       | 195      | -      | -        | 1,532       |
| Zig   | 5,472     | 5,425    | -      | -        | 249         |
| Goose | 592       | 491      | -      | -        | 23          |
| Faun  | 75        | 46       | -      | -        | 16          |

### scene, 14

Running, and the source:

|       | Time (s) | Times | Instr. | RSS (MB) | Lines | gz (B) |
| ----- | -------- | ----- | ------ | -------- | ----- | ------ |
| C     | 1.16     | 2.00  | -      | 94       | 76    | 948    |
| Rust  | 1.72     | 2.96  | -      | 84       | 99    | 1,007  |
| Go    | 0.73     | 1.26  | -      | 81       | 75    | 776    |
| Zig   | 0.91     | 1.57  | -      | 98       | 91    | 1,175  |
| Goose | 0.58     | 1.00  | -      | 60       | 66    | 911    |
| Faun  | 2.36     | 4.08  | -      | 210      | 75    | 1,123  |

Compiling, and the binary:

|       | Time (ms) | CPU (ms) | Instr. | Mem. (B) | Binary (kB) |
| ----- | --------- | -------- | ------ | -------- | ----------- |
| C     | 264       | 226      | -      | -        | 19          |
| Rust  | 436       | 280      | -      | -        | 386         |
| Go    | 225       | 197      | -      | -        | 1,528       |
| Zig   | 4,453     | 4,380    | -      | -        | 241         |
| Goose | 569       | 513      | -      | -        | 23          |
| Faun  | 142       | 102      | -      | -        | 22          |

## Koka

[Koka](origins/koka), as its README says. Measured 2026-12-20 with faun 0.1.0 (3c876bf). Each language's figures as a multiple of C's on each program:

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

[Are We Fast Yet](origins/are-we-fast-yet), as its README says. Measured 2026-12-20 with faun 0.1.0 (11efeaf), faun 0.1.0 (3c876bf). Each language's figures as a multiple of C's on each program:

Time:

|           | C    | Rust | Go   | Zig  | Goose | Faun  |
| --------- | ---- | ---- | ---- | ---- | ----- | ----- |
| cd        | 1.00 | 1.20 | 1.77 | 1.06 | 0.44  | 2.13  |
| deltablue | 1.00 | 0.95 | 1.45 | 1.16 | 0.77  | 1.73  |
| havlak    | 1.00 | 1.13 | 1.41 | 2.70 | 0.41  | 4.49  |
| richards  | 1.00 | 1.21 | 1.75 | 1.15 | 1.07  | 19.61 |
| towers    | 1.00 | 2.40 | 2.27 | 1.97 | 1.61  | 6.08  |
| mean      | 1.00 | 1.30 | 1.71 | 1.49 | 0.75  | 4.56  |

Instructions:

|           |
| --------- |
| cd        |
| deltablue |
| havlak    |
| richards  |
| towers    |
| mean      |

Memory:

|           | C    | Rust | Go   | Zig  | Goose | Faun |
| --------- | ---- | ---- | ---- | ---- | ----- | ---- |
| cd        | 1.00 | 1.02 | 1.78 | 1.57 | 0.59  | 1.38 |
| deltablue | 1.00 | 0.92 | 1.73 | 2.06 | 0.73  | 1.38 |
| havlak    | 1.00 | 1.34 | 4.49 | 2.27 | 1.17  | 1.38 |
| richards  | 1.00 | 1.00 | 0.88 | 0.25 | 1.00  | 0.05 |
| towers    | 1.00 | 1.00 | 2.93 | 0.25 | 0.99  | 0.02 |
| mean      | 1.00 | 1.05 | 2.05 | 0.86 | 0.87  | 0.32 |

### cd, 30,000

Running, and the source:

|       | Time (s) | Times | Instr. | RSS (MB) | Lines | gz (B) |
| ----- | -------- | ----- | ------ | -------- | ----- | ------ |
| C     | 1.10     | 2.27  | -      | 18.5     | 156   | 1,962  |
| Rust  | 1.32     | 2.72  | -      | 18.9     | 152   | 1,567  |
| Go    | 1.94     | 4.01  | -      | 32.9     | 118   | 1,333  |
| Zig   | 1.16     | 2.40  | -      | 29.0     | 137   | 1,797  |
| Goose | 0.48     | 1.00  | -      | 11.0     | 116   | 1,504  |
| Faun  | 2.34     | 4.84  | -      | 25.4     | 108   | 1,732  |

Compiling, and the binary:

|       | Time (ms) | CPU (ms) | Instr. | Mem. (B) | Binary (kB) |
| ----- | --------- | -------- | ------ | -------- | ----------- |
| C     | 175       | 172      | -      | -        | 19          |
| Rust  | 346       | 508      | -      | -        | 398         |
| Go    | 105       | 164      | -      | -        | 1,532       |
| Zig   | 3,608     | 3,596    | -      | -        | 247         |
| Goose | 445       | 443      | -      | -        | 23          |
| Faun  | 167       | 166      | -      | -        | 43          |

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

### havlak, 1,000

Running, and the source:

|       | Time (s) | Times | Instr. | RSS (MB) | Lines | gz (B) |
| ----- | -------- | ----- | ------ | -------- | ----- | ------ |
| C     | 0.62     | 2.42  | -      | 4.39     | 165   | 1,642  |
| Rust  | 0.70     | 2.74  | -      | 5.86     | 165   | 1,472  |
| Go    | 0.87     | 3.42  | -      | 19.68    | 149   | 1,297  |
| Zig   | 1.67     | 6.54  | -      | 9.94     | 182   | 1,957  |
| Goose | 0.26     | 1.00  | -      | 5.15     | 171   | 1,694  |
| Faun  | 2.77     | 10.87 | -      | 6.05     | 98    | 1,900  |

Compiling, and the binary:

|       | Time (ms) | CPU (ms) | Instr. | Mem. (B) | Binary (kB) |
| ----- | --------- | -------- | ------ | -------- | ----------- |
| C     | 335       | 333      | -      | -        | 23          |
| Rust  | 354       | 355      | -      | -        | 394         |
| Go    | 115       | 188      | -      | -        | 1,532       |
| Zig   | 3,758     | 3,692    | -      | -        | 251         |
| Goose | 562       | 558      | -      | -        | 35          |
| Faun  | 69        | 69       | -      | -        | 32          |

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

[plb2](origins/plb2), as its README says. Measured 2026-12-20 with faun 0.1.0 (11efeaf), faun 0.1.0 (3c876bf). Each language's figures as a multiple of C's on each program:

Time:

|        | C    | Rust | Go   | Zig  | Goose | Faun |
| ------ | ---- | ---- | ---- | ---- | ----- | ---- |
| bedcov | 1.00 | 0.95 | 1.01 | 1.02 | 1.00  | 1.48 |
| matmul | 1.00 | 1.06 | 1.47 | 1.62 | 1.97  | 1.70 |
| mean   | 1.00 | 1.01 | 1.22 | 1.29 | 1.41  | 1.59 |

Instructions:

|        |
| ------ |
| bedcov |
| matmul |
| mean   |

Memory:

|        | C    | Rust | Go   | Zig  | Goose | Faun |
| ------ | ---- | ---- | ---- | ---- | ----- | ---- |
| bedcov | 1.00 | 0.68 | 0.69 | 0.66 | 0.68  | 0.58 |
| matmul | 1.00 | 1.00 | 1.01 | 0.97 | 1.00  | 0.67 |
| mean   | 1.00 | 0.82 | 0.83 | 0.80 | 0.83  | 0.63 |

### bedcov, 1,000,000

Running, and the source:

|       | Time (s) | Times | Instr. | RSS (MB) | Lines | gz (B) |
| ----- | -------- | ----- | ------ | -------- | ----- | ------ |
| C     | 1.01     | 1.05  | -      | 73.9     | 107   | 1,291  |
| Rust  | 0.96     | 1.00  | -      | 50.2     | 108   | 1,151  |
| Go    | 1.02     | 1.06  | -      | 50.8     | 105   | 1,001  |
| Zig   | 1.03     | 1.07  | -      | 48.5     | 109   | 1,383  |
| Goose | 1.01     | 1.05  | -      | 50.4     | 94    | 1,007  |
| Faun  | 1.50     | 1.56  | -      | 43.2     | 82    | 1,273  |

Compiling, and the binary:

|       | Time (ms) | CPU (ms) | Instr. | Mem. (B) | Binary (kB) |
| ----- | --------- | -------- | ------ | -------- | ----------- |
| C     | 148       | 147      | -      | -        | 14          |
| Rust  | 379       | 381      | -      | -        | 390         |
| Go    | 113       | 187      | -      | -        | 1,540       |
| Zig   | 4,310     | 4,293    | -      | -        | 268         |
| Goose | 651       | 643      | -      | -        | 35          |
| Faun  | 58        | 56       | -      | -        | 19          |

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

[PolyBench](origins/polybench), as its README says. Measured 2026-12-20 with faun 0.1.0 (3c876bf). Each language's figures as a multiple of C's on each program:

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

[hbench](origins/hbench), as its README says. Measured 2026-12-20 with faun 0.1.0 (11efeaf), faun 0.1.0 (3c876bf). Each language's figures as a multiple of C's on each program:

Time:

|           | C    | Rust | Go   | Zig  | Goose | Faun |
| --------- | ---- | ---- | ---- | ---- | ----- | ---- |
| blake3    | 1.00 | 0.94 | 2.92 | 0.96 | 1.48  | 3.60 |
| dijkstra  | 1.00 | 1.43 | 2.16 | 1.01 | 1.16  | 1.82 |
| fft       | 1.00 | 0.87 | 1.01 | 0.84 | 1.01  | 2.62 |
| hashmap   | 1.00 | 0.84 | 1.06 | 0.86 | 0.82  | 0.92 |
| lz77      | 1.00 | 1.25 | 2.71 | 1.34 | 1.29  | 1.87 |
| quicksort | 1.00 | 0.87 | 0.89 | 0.87 | 0.95  | 1.57 |
| raytrace  | 1.00 | 0.96 | 1.18 | 0.98 | 0.93  | 2.15 |
| regex-nfa | 1.00 | 0.97 | 1.17 | 1.01 | 1.16  | 1.96 |
| sha256    | 1.00 | 0.87 | 1.27 | 0.97 | 0.97  | 2.24 |
| mean      | 1.00 | 0.98 | 1.45 | 0.97 | 1.07  | 1.97 |

Instructions:

|           |
| --------- |
| blake3    |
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
| blake3    | 1.00 | 1.02 | 1.01 | 0.46 | 1.08  | 0.71 |
| dijkstra  | 1.00 | 1.00 | 1.94 | 0.97 | 1.00  | 0.98 |
| fft       | 1.00 | 1.06 | 1.00 | 0.69 | 1.01  | 0.68 |
| hashmap   | 1.00 | 1.00 | 1.34 | 0.99 | 0.95  | 0.66 |
| lz77      | 1.00 | 1.00 | 2.57 | 1.00 | 1.00  | 1.00 |
| quicksort | 1.00 | 1.00 | 1.00 | 0.98 | 1.00  | 0.97 |
| raytrace  | 1.00 | 1.01 | 0.89 | 0.26 | 1.01  | 0.03 |
| regex-nfa | 1.00 | 0.99 | 3.03 | 0.25 | 1.00  | 0.02 |
| sha256    | 1.00 | 1.00 | 0.89 | 0.25 | 1.00  | 0.02 |
| mean      | 1.00 | 1.01 | 1.36 | 0.55 | 1.00  | 0.24 |

### blake3, 600

Running, and the source:

|       | Time (s) | Times | Instr. | RSS (MB) | Lines | gz (B) |
| ----- | -------- | ----- | ------ | -------- | ----- | ------ |
| C     | 0.86     | 1.06  | -      | 3.16     | 99    | 1,487  |
| Rust  | 0.81     | 1.00  | -      | 3.24     | 107   | 1,439  |
| Go    | 2.51     | 3.11  | -      | 3.18     | 113   | 1,276  |
| Zig   | 0.83     | 1.03  | -      | 1.45     | 87    | 1,515  |
| Goose | 1.27     | 1.58  | -      | 3.41     | 104   | 1,430  |
| Faun  | 3.10     | 3.84  | -      | 2.25     | 85    | 1,441  |

Compiling, and the binary:

|       | Time (ms) | CPU (ms) | Instr. | Mem. (B) | Binary (kB) |
| ----- | --------- | -------- | ------ | -------- | ----------- |
| C     | 164       | 162      | -      | -        | 19          |
| Rust  | 351       | 352      | -      | -        | 386         |
| Go    | 118       | 190      | -      | -        | 1,540       |
| Zig   | 3,401     | 3,368    | -      | -        | 243         |
| Goose | 463       | 460      | -      | -        | 31          |
| Faun  | 73        | 73       | -      | -        | 17          |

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

## Alien

[Alien](origins/alien), as its README says. Measured 2026-12-20 with faun 0.1.0 (11efeaf). Each language's figures as a multiple of C's on each program:

Time:

|              | C    | Rust | Go   | Zig  | Goose | Faun |
| ------------ | ---- | ---- | ---- | ---- | ----- | ---- |
| aho-corasick | 1.00 | 0.97 | 0.98 | 0.97 | 0.93  | 2.13 |
| datalog      | 1.00 | 1.82 | 3.73 | 1.49 | 1.25  | 2.17 |
| gorilla      | 1.00 | 1.16 | 1.45 | 1.13 | 1.31  | 1.94 |
| sat          | 1.00 | 0.98 | 1.50 | 0.99 | 1.41  | 2.13 |
| suffix-array | 1.00 | 1.04 | 1.05 | 1.12 | 1.29  | 4.05 |
| mean         | 1.00 | 1.16 | 1.53 | 1.12 | 1.23  | 2.39 |

Instructions:

|              |
| ------------ |
| aho-corasick |
| datalog      |
| gorilla      |
| sat          |
| suffix-array |
| mean         |

Memory:

|              | C    | Rust | Go   | Zig  | Goose | Faun |
| ------------ | ---- | ---- | ---- | ---- | ----- | ---- |
| aho-corasick | 1.00 | 1.00 | 1.02 | 0.99 | 1.00  | 0.99 |
| datalog      | 1.00 | 0.61 | 0.92 | 0.66 | 0.57  | 0.84 |
| gorilla      | 1.00 | 1.00 | 1.07 | 1.00 | 1.00  | 1.39 |
| sat          | 1.00 | 1.01 | 3.00 | 0.27 | 1.20  | 0.04 |
| suffix-array | 1.00 | 1.00 | 1.39 | 0.98 | 1.19  | 1.72 |
| mean         | 1.00 | 0.91 | 1.33 | 0.70 | 0.96  | 0.59 |

### aho-corasick, 100,000,000

Running, and the source:

|       | Time (s) | Times | Instr. | RSS (MB) | Lines | gz (B) |
| ----- | -------- | ----- | ------ | -------- | ----- | ------ |
| C     | 0.57     | 1.07  | -      | 103      | 71    | 905    |
| Rust  | 0.55     | 1.04  | -      | 103      | 76    | 898    |
| Go    | 0.56     | 1.05  | -      | 105      | 81    | 820    |
| Zig   | 0.56     | 1.04  | -      | 101      | 93    | 1,154  |
| Goose | 0.53     | 1.00  | -      | 103      | 81    | 796    |
| Faun  | 1.22     | 2.28  | -      | 102      | 65    | 1,208  |

Compiling, and the binary:

|       | Time (ms) | CPU (ms) | Instr. | Mem. (B) | Binary (kB) |
| ----- | --------- | -------- | ------ | -------- | ----------- |
| C     | 222       | 221      | -      | -        | 23          |
| Rust  | 313       | 313      | -      | -        | 390         |
| Go    | 126       | 183      | -      | -        | 1,540       |
| Zig   | 4,293     | 4,297    | -      | -        | 245         |
| Goose | 467       | 465      | -      | -        | 27          |
| Faun  | 60        | 59       | -      | -        | 24          |

### datalog, 100,000

Running, and the source:

|       | Time (s) | Times | Instr. | RSS (MB) | Lines | gz (B) |
| ----- | -------- | ----- | ------ | -------- | ----- | ------ |
| C     | 0.76     | 1.00  | -      | 235      | 144   | 1,462  |
| Rust  | 1.38     | 1.82  | -      | 144      | 50    | 655    |
| Go    | 2.84     | 3.73  | -      | 217      | 51    | 541    |
| Zig   | 1.13     | 1.49  | -      | 154      | 65    | 924    |
| Goose | 0.95     | 1.25  | -      | 135      | 54    | 670    |
| Faun  | 1.65     | 2.17  | -      | 197      | 45    | 801    |

Compiling, and the binary:

|       | Time (ms) | CPU (ms) | Instr. | Mem. (B) | Binary (kB) |
| ----- | --------- | -------- | ------ | -------- | ----------- |
| C     | 152       | 150      | -      | -        | 14          |
| Rust  | 331       | 491      | -      | -        | 398         |
| Go    | 106       | 165      | -      | -        | 1,528       |
| Zig   | 4,277     | 4,258    | -      | -        | 250         |
| Goose | 542       | 540      | -      | -        | 27          |
| Faun  | 66        | 65       | -      | -        | 29          |

### gorilla, 10,000,000

Running, and the source:

|       | Time (s) | Times | Instr. | RSS (MB) | Lines | gz (B) |
| ----- | -------- | ----- | ------ | -------- | ----- | ------ |
| C     | 0.41     | 1.00  | -      | 348      | 169   | 1,795  |
| Rust  | 0.47     | 1.16  | -      | 348      | 200   | 1,788  |
| Go    | 0.59     | 1.45  | -      | 372      | 188   | 1,623  |
| Zig   | 0.46     | 1.13  | -      | 346      | 160   | 2,030  |
| Goose | 0.53     | 1.31  | -      | 348      | 150   | 1,648  |
| Faun  | 0.79     | 1.94  | -      | 485      | 120   | 2,041  |

Compiling, and the binary:

|       | Time (ms) | CPU (ms) | Instr. | Mem. (B) | Binary (kB) |
| ----- | --------- | -------- | ------ | -------- | ----------- |
| C     | 225       | 224      | -      | -        | 19          |
| Rust  | 330       | 327      | -      | -        | 390         |
| Go    | 143       | 232      | -      | -        | 1,553       |
| Zig   | 4,844     | 4,844    | -      | -        | 253         |
| Goose | 448       | 439      | -      | -        | 23          |
| Faun  | 116       | 116      | -      | -        | 37          |

### sat, 1,000

Running, and the source:

|       | Time (s) | Times | Instr. | RSS (kB) | Lines | gz (B) |
| ----- | -------- | ----- | ------ | -------- | ----- | ------ |
| C     | 0.61     | 1.02  | -      | 2,425    | 107   | 1,172  |
| Rust  | 0.60     | 1.00  | -      | 2,449    | 136   | 1,323  |
| Go    | 0.92     | 1.54  | -      | 7,266    | 128   | 1,102  |
| Zig   | 0.60     | 1.01  | -      | 659      | 123   | 1,474  |
| Goose | 0.86     | 1.44  | -      | 2,912    | 113   | 1,097  |
| Faun  | 1.31     | 2.18  | -      | 86       | 101   | 1,613  |

Compiling, and the binary:

|       | Time (ms) | CPU (ms) | Instr. | Mem. (B) | Binary (kB) |
| ----- | --------- | -------- | ------ | -------- | ----------- |
| C     | 158       | 149      | -      | -        | 14          |
| Rust  | 335       | 336      | -      | -        | 390         |
| Go    | 143       | 229      | -      | -        | 1,528       |
| Zig   | 4,636     | 4,632    | -      | -        | 249         |
| Goose | 482       | 478      | -      | -        | 27          |
| Faun  | 56        | 56       | -      | -        | 22          |

### suffix-array, 4,000,000

Running, and the source:

|       | Time (s) | Times | Instr. | RSS (MB) | Lines | gz (B) |
| ----- | -------- | ----- | ------ | -------- | ----- | ------ |
| C     | 0.75     | 1.00  | -      | 86       | 90    | 1,184  |
| Rust  | 0.78     | 1.04  | -      | 86       | 107   | 1,242  |
| Go    | 0.79     | 1.05  | -      | 119      | 116   | 1,062  |
| Zig   | 0.84     | 1.12  | -      | 84       | 111   | 1,406  |
| Goose | 0.96     | 1.29  | -      | 102      | 100   | 1,096  |
| Faun  | 3.03     | 4.05  | -      | 147      | 74    | 1,363  |

Compiling, and the binary:

|       | Time (ms) | CPU (ms) | Instr. | Mem. (B) | Binary (kB) |
| ----- | --------- | -------- | ------ | -------- | ----------- |
| C     | 245       | 245      | -      | -        | 19          |
| Rust  | 386       | 388      | -      | -        | 390         |
| Go    | 122       | 196      | -      | -        | 1,540       |
| Zig   | 4,794     | 4,783    | -      | -        | 245         |
| Goose | 572       | 568      | -      | -        | 31          |
| Faun  | 66        | 66       | -      | -        | 29          |

## Sweat

[Sweat](origins/sweat), as its README says. Measured 2026-12-20 with faun 0.1.0 (11efeaf). Each language's figures as a multiple of C's on each program:

Time:

|             | C    | Rust | Go   | Zig  | Goose | Faun |
| ----------- | ---- | ---- | ---- | ---- | ----- | ---- |
| sort-shapes | 1.00 | 0.18 | 0.50 | 0.70 | 0.17  | 1.97 |
| mean        | 1.00 | 0.18 | 0.50 | 0.70 | 0.17  | 1.97 |

Instructions:

|             |
| ----------- |
| sort-shapes |
| mean        |

Memory:

|             | C    | Rust | Go   | Zig  | Goose | Faun |
| ----------- | ---- | ---- | ---- | ---- | ----- | ---- |
| sort-shapes | 1.00 | 0.52 | 1.98 | 0.49 | 0.52  | 1.06 |
| mean        | 1.00 | 0.52 | 1.98 | 0.49 | 0.52  | 1.06 |

### sort-shapes, 4,000,000

Running, and the source:

|       | Time (ms) | Times | Instr. | RSS (MB) | Lines | gz (B) |
| ----- | --------- | ----- | ------ | -------- | ----- | ------ |
| C     | 1,030     | 5.83  | -      | 66       | 32    | 509    |
| Rust  | 185       | 1.05  | -      | 34       | 40    | 424    |
| Go    | 516       | 2.92  | -      | 131      | 44    | 378    |
| Zig   | 721       | 4.08  | -      | 33       | 31    | 551    |
| Goose | 177       | 1.00  | -      | 34       | 27    | 385    |
| Faun  | 2,025     | 11.46 | -      | 70       | 23    | 414    |

Compiling, and the binary:

|       | Time (ms) | CPU (ms) | Instr. | Mem. (B) | Binary (kB) |
| ----- | --------- | -------- | ------ | -------- | ----------- |
| C     | 99        | 98       | -      | -        | 14          |
| Rust  | 370       | 371      | -      | -        | 390         |
| Go    | 124       | 211      | -      | -        | 1,532       |
| Zig   | 5,828     | 5,815    | -      | -        | 278         |
| Goose | 516       | 515      | -      | -        | 27          |
| Faun  | 39        | 40       | -      | -        | 11          |

## Programming Language Benchmarks

[Programming Language Benchmarks](origins/programming-language-benchmarks), as its README says. Measured 2026-12-20 with faun 0.1.0 (11efeaf). Each language's figures as a multiple of C's on each program:

Time:

|      | C    | Rust | Go   | Zig  | Goose | Faun |
| ---- | ---- | ---- | ---- | ---- | ----- | ---- |
| lru  | 1.00 | 1.44 | 1.84 | 3.53 | 1.28  | 2.59 |
| mean | 1.00 | 1.44 | 1.84 | 3.53 | 1.28  | 2.59 |

Instructions:

|      |
| ---- |
| lru  |
| mean |

Memory:

|      | C    | Rust | Go   | Zig  | Goose | Faun |
| ---- | ---- | ---- | ---- | ---- | ----- | ---- |
| lru  | 1.00 | 1.33 | 1.29 | 0.50 | 1.33  | 0.79 |
| mean | 1.00 | 1.33 | 1.29 | 0.50 | 1.33  | 0.79 |

### lru, 20,000,000

Running, and the source:

|       | Time (s) | Times | Instr. | RSS (MB) | Lines | gz (B) |
| ----- | -------- | ----- | ------ | -------- | ----- | ------ |
| C     | 1.05     | 1.00  | -      | 3.19     | 87    | 904    |
| Rust  | 1.52     | 1.44  | -      | 4.24     | 91    | 894    |
| Go    | 1.94     | 1.84  | -      | 4.14     | 80    | 720    |
| Zig   | 3.72     | 3.53  | -      | 1.59     | 85    | 1,067  |
| Goose | 1.35     | 1.28  | -      | 4.25     | 74    | 783    |
| Faun  | 2.74     | 2.59  | -      | 2.54     | 72    | 976    |

Compiling, and the binary:

|       | Time (ms) | CPU (ms) | Instr. | Mem. (B) | Binary (kB) |
| ----- | --------- | -------- | ------ | -------- | ----------- |
| C     | 113       | 112      | -      | -        | 14          |
| Rust  | 404       | 401      | -      | -        | 394         |
| Go    | 114       | 183      | -      | -        | 1,532       |
| Zig   | 5,059     | 5,066    | -      | -        | 245         |
| Goose | 544       | 543      | -      | -        | 27          |
| Faun  | 67        | 67       | -      | -        | 18          |

## Lean

[Lean](origins/lean), as its README says. Measured 2026-12-20 with faun 0.1.0 (11efeaf). Each language's figures as a multiple of C's on each program:

Time:

|            | C    | Rust | Go   | Zig  | Goose | Faun |
| ---------- | ---- | ---- | ---- | ---- | ----- | ---- |
| union-find | 1.00 | 0.51 | 0.77 | 0.66 | 0.47  | 1.75 |
| mean       | 1.00 | 0.51 | 0.77 | 0.66 | 0.47  | 1.75 |

Instructions:

|            |
| ---------- |
| union-find |
| mean       |

Memory:

|            | C    | Rust | Go   | Zig  | Goose | Faun |
| ---------- | ---- | ---- | ---- | ---- | ----- | ---- |
| union-find | 1.00 | 1.13 | 0.88 | 0.56 | 0.88  | 1.87 |
| mean       | 1.00 | 1.13 | 0.88 | 0.56 | 0.88  | 1.87 |

### union-find, 1,000,000

Running, and the source:

|       | Time (s) | Times | Instr. | RSS (MB) | Lines | gz (B) |
| ----- | -------- | ----- | ------ | -------- | ----- | ------ |
| C     | 0.98     | 2.13  | -      | 130      | 63    | 709    |
| Rust  | 0.50     | 1.08  | -      | 146      | 53    | 613    |
| Go    | 0.76     | 1.64  | -      | 115      | 59    | 576    |
| Zig   | 0.64     | 1.40  | -      | 72       | 63    | 812    |
| Goose | 0.46     | 1.00  | -      | 114      | 49    | 594    |
| Faun  | 1.72     | 3.74  | -      | 243      | 50    | 763    |

Compiling, and the binary:

|       | Time (ms) | CPU (ms) | Instr. | Mem. (B) | Binary (kB) |
| ----- | --------- | -------- | ------ | -------- | ----------- |
| C     | 95        | 95       | -      | -        | 14          |
| Rust  | 352       | 352      | -      | -        | 390         |
| Go    | 108       | 193      | -      | -        | 1,536       |
| Zig   | 4,756     | 4,701    | -      | -        | 264         |
| Goose | 522       | 520      | -      | -        | 27          |
| Faun  | 51        | 47       | -      | -        | 17          |

## Halide

[Halide](origins/halide), as its README says. Measured 2026-12-20 with faun 0.1.0 (11efeaf). Each language's figures as a multiple of C's on each program:

Time:

|                 | C    | Rust | Go   | Zig  | Goose | Faun |
| --------------- | ---- | ---- | ---- | ---- | ----- | ---- |
| bilateral-grid  | 1.00 | 0.80 | 1.06 | 0.59 | 0.70  | 3.56 |
| camera-pipe     | 1.00 | 1.59 | 1.79 | 1.17 | 1.25  | 8.85 |
| histogram       | 1.00 | 1.33 | 1.33 | 1.28 | 0.84  | 2.80 |
| local-laplacian | 1.00 | 1.30 | 1.51 | 1.53 | 0.94  | 2.68 |
| nl-means        | 1.00 | 1.52 | 3.20 | 1.08 | 1.32  | 6.39 |
| mean            | 1.00 | 1.28 | 1.65 | 1.08 | 0.98  | 4.32 |

Instructions:

|                 |
| --------------- |
| bilateral-grid  |
| camera-pipe     |
| histogram       |
| local-laplacian |
| nl-means        |
| mean            |

Memory:

|                 | C    | Rust | Go   | Zig  | Goose | Faun |
| --------------- | ---- | ---- | ---- | ---- | ----- | ---- |
| bilateral-grid  | 1.00 | 1.00 | 1.00 | 0.99 | 1.00  | 0.77 |
| camera-pipe     | 1.00 | 1.00 | 1.00 | 0.99 | 1.00  | 0.75 |
| histogram       | 1.00 | 0.98 | 0.95 | 0.39 | 1.03  | 0.27 |
| local-laplacian | 1.00 | 1.00 | 2.37 | 0.99 | 1.10  | 1.10 |
| nl-means        | 1.00 | 1.00 | 1.01 | 0.98 | 1.00  | 1.23 |
| mean            | 1.00 | 1.00 | 1.18 | 0.82 | 1.03  | 0.73 |

### bilateral-grid, 4,096

Running, and the source:

|       | Time (s) | Times | Instr. | RSS (MB) | Lines | gz (B) |
| ----- | -------- | ----- | ------ | -------- | ----- | ------ |
| C     | 0.52     | 1.69  | -      | 163      | 83    | 1,139  |
| Rust  | 0.42     | 1.36  | -      | 163      | 92    | 1,198  |
| Go    | 0.56     | 1.80  | -      | 163      | 87    | 1,002  |
| Zig   | 0.31     | 1.00  | -      | 161      | 100   | 1,398  |
| Goose | 0.37     | 1.18  | -      | 163      | 84    | 1,060  |
| Faun  | 1.86     | 6.01  | -      | 125      | 69    | 1,176  |

Compiling, and the binary:

|       | Time (ms) | CPU (ms) | Instr. | Mem. (B) | Binary (kB) |
| ----- | --------- | -------- | ------ | -------- | ----------- |
| C     | 164       | 163      | -      | -        | 14          |
| Rust  | 269       | 271      | -      | -        | 386         |
| Go    | 128       | 202      | -      | -        | 1,528       |
| Zig   | 4,510     | 4,492    | -      | -        | 244         |
| Goose | 431       | 430      | -      | -        | 27          |
| Faun  | 93        | 92       | -      | -        | 21          |

### camera-pipe, 6,144

Running, and the source:

|       | Time (s) | Times | Instr. | RSS (MB) | Lines | gz (B) |
| ----- | -------- | ----- | ------ | -------- | ----- | ------ |
| C     | 0.86     | 1.00  | -      | 304      | 144   | 1,849  |
| Rust  | 1.37     | 1.59  | -      | 304      | 169   | 1,909  |
| Go    | 1.54     | 1.79  | -      | 305      | 162   | 1,771  |
| Zig   | 1.00     | 1.17  | -      | 302      | 156   | 2,037  |
| Goose | 1.08     | 1.25  | -      | 304      | 149   | 1,721  |
| Faun  | 7.60     | 8.85  | -      | 228      | 121   | 2,262  |

Compiling, and the binary:

|       | Time (ms) | CPU (ms) | Instr. | Mem. (B) | Binary (kB) |
| ----- | --------- | -------- | ------ | -------- | ----------- |
| C     | 418       | 404      | -      | -        | 23          |
| Rust  | 482       | 481      | -      | -        | 398         |
| Go    | 140       | 215      | -      | -        | 1,544       |
| Zig   | 5,307     | 5,289    | -      | -        | 247         |
| Goose | 975       | 973      | -      | -        | 31          |
| Faun  | 194       | 193      | -      | -        | 37          |

### histogram, 250

Running, and the source:

|       | Time (s) | Times | Instr. | RSS (MB) | Lines | gz (B) |
| ----- | -------- | ----- | ------ | -------- | ----- | ------ |
| C     | 0.76     | 1.18  | -      | 3.09     | 48    | 772    |
| Rust  | 1.02     | 1.58  | -      | 3.03     | 62    | 818    |
| Go    | 1.02     | 1.58  | -      | 2.95     | 58    | 692    |
| Zig   | 0.98     | 1.52  | -      | 1.19     | 63    | 979    |
| Goose | 0.65     | 1.00  | -      | 3.19     | 50    | 740    |
| Faun  | 2.14     | 3.32  | -      | 0.82     | 50    | 885    |

Compiling, and the binary:

|       | Time (ms) | CPU (ms) | Instr. | Mem. (B) | Binary (kB) |
| ----- | --------- | -------- | ------ | -------- | ----------- |
| C     | 140       | 140      | -      | -        | 14          |
| Rust  | 258       | 259      | -      | -        | 390         |
| Go    | 132       | 220      | -      | -        | 1,528       |
| Zig   | 3,946     | 3,950    | -      | -        | 243         |
| Goose | 377       | 372      | -      | -        | 23          |
| Faun  | 78        | 78       | -      | -        | 20          |

### local-laplacian, 2,048

Running, and the source:

|       | Time (s) | Times | Instr. | RSS (MB) | Lines | gz (B) |
| ----- | -------- | ----- | ------ | -------- | ----- | ------ |
| C     | 0.66     | 1.07  | -      | 184      | 106   | 1,259  |
| Rust  | 0.86     | 1.39  | -      | 185      | 128   | 1,376  |
| Go    | 1.00     | 1.61  | -      | 437      | 126   | 1,166  |
| Zig   | 1.01     | 1.63  | -      | 182      | 141   | 1,705  |
| Goose | 0.62     | 1.00  | -      | 204      | 105   | 1,256  |
| Faun  | 1.77     | 2.86  | -      | 204      | 100   | 1,517  |

Compiling, and the binary:

|       | Time (ms) | CPU (ms) | Instr. | Mem. (B) | Binary (kB) |
| ----- | --------- | -------- | ------ | -------- | ----------- |
| C     | 336       | 335      | -      | -        | 23          |
| Rust  | 500       | 501      | -      | -        | 398         |
| Go    | 120       | 199      | -      | -        | 1,528       |
| Zig   | 4,860     | 4,859    | -      | -        | 251         |
| Goose | 753       | 752      | -      | -        | 35          |
| Faun  | 121       | 121      | -      | -        | 24          |

### nl-means, 1,536

Running, and the source:

|       | Time (s) | Times | Instr. | RSS (MB) | Lines | gz (B) |
| ----- | -------- | ----- | ------ | -------- | ----- | ------ |
| C     | 0.68     | 1.00  | -      | 97       | 66    | 826    |
| Rust  | 1.03     | 1.52  | -      | 97       | 76    | 886    |
| Go    | 2.17     | 3.20  | -      | 97       | 80    | 739    |
| Zig   | 0.73     | 1.08  | -      | 95       | 91    | 1,134  |
| Goose | 0.90     | 1.32  | -      | 97       | 70    | 778    |
| Faun  | 4.34     | 6.39  | -      | 119      | 54    | 916    |

Compiling, and the binary:

|       | Time (ms) | CPU (ms) | Instr. | Mem. (B) | Binary (kB) |
| ----- | --------- | -------- | ------ | -------- | ----------- |
| C     | 225       | 224      | -      | -        | 19          |
| Rust  | 305       | 307      | -      | -        | 390         |
| Go    | 119       | 189      | -      | -        | 1,528       |
| Zig   | 3,965     | 3,971    | -      | -        | 244         |
| Goose | 485       | 482      | -      | -        | 27          |
| Faun  | 85        | 85       | -      | -        | 16          |
