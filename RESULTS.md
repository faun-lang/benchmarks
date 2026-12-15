# Results

2026-12-15, AMD Ryzen 9 9950X 16-Core Processor, Linux 6.12.120, full sizes. [README.md](README.md) says what is measured. Each figure is the median of its samples. `Times` is the time as a multiple of the fastest, `RSS` the peak memory, `Lines` the source's lines that are neither blank nor only comment, and `Gzip` the source compressed.

- gcc (GCC) 15.3.0
- rustc 1.95.0 (59807616e 2026-04-14) (built from a source tarball)
- go version go1.26.10 linux/amd64
- goose 052dc6f (runtime 7dae532b125a)
- faun 0.1.0 (db6dc83)

## Across suites

Each language's time, instructions and peak memory as a multiple of C's on each program, so C is 1.00 and less is better. A suite's row is the geometric mean of its programs, and the last row the mean of the suites' means, so that a large suite counts for no more than a small one. C (expert) and Rust (expert) are `expert.c` and `expert.rs`. C (expert), Rust (expert), Goose are in one suite alone, so their mean is that suite's, given under each table rather than in a column that would be empty but for one row.

Time:

|                   | C    | Rust | Go   | Faun |
| ----------------- | ---- | ---- | ---- | ---- |
| Everyday programs | 1.00 | 1.02 | 1.25 | 1.40 |
| Benchmarks game   | 1.00 | 0.93 | 1.81 | 0.70 |
| Plain vs expert   | 1.00 | 1.01 | -    | 0.93 |
| Koka              | 1.00 | 1.42 | 1.77 | 0.75 |
| Are We Fast Yet   | 1.00 | 1.08 | 1.65 | 2.63 |
| plb2              | 1.00 | 1.09 | 1.37 | 0.51 |
| Formats           | 1.00 | 1.11 | 0.67 | 1.37 |
| mean              | 1.00 | 1.08 | 1.35 | 1.03 |

In Plain vs expert alone: C (expert) 0.60, Rust (expert) 0.56, Goose 0.63.

Instructions:

|                   | C    | Rust | Go   | Faun |
| ----------------- | ---- | ---- | ---- | ---- |
| Everyday programs | 1.00 | 1.15 | 1.73 | 1.88 |
| Benchmarks game   | 1.00 | 0.99 | 1.98 | 0.81 |
| Plain vs expert   | 1.00 | 1.01 | -    | 0.84 |
| Koka              | 1.00 | 1.82 | 3.09 | 1.14 |
| Are We Fast Yet   | 1.00 | 1.34 | 2.18 | 4.16 |
| plb2              | 1.00 | 1.12 | 1.78 | 0.84 |
| Formats           | 1.00 | 1.05 | 0.32 | 1.50 |
| mean              | 1.00 | 1.19 | 1.53 | 1.34 |

In Plain vs expert alone: C (expert) 0.56, Rust (expert) 0.57, Goose 0.51.

Memory:

|                   | C    | Rust | Go   | Faun |
| ----------------- | ---- | ---- | ---- | ---- |
| Everyday programs | 1.00 | 0.99 | 1.88 | 3.16 |
| Benchmarks game   | 1.00 | 1.16 | 1.65 | 0.13 |
| Plain vs expert   | 1.00 | 0.98 | -    | 0.48 |
| Koka              | 1.00 | 0.98 | 1.28 | 0.61 |
| Are We Fast Yet   | 1.00 | 0.95 | 2.60 | 0.14 |
| plb2              | 1.00 | 1.12 | 1.10 | 0.74 |
| Formats           | 1.00 | 1.11 | 1.12 | 1.08 |
| mean              | 1.00 | 1.04 | 1.53 | 0.54 |

In Plain vs expert alone: C (expert) 0.68, Rust (expert) 0.66, Goose 0.59.

## Everyday programs

[Everyday programs](suites/everyday), as its README says. Measured 2026-12-15. Each language's figures as a multiple of C's on each program:

Time:

|                    | C    | Rust | Go   | Faun |
| ------------------ | ---- | ---- | ---- | ---- |
| greeting           | 1.00 | 1.31 | 2.44 | 0.36 |
| fizzbuzz           | 1.00 | 1.07 | 2.44 | 0.97 |
| shapes             | 1.00 | 0.68 | 0.90 | 0.92 |
| quicksort          | 1.00 | 0.93 | 1.03 | 2.99 |
| error-handling     | 1.00 | 0.97 | 1.07 | 1.28 |
| shopping-cart      | 1.00 | 1.31 | 1.23 | 1.34 |
| support-ticket     | 1.00 | 1.16 | 1.00 | 1.21 |
| group-by           | 1.00 | 0.38 | 0.71 | 0.54 |
| dynamic-dispatch   | 1.00 | 1.01 | 1.18 | 0.75 |
| expression-problem | 1.00 | 0.88 | 0.93 | 0.52 |
| binary-search-tree | 1.00 | 1.03 | 1.00 | 1.12 |
| shortest-path      | 1.00 | 0.99 | 1.40 | 1.14 |
| run-length         | 1.00 | 0.97 | 0.52 | 1.35 |
| edit-distance      | 1.00 | 0.85 | 1.24 | 6.13 |
| word-frequency     | 1.00 | 0.83 | 1.11 | 1.09 |
| calculator         | 1.00 | 1.41 | 2.79 | 1.79 |
| access-log         | 1.00 | 0.56 | 0.79 | 1.29 |
| interpreter        | 1.00 | 1.38 | 0.95 | 2.18 |
| primes             | 1.00 | 0.93 | 1.02 | 1.01 |
| sudoku             | 1.00 | 1.06 | 1.21 | 1.75 |
| game-of-life       | 1.00 | 3.09 | 5.16 | 5.11 |
| mean               | 1.00 | 1.02 | 1.25 | 1.40 |

Instructions:

|                    | C    | Rust | Go    | Faun  |
| ------------------ | ---- | ---- | ----- | ----- |
| greeting           | 1.00 | 1.82 | 2.42  | 0.01  |
| fizzbuzz           | 1.00 | 0.96 | 2.14  | 0.81  |
| shapes             | 1.00 | 0.57 | 0.75  | 0.70  |
| quicksort          | 1.00 | 0.79 | 0.85  | 2.87  |
| error-handling     | 1.00 | 1.28 | 1.58  | 1.70  |
| shopping-cart      | 1.00 | 0.91 | 1.04  | 1.03  |
| support-ticket     | 1.00 | 0.91 | 0.87  | 0.83  |
| group-by           | 1.00 | 0.80 | 1.60  | 0.82  |
| dynamic-dispatch   | 1.00 | 1.23 | 2.68  | 1.76  |
| expression-problem | 1.00 | 1.08 | 1.21  | 0.41  |
| binary-search-tree | 1.00 | 0.78 | 1.42  | 1.73  |
| shortest-path      | 1.00 | 2.15 | 4.03  | 2.99  |
| run-length         | 1.00 | 0.64 | 0.28  | 1.06  |
| edit-distance      | 1.00 | 1.12 | 1.55  | 7.99  |
| word-frequency     | 1.00 | 1.26 | 1.72  | 1.73  |
| calculator         | 1.00 | 2.04 | 4.78  | 3.02  |
| access-log         | 1.00 | 0.56 | 0.79  | 1.30  |
| interpreter        | 1.00 | 1.88 | 1.23  | 2.87  |
| primes             | 1.00 | 0.86 | 1.25  | 1.09  |
| sudoku             | 1.00 | 1.86 | 3.15  | 4.53  |
| game-of-life       | 1.00 | 3.95 | 10.53 | 11.26 |
| mean               | 1.00 | 1.15 | 1.73  | 1.88  |

Memory:

|                    | C    | Rust  | Go    | Faun   |
| ------------------ | ---- | ----- | ----- | ------ |
| greeting           | 1.00 | 1.12  | 1.04  | 0.02   |
| fizzbuzz           | 1.00 | 1.06  | 3.35  | 29.61  |
| shapes             | 1.00 | 1.01  | 3.18  | 80.48  |
| quicksort          | 1.00 | 1.00  | 2.06  | 5.87   |
| error-handling     | 1.00 | 1.04  | 3.20  | 91.23  |
| shopping-cart      | 1.00 | 1.22  | 2.44  | 52.60  |
| support-ticket     | 1.00 | 2.19  | 2.57  | 3.15   |
| group-by           | 1.00 | 1.92  | 4.34  | 3.56   |
| dynamic-dispatch   | 1.00 | 1.03  | 1.05  | 0.03   |
| expression-problem | 1.00 | 1.00  | 0.73  | 0.62   |
| binary-search-tree | 1.00 | 1.00  | 0.82  | 1.27   |
| shortest-path      | 1.00 | 0.17  | 0.38  | 0.15   |
| run-length         | 1.00 | 1.10  | 3.31  | 109.78 |
| edit-distance      | 1.00 | 1.05  | 3.32  | 77.50  |
| word-frequency     | 1.00 | 13.96 | 29.38 | 13.61  |
| calculator         | 1.00 | 1.06  | 3.29  | 169.63 |
| access-log         | 1.00 | 0.98  | 2.70  | 109.02 |
| interpreter        | 1.00 | 1.19  | 2.26  | 0.22   |
| primes             | 1.00 | 1.00  | 1.01  | 0.98   |
| sudoku             | 1.00 | 1.03  | 1.50  | 0.88   |
| game-of-life       | 1.00 | 1.10  | 3.41  | 0.04   |
| mean               | 1.00 | 0.99  | 1.88  | 3.16   |

### everyday/greeting

Running, and the source:

|      | Time (µs) | Times | Instr. (k) | RSS (kB) | Lines | Gzip (B) |
| ---- | --------- | ----- | ---------- | -------- | ----- | -------- |
| C    | 295       | 2.78  | 199.1      | 2,200    | 6     | 141      |
| Rust | 386       | 3.64  | 361.7      | 2,458    | 5     | 124      |
| Go   | 719       | 6.79  | 481.8      | 2,294    | 12    | 135      |
| Faun | 106       | 1.00  | 2.1        | 53       | 5     | 130      |

Compiling, and the binary:

|      | Time (ms) | CPU (ms) | Instr. (M) | Mem. (MB) | Binary (kB) |
| ---- | --------- | -------- | ---------- | --------- | ----------- |
| C    | 40        | 40       | 244        | 10.8      | 14.4        |
| Rust | 114       | 115      | 462        | 40.6      | 398.1       |
| Go   | 65        | 120      | 569        | 39.0      | 1,609.9     |
| Faun | 17        | 18       | 118        | 10.7      | 5.8         |

### everyday/fizzbuzz, 10,000,000

Running, and the source:

|      | Time (ms) | Times | Instr. (G) | RSS (MB) | Lines | Gzip (B) |
| ---- | --------- | ----- | ---------- | -------- | ----- | -------- |
| C    | 161       | 1.03  | 4.61       | 2.30     | 17    | 245      |
| Rust | 172       | 1.10  | 4.40       | 2.45     | 20    | 313      |
| Go   | 392       | 2.51  | 9.84       | 7.72     | 35    | 316      |
| Faun | 156       | 1.00  | 3.74       | 68.16    | 12    | 217      |

Compiling, and the binary:

|      | Time (ms) | CPU (ms) | Instr. (M) | Mem. (MB) | Binary (kB) |
| ---- | --------- | -------- | ---------- | --------- | ----------- |
| C    | 47        | 47       | 300        | 10.8      | 14.5        |
| Rust | 186       | 188      | 902        | 45.5      | 406.3       |
| Go   | 71        | 136      | 617        | 42.3      | 1,671.3     |
| Faun | 19        | 19       | 129        | 11.0      | 8.3         |

### everyday/shapes, 5,000,000

Running, and the source:

|      | Time (s) | Times | Instr. (G) | RSS (MB) | Lines | Gzip (B) |
| ---- | -------- | ----- | ---------- | -------- | ----- | -------- |
| C    | 0.35     | 1.46  | 10.39      | 2.4      | 44    | 554      |
| Rust | 0.24     | 1.00  | 5.88       | 2.4      | 46    | 539      |
| Go   | 0.32     | 1.32  | 7.75       | 7.7      | 58    | 619      |
| Faun | 0.32     | 1.34  | 7.30       | 195.8    | 26    | 468      |

Compiling, and the binary:

|      | Time (ms) | CPU (ms) | Instr. (G) | Mem. (MB) | Binary (kB) |
| ---- | --------- | -------- | ---------- | --------- | ----------- |
| C    | 50        | 51       | 0.32       | 10.6      | 14          |
| Rust | 205       | 206      | 1.10       | 46.9      | 406         |
| Go   | 74        | 141      | 0.66       | 39.7      | 1,696       |
| Faun | 28        | 28       | 0.22       | 13.3      | 17          |

### everyday/quicksort, 3,000,000

Running, and the source:

|      | Time (s) | Times | Instr. (G) | RSS (MB) | Lines | Gzip (B) |
| ---- | -------- | ----- | ---------- | -------- | ----- | -------- |
| C    | 0.25     | 1.08  | 3.76       | 26       | 30    | 419      |
| Rust | 0.23     | 1.00  | 2.95       | 26       | 29    | 355      |
| Go   | 0.25     | 1.11  | 3.19       | 54       | 42    | 395      |
| Faun | 0.74     | 3.23  | 10.78      | 154      | 15    | 292      |

Compiling, and the binary:

|      | Time (ms) | CPU (ms) | Instr. (G) | Mem. (MB) | Binary (kB) |
| ---- | --------- | -------- | ---------- | --------- | ----------- |
| C    | 82        | 82       | 0.73       | 11.5      | 14          |
| Rust | 173       | 174      | 0.82       | 46.4      | 406         |
| Go   | 72        | 135      | 0.62       | 43.0      | 1,675       |
| Faun | 28        | 28       | 0.22       | 13.0      | 16          |

### everyday/error-handling, 5,000,000

Running, and the source:

|      | Time (s) | Times | Instr. (G) | RSS (MB) | Lines | Gzip (B) |
| ---- | -------- | ----- | ---------- | -------- | ----- | -------- |
| C    | 0.31     | 1.03  | 5.11       | 2.4      | 80    | 977      |
| Rust | 0.30     | 1.00  | 6.53       | 2.5      | 69    | 871      |
| Go   | 0.33     | 1.11  | 8.08       | 7.6      | 90    | 798      |
| Faun | 0.40     | 1.32  | 8.71       | 216.0    | 44    | 761      |

Compiling, and the binary:

|      | Time (ms) | CPU (ms) | Instr. (G) | Mem. (MB) | Binary (kB) |
| ---- | --------- | -------- | ---------- | --------- | ----------- |
| C    | 60        | 60       | 0.41       | 10.7      | 15          |
| Rust | 203       | 342      | 1.78       | 52.6      | 410         |
| Go   | 75        | 147      | 0.67       | 43.1      | 1,700       |
| Faun | 34        | 34       | 0.29       | 14.5      | 20          |

### everyday/shopping-cart, 5,000,000

Running, and the source:

|      | Time (s) | Times | Instr. (G) | RSS (MB) | Lines | Gzip (B) |
| ---- | -------- | ----- | ---------- | -------- | ----- | -------- |
| C    | 0.38     | 1.00  | 8.49       | 3.4      | 67    | 837      |
| Rust | 0.49     | 1.31  | 7.74       | 4.1      | 53    | 668      |
| Go   | 0.46     | 1.23  | 8.80       | 8.2      | 69    | 646      |
| Faun | 0.50     | 1.34  | 8.73       | 177.7    | 31    | 583      |

Compiling, and the binary:

|      | Time (ms) | CPU (ms) | Instr. (G) | Mem. (MB) | Binary (kB) |
| ---- | --------- | -------- | ---------- | --------- | ----------- |
| C    | 68        | 68       | 0.46       | 10.8      | 15          |
| Rust | 207       | 274      | 1.39       | 49.8      | 410         |
| Go   | 76        | 149      | 0.69       | 42.9      | 1,704       |
| Faun | 32        | 32       | 0.25       | 14.3      | 21          |

### everyday/support-ticket, 3,000,000

Running, and the source:

|      | Time (s) | Times | Instr. (G) | RSS (MB) | Lines | Gzip (B) |
| ---- | -------- | ----- | ---------- | -------- | ----- | -------- |
| C    | 0.67     | 1.00  | 6.73       | 55       | 53    | 760      |
| Rust | 0.78     | 1.16  | 6.13       | 121      | 55    | 673      |
| Go   | 0.67     | 1.00  | 5.84       | 142      | 74    | 635      |
| Faun | 0.81     | 1.21  | 5.60       | 174      | 30    | 584      |

Compiling, and the binary:

|      | Time (ms) | CPU (ms) | Instr. (G) | Mem. (MB) | Binary (kB) |
| ---- | --------- | -------- | ---------- | --------- | ----------- |
| C    | 113       | 113      | 0.95       | 13.3      | 15          |
| Rust | 218       | 373      | 2.04       | 56.0      | 415         |
| Go   | 75        | 145      | 0.65       | 43.0      | 1,692       |
| Faun | 38        | 38       | 0.33       | 14.9      | 25          |

### everyday/group-by, 60,000

Running, and the source:

|      | Time (ms) | Times | Instr. (M) | RSS (MB) | Lines | Gzip (B) |
| ---- | --------- | ----- | ---------- | -------- | ----- | -------- |
| C    | 34.2      | 2.64  | 210        | 5.57     | 63    | 896      |
| Rust | 13.0      | 1.00  | 167        | 10.68    | 53    | 658      |
| Go   | 24.3      | 1.88  | 335        | 24.16    | 67    | 750      |
| Faun | 18.3      | 1.41  | 172        | 19.83    | 23    | 470      |

Compiling, and the binary:

|      | Time (ms) | CPU (ms) | Instr. (G) | Mem. (MB) | Binary (kB) |
| ---- | --------- | -------- | ---------- | --------- | ----------- |
| C    | 67        | 67       | 0.43       | 10.9      | 14          |
| Rust | 269       | 843      | 5.05       | 68.8      | 439         |
| Go   | 87        | 225      | 0.96       | 53.6      | 1,733       |
| Faun | 49        | 49       | 0.43       | 19.1      | 43          |

### everyday/dynamic-dispatch, 200,000,000

Running, and the source:

|      | Time (s) | Times | Instr. (G) | RSS (kB) | Lines | Gzip (B) |
| ---- | -------- | ----- | ---------- | -------- | ----- | -------- |
| C    | 1.78     | 1.34  | 18.0       | 2,372    | 43    | 608      |
| Rust | 1.80     | 1.35  | 22.2       | 2,449    | 59    | 581      |
| Go   | 2.10     | 1.58  | 48.2       | 2,494    | 69    | 603      |
| Faun | 1.33     | 1.00  | 31.6       | 78       | 25    | 467      |

Compiling, and the binary:

|      | Time (ms) | CPU (ms) | Instr. (G) | Mem. (MB) | Binary (kB) |
| ---- | --------- | -------- | ---------- | --------- | ----------- |
| C    | 58        | 58       | 0.38       | 10.6      | 14          |
| Rust | 186       | 233      | 1.17       | 48.8      | 410         |
| Go   | 75        | 147      | 0.67       | 43.1      | 1,786       |
| Faun | 30        | 30       | 0.25       | 13.7      | 16          |

### everyday/expression-problem, 22

Running, and the source:

|      | Time (s) | Times | Instr. (G) | RSS (MB) | Lines | Gzip (B) |
| ---- | -------- | ----- | ---------- | -------- | ----- | -------- |
| C    | 0.47     | 1.93  | 4.10       | 282      | 87    | 903      |
| Rust | 0.42     | 1.71  | 4.42       | 282      | 62    | 644      |
| Go   | 0.44     | 1.79  | 4.96       | 207      | 71    | 654      |
| Faun | 0.24     | 1.00  | 1.68       | 175      | 41    | 539      |

Compiling, and the binary:

|      | Time (ms) | CPU (ms) | Instr. (M) | Mem. (MB) | Binary (kB) |
| ---- | --------- | -------- | ---------- | --------- | ----------- |
| C    | 163       | 161      | 1,554      | 12.3      | 19          |
| Rust | 147       | 148      | 675        | 42.2      | 402         |
| Go   | 72        | 139      | 626        | 40.1      | 1,671       |
| Faun | 22        | 22       | 164        | 11.4      | 16          |

### everyday/binary-search-tree, 2,000,000

Running, and the source:

|      | Time (s) | Times | Instr. (G) | RSS (MB) | Lines | Gzip (B) |
| ---- | -------- | ----- | ---------- | -------- | ----- | -------- |
| C    | 0.78     | 1.00  | 3.47       | 66.3     | 40    | 440      |
| Rust | 0.80     | 1.03  | 2.71       | 66.4     | 39    | 433      |
| Go   | 0.78     | 1.00  | 4.93       | 54.3     | 51    | 438      |
| Faun | 0.87     | 1.12  | 5.99       | 83.9     | 21    | 375      |

Compiling, and the binary:

|      | Time (ms) | CPU (ms) | Instr. (G) | Mem. (MB) | Binary (kB) |
| ---- | --------- | -------- | ---------- | --------- | ----------- |
| C    | 118       | 118      | 1.26       | 13.2      | 19          |
| Rust | 162       | 163      | 0.76       | 45.0      | 406         |
| Go   | 73        | 141      | 0.63       | 43.1      | 1,684       |
| Faun | 28        | 28       | 0.22       | 12.8      | 17          |

### everyday/shortest-path, 5,000

Running, and the source:

|      | Time (ms) | Times | Instr. (G) | RSS (MB) | Lines | Gzip (B) |
| ---- | --------- | ----- | ---------- | -------- | ----- | -------- |
| C    | 170       | 1.01  | 0.38       | 164      | 39    | 563      |
| Rust | 168       | 1.00  | 0.81       | 27       | 35    | 468      |
| Go   | 238       | 1.41  | 1.52       | 62       | 40    | 428      |
| Faun | 194       | 1.16  | 1.13       | 25       | 22    | 468      |

Compiling, and the binary:

|      | Time (ms) | CPU (ms) | Instr. (M) | Mem. (MB) | Binary (kB) |
| ---- | --------- | -------- | ---------- | --------- | ----------- |
| C    | 58        | 58       | 389        | 10.5      | 14.5        |
| Rust | 151       | 152      | 704        | 44.9      | 406.4       |
| Go   | 72        | 135      | 622        | 39.5      | 1,667.2     |
| Faun | 22        | 22       | 158        | 12.0      | 9.4         |

### everyday/run-length, 2,000,000

Running, and the source:

|      | Time (s) | Times | Instr. (G) | RSS (MB) | Lines | Gzip (B) |
| ---- | -------- | ----- | ---------- | -------- | ----- | -------- |
| C    | 0.88     | 1.94  | 22.32      | 2.3      | 18    | 251      |
| Rust | 0.85     | 1.88  | 14.35      | 2.6      | 16    | 287      |
| Go   | 0.45     | 1.00  | 6.29       | 7.7      | 34    | 355      |
| Faun | 1.18     | 2.62  | 23.61      | 255.9    | 12    | 252      |

Compiling, and the binary:

|      | Time (ms) | CPU (ms) | Instr. (M) | Mem. (MB) | Binary (kB) |
| ---- | --------- | -------- | ---------- | --------- | ----------- |
| C    | 48        | 48       | 297        | 10.9      | 14.5        |
| Rust | 165       | 225      | 1,084      | 48.1      | 406.4       |
| Go   | 72        | 137      | 620        | 42.6      | 1,675.4     |
| Faun | 23        | 24       | 171        | 11.6      | 9.0         |

### everyday/edit-distance, 2,000,000

Running, and the source:

|      | Time (s) | Times | Instr. (G) | RSS (MB) | Lines | Gzip (B) |
| ---- | -------- | ----- | ---------- | -------- | ----- | -------- |
| C    | 0.64     | 1.17  | 10.5       | 2.3      | 30    | 421      |
| Rust | 0.54     | 1.00  | 11.8       | 2.5      | 27    | 419      |
| Go   | 0.79     | 1.45  | 16.3       | 7.7      | 45    | 401      |
| Faun | 3.91     | 7.18  | 84.1       | 180.6    | 23    | 439      |

Compiling, and the binary:

|      | Time (ms) | CPU (ms) | Instr. (G) | Mem. (MB) | Binary (kB) |
| ---- | --------- | -------- | ---------- | --------- | ----------- |
| C    | 57        | 57       | 0.36       | 10.9      | 14          |
| Rust | 187       | 249      | 1.22       | 48.9      | 406         |
| Go   | 74        | 139      | 0.64       | 43.3      | 1,675       |
| Faun | 30        | 30       | 0.24       | 12.9      | 17          |

### everyday/word-frequency, 10,000,000

Running, and the source:

|      | Time (s) | Times | Instr. (G) | RSS (MB) | Lines | Gzip (B) |
| ---- | -------- | ----- | ---------- | -------- | ----- | -------- |
| C    | 0.66     | 1.20  | 6.01       | 6.8      | 56    | 730      |
| Rust | 0.55     | 1.00  | 7.58       | 94.9     | 20    | 409      |
| Go   | 0.73     | 1.34  | 10.32      | 199.8    | 46    | 513      |
| Faun | 0.72     | 1.32  | 10.36      | 92.5     | 17    | 394      |

Compiling, and the binary:

|      | Time (ms) | CPU (ms) | Instr. (G) | Mem. (MB) | Binary (kB) |
| ---- | --------- | -------- | ---------- | --------- | ----------- |
| C    | 121       | 121      | 1.03       | 14.3      | 15          |
| Rust | 227       | 478      | 2.71       | 58.3      | 427         |
| Go   | 80        | 171      | 0.78       | 44.2      | 1,696       |
| Faun | 36        | 36       | 0.29       | 14.9      | 22          |

### everyday/calculator, 5,000,000

Running, and the source:

|      | Time (s) | Times | Instr. (G) | RSS (MB) | Lines | Gzip (B) |
| ---- | -------- | ----- | ---------- | -------- | ----- | -------- |
| C    | 0.95     | 1.00  | 11.0       | 2.4      | 92    | 930      |
| Rust | 1.34     | 1.41  | 22.4       | 2.5      | 100   | 873      |
| Go   | 2.63     | 2.79  | 52.5       | 7.8      | 123   | 922      |
| Faun | 1.69     | 1.79  | 33.2       | 401.6    | 70    | 808      |

Compiling, and the binary:

|      | Time (ms) | CPU (ms) | Instr. (G) | Mem. (MB) | Binary (kB) |
| ---- | --------- | -------- | ---------- | --------- | ----------- |
| C    | 91        | 91       | 0.72       | 12.0      | 14          |
| Rust | 250       | 446      | 2.55       | 56.9      | 423         |
| Go   | 73        | 146      | 0.66       | 41.7      | 1,688       |
| Faun | 50        | 49       | 0.47       | 20.7      | 40          |

### everyday/access-log, 3,000,000

Running, and the source:

|      | Time (s) | Times | Instr. (G) | RSS (MB) | Lines | Gzip (B) |
| ---- | -------- | ----- | ---------- | -------- | ----- | -------- |
| C    | 0.62     | 1.78  | 13.59      | 2.9      | 67    | 948      |
| Rust | 0.35     | 1.00  | 7.60       | 2.9      | 55    | 708      |
| Go   | 0.49     | 1.40  | 10.68      | 7.9      | 81    | 774      |
| Faun | 0.80     | 2.30  | 17.65      | 319.3    | 35    | 674      |

Compiling, and the binary:

|      | Time (ms) | CPU (ms) | Instr. (G) | Mem. (MB) | Binary (kB) |
| ---- | --------- | -------- | ---------- | --------- | ----------- |
| C    | 119       | 119      | 1.02       | 14.0      | 15          |
| Rust | 235       | 565      | 3.30       | 61.8      | 431         |
| Go   | 80        | 171      | 0.77       | 44.2      | 1,712       |
| Faun | 43        | 43       | 0.38       | 16.3      | 30          |

### everyday/interpreter, 4,000

Running, and the source:

|      | Time (s) | Times | Instr. (G) | RSS (MB) | Lines | Gzip (B) |
| ---- | -------- | ----- | ---------- | -------- | ----- | -------- |
| C    | 1.38     | 1.06  | 23.4       | 2.81     | 150   | 1,567    |
| Rust | 1.90     | 1.45  | 44.1       | 3.35     | 143   | 1,499    |
| Go   | 1.30     | 1.00  | 28.9       | 6.37     | 161   | 1,297    |
| Faun | 3.00     | 2.30  | 67.4       | 0.63     | 86    | 1,452    |

Compiling, and the binary:

|      | Time (ms) | CPU (ms) | Instr. (G) | Mem. (MB) | Binary (kB) |
| ---- | --------- | -------- | ---------- | --------- | ----------- |
| C    | 101       | 101      | 0.77       | 11.5      | 15          |
| Rust | 298       | 403      | 2.22       | 53.8      | 423         |
| Go   | 74        | 148      | 0.69       | 40.3      | 1,725       |
| Faun | 40        | 40       | 0.35       | 18.0      | 32          |

### everyday/primes, 100,000,000

Running, and the source:

|      | Time (s) | Times | Instr. (G) | RSS (MB) | Lines | Gzip (B) |
| ---- | -------- | ----- | ---------- | -------- | ----- | -------- |
| C    | 0.30     | 1.08  | 1.97       | 102      | 23    | 340      |
| Rust | 0.28     | 1.00  | 1.70       | 102      | 22    | 331      |
| Go   | 0.31     | 1.10  | 2.46       | 103      | 37    | 334      |
| Faun | 0.30     | 1.09  | 2.16       | 100      | 13    | 332      |

Compiling, and the binary:

|      | Time (ms) | CPU (ms) | Instr. (M) | Mem. (MB) | Binary (kB) |
| ---- | --------- | -------- | ---------- | --------- | ----------- |
| C    | 50        | 50       | 326        | 10.7      | 14          |
| Rust | 156       | 157      | 702        | 44.7      | 398         |
| Go   | 68        | 125      | 597        | 38.9      | 1,675       |
| Faun | 20        | 21       | 135        | 11.5      | 10          |

### everyday/sudoku, 10,000

Running, and the source:

|      | Time (s) | Times | Instr. (G) | RSS (MB) | Lines | Gzip (B) |
| ---- | -------- | ----- | ---------- | -------- | ----- | -------- |
| C    | 0.42     | 1.00  | 3.54       | 2.38     | 28    | 391      |
| Rust | 0.44     | 1.06  | 6.58       | 2.46     | 36    | 436      |
| Go   | 0.50     | 1.21  | 11.13      | 3.57     | 48    | 434      |
| Faun | 0.73     | 1.75  | 16.04      | 2.10     | 34    | 535      |

Compiling, and the binary:

|      | Time (ms) | CPU (ms) | Instr. (M) | Mem. (MB) | Binary (kB) |
| ---- | --------- | -------- | ---------- | --------- | ----------- |
| C    | 63        | 63       | 551        | 10.9      | 14.5        |
| Rust | 171       | 172      | 970        | 45.0      | 406.4       |
| Go   | 71        | 136      | 635        | 42.5      | 1,671.3     |
| Faun | 25        | 25       | 192        | 12.0      | 9.6         |

### everyday/game-of-life, 20,000

Running, and the source:

|      | Time (s) | Times | Instr. (G) | RSS (kB) | Lines | Gzip (B) |
| ---- | -------- | ----- | ---------- | -------- | ----- | -------- |
| C    | 0.26     | 1.00  | 2.40       | 2,241    | 62    | 785      |
| Rust | 0.81     | 3.09  | 9.47       | 2,470    | 56    | 704      |
| Go   | 1.35     | 5.16  | 25.24      | 7,647    | 73    | 633      |
| Faun | 1.33     | 5.11  | 27.01      | 94       | 28    | 512      |

Compiling, and the binary:

|      | Time (ms) | CPU (ms) | Instr. (G) | Mem. (MB) | Binary (kB) |
| ---- | --------- | -------- | ---------- | --------- | ----------- |
| C    | 75        | 75       | 0.56       | 10.8      | 14          |
| Rust | 223       | 382      | 2.01       | 52.8      | 415         |
| Go   | 74        | 144      | 0.66       | 42.6      | 1,675       |
| Faun | 27        | 27       | 0.21       | 12.9      | 15          |

## Benchmarks game

[Benchmarks game](suites/benchmarks-game), as its README says. Measured 2026-12-15. Each language's figures as a multiple of C's on each program:

Time:

|                | C    | Rust | Go   | Faun |
| -------------- | ---- | ---- | ---- | ---- |
| binary-trees   | 1.00 | 0.34 | 1.97 | 0.02 |
| k-nucleotide   | 1.00 | 6.13 | 4.79 | 2.63 |
| fannkuch-redux | 1.00 | 0.97 | 0.95 | 1.41 |
| n-body         | 1.00 | 1.06 | 1.45 | 1.21 |
| spectral-norm  | 1.00 | 1.38 | 4.32 | 2.01 |
| fasta          | 1.00 | 0.58 | 0.96 | 0.38 |
| mandelbrot     | 1.00 | 0.32 | 1.05 | 0.45 |
| pidigits       | 1.00 | 0.99 | 2.05 | 1.77 |
| mean           | 1.00 | 0.93 | 1.81 | 0.70 |

Instructions:

|                | C    | Rust | Go   | Faun |
| -------------- | ---- | ---- | ---- | ---- |
| binary-trees   | 1.00 | 0.42 | 2.53 | 0.01 |
| k-nucleotide   | 1.00 | 5.62 | 5.25 | 2.33 |
| fannkuch-redux | 1.00 | 1.00 | 1.33 | 2.71 |
| n-body         | 1.00 | 0.88 | 1.37 | 1.80 |
| spectral-norm  | 1.00 | 1.86 | 2.52 | 2.74 |
| fasta          | 1.00 | 0.29 | 1.46 | 0.40 |
| mandelbrot     | 1.00 | 0.76 | 1.24 | 0.82 |
| pidigits       | 1.00 | 1.08 | 2.13 | 2.21 |
| mean           | 1.00 | 0.99 | 1.98 | 0.81 |

Memory:

|                | C    | Rust | Go   | Faun  |
| -------------- | ---- | ---- | ---- | ----- |
| binary-trees   | 1.00 | 0.50 | 1.07 | 0.43  |
| k-nucleotide   | 1.00 | 2.44 | 3.50 | 12.11 |
| fannkuch-redux | 1.00 | 1.06 | 1.03 | 0.03  |
| n-body         | 1.00 | 1.07 | 1.03 | 0.03  |
| spectral-norm  | 1.00 | 1.06 | 1.38 | 0.15  |
| fasta          | 1.00 | 1.12 | 3.46 | 0.03  |
| mandelbrot     | 1.00 | 1.91 | 1.03 | 0.03  |
| pidigits       | 1.00 | 1.04 | 2.83 | 0.17  |
| mean           | 1.00 | 1.16 | 1.65 | 0.13  |

### benchmarks-game/binary-trees, 21

Running, and the source:

|      | Time (ms) | Times | Instr. (G) | RSS (MB) | Lines | Gzip (B) |
| ---- | --------- | ----- | ---------- | -------- | ----- | -------- |
| C    | 6,760     | 47.19 | 117.7      | 271      | 90    | 650      |
| Rust | 2,306     | 16.09 | 49.4       | 136      | 68    | 707      |
| Go   | 13,350    | 93.19 | 297.7      | 289      | 46    | 478      |
| Faun | 143       | 1.00  | 1.0        | 118      | 28    | 477      |

Compiling, and the binary:

|      | Time (ms) | CPU (ms) | Instr. (M) | Mem. (MB) | Binary (kB) |
| ---- | --------- | -------- | ---------- | --------- | ----------- |
| C    | 161       | 161      | 1,986      | 20.7      | 19          |
| Rust | 338       | 406      | 2,054      | 56.6      | 406         |
| Go   | 72        | 130      | 605        | 42.1      | 1,688       |
| Faun | 25        | 25       | 179        | 12.2      | 15          |

### benchmarks-game/k-nucleotide, 2,500,000

Running, and the source:

|      | Time (s) | Times | Instr. (G) | RSS (MB) | Lines | Gzip (B) |
| ---- | -------- | ----- | ---------- | -------- | ----- | -------- |
| C    | 0.31     | 1.00  | 6.37       | 19       | 135   | 1,484    |
| Rust | 1.90     | 6.13  | 35.77      | 45       | 117   | 948      |
| Go   | 1.48     | 4.79  | 33.45      | 65       | 84    | 734      |
| Faun | 0.82     | 2.63  | 14.81      | 225      | 58    | 834      |

Compiling, and the binary:

|      | Time (ms) | CPU (ms) | Instr. (G) | Mem. (MB) | Binary (kB) |
| ---- | --------- | -------- | ---------- | --------- | ----------- |
| C    | 184       | 182      | 1.64       | 15.5      | 19          |
| Rust | 282       | 640      | 3.91       | 61.6      | 468         |
| Go   | 75        | 145      | 0.66       | 43.4      | 1,659       |
| Faun | 62        | 62       | 0.60       | 20.9      | 28          |

### benchmarks-game/fannkuch-redux, 11

Running, and the source:

|      | Time (s) | Times | Instr. (G) | RSS (kB) | Lines | Gzip (B) |
| ---- | -------- | ----- | ---------- | -------- | ----- | -------- |
| C    | 1.79     | 1.06  | 16.3       | 2,302    | 62    | 504      |
| Rust | 1.74     | 1.03  | 16.3       | 2,437    | 114   | 1,008    |
| Go   | 1.69     | 1.00  | 21.7       | 2,367    | 79    | 486      |
| Faun | 2.51     | 1.49  | 44.1       | 66       | 35    | 654      |

Compiling, and the binary:

|      | Time (ms) | CPU (ms) | Instr. (G) | Mem. (MB) | Binary (kB) |
| ---- | --------- | -------- | ---------- | --------- | ----------- |
| C    | 69        | 69       | 0.48       | 10.5      | 14          |
| Rust | 333       | 334      | 3.55       | 45.7      | 406         |
| Go   | 59        | 109      | 0.62       | 42.4      | 1,688       |
| Faun | 29        | 29       | 0.22       | 13.3      | 19          |

### benchmarks-game/n-body, 50,000,000

Running, and the source:

|      | Time (s) | Times | Instr. (G) | RSS (kB) | Lines | Gzip (B) |
| ---- | -------- | ----- | ---------- | -------- | ----- | -------- |
| C    | 1.68     | 1.00  | 27.5       | 2,302    | 123   | 1,166    |
| Rust | 1.77     | 1.06  | 24.2       | 2,458    | 144   | 1,464    |
| Go   | 2.42     | 1.45  | 37.8       | 2,363    | 129   | 1,305    |
| Faun | 2.02     | 1.21  | 49.5       | 61       | 85    | 1,391    |

Compiling, and the binary:

|      | Time (ms) | CPU (ms) | Instr. (G) | Mem. (MB) | Binary (kB) |
| ---- | --------- | -------- | ---------- | --------- | ----------- |
| C    | 96        | 95       | 0.76       | 14.9      | 15          |
| Rust | 164       | 165      | 0.83       | 45.3      | 427         |
| Go   | 73        | 136      | 0.63       | 42.6      | 1,688       |
| Faun | 52        | 51       | 0.51       | 16.8      | 15          |

### benchmarks-game/spectral-norm, 5,500

Running, and the source:

|      | Time (s) | Times | Instr. (G) | RSS (MB) | Lines | Gzip (B) |
| ---- | -------- | ----- | ---------- | -------- | ----- | -------- |
| C    | 0.62     | 1.00  | 11.0       | 2.43     | 40    | 378      |
| Rust | 0.85     | 1.38  | 20.6       | 2.59     | 57    | 742      |
| Go   | 2.66     | 4.32  | 27.8       | 3.36     | 54    | 419      |
| Faun | 1.24     | 2.01  | 30.3       | 0.38     | 31    | 442      |

Compiling, and the binary:

|      | Time (ms) | CPU (ms) | Instr. (G) | Mem. (MB) | Binary (kB) |
| ---- | --------- | -------- | ---------- | --------- | ----------- |
| C    | 126       | 125      | 1.07       | 17.0      | 19          |
| Rust | 192       | 193      | 0.94       | 46.3      | 427         |
| Go   | 71        | 134      | 0.62       | 41.8      | 1,688       |
| Faun | 48        | 48       | 0.46       | 18.3      | 16          |

### benchmarks-game/fasta, 2,500,000

Running, and the source:

|      | Time (ms) | Times | Instr. (G) | RSS (kB) | Lines | Gzip (B) |
| ---- | --------- | ----- | ---------- | -------- | ----- | -------- |
| C    | 371       | 2.63  | 2.85       | 2,171    | 83    | 823      |
| Rust | 214       | 1.52  | 0.82       | 2,433    | 129   | 1,199    |
| Go   | 357       | 2.53  | 4.17       | 7,516    | 93    | 868      |
| Faun | 141       | 1.00  | 1.15       | 61       | 48    | 985      |

Compiling, and the binary:

|      | Time (ms) | CPU (ms) | Instr. (M) | Mem. (MB) | Binary (kB) |
| ---- | --------- | -------- | ---------- | --------- | ----------- |
| C    | 62        | 62       | 395        | 11.2      | 14.5        |
| Rust | 198       | 199      | 959        | 47.0      | 398.1       |
| Go   | 74        | 142      | 663        | 42.4      | 1,691.8     |
| Faun | 22        | 22       | 152        | 11.7      | 9.4         |

### benchmarks-game/mandelbrot, 4,000

Running, and the source:

|      | Time (ms) | Times | Instr. (G) | RSS (kB) | Lines | Gzip (B) |
| ---- | --------- | ----- | ---------- | -------- | ----- | -------- |
| C    | 594       | 3.09  | 6.30       | 2,302    | 43    | 398      |
| Rust | 193       | 1.00  | 4.75       | 4,387    | 91    | 809      |
| Go   | 624       | 3.24  | 7.78       | 2,372    | 53    | 487      |
| Faun | 267       | 1.39  | 5.19       | 61       | 46    | 673      |

Compiling, and the binary:

|      | Time (ms) | CPU (ms) | Instr. (G) | Mem. (MB) | Binary (kB) |
| ---- | --------- | -------- | ---------- | --------- | ----------- |
| C    | 52        | 52       | 0.34       | 10.4      | 14          |
| Rust | 236       | 316      | 1.85       | 50.7      | 406         |
| Go   | 74        | 139      | 0.64       | 43.5      | 1,692       |
| Faun | 42        | 42       | 0.40       | 15.4      | 15          |

### benchmarks-game/pidigits, 4,000

Running, and the source:

|      | Time (ms) | Times | Instr. (G) | RSS (MB) | Lines | Gzip (B) |
| ---- | --------- | ----- | ---------- | -------- | ----- | -------- |
| C    | 64        | 1.01  | 0.85       | 3.07     | 47    | 464      |
| Rust | 63        | 1.00  | 0.92       | 3.20     | 87    | 779      |
| Go   | 131       | 2.08  | 1.82       | 8.69     | 86    | 683      |
| Faun | 113       | 1.79  | 1.89       | 0.51     | 38    | 649      |

Compiling, and the binary:

|      | Time (ms) | CPU (ms) | Instr. (G) | Mem. (MB) | Binary (kB) |
| ---- | --------- | -------- | ---------- | --------- | ----------- |
| C    | 62        | 62       | 0.42       | 11        | 15          |
| Rust | 2,136     | 4,967    | 39.60      | 350       | 398         |
| Go   | 64        | 121      | 0.68       | 44        | 1,745       |
| Faun | 27        | 27       | 0.22       | 14        | 21          |

## Plain vs expert

[Plain vs expert](suites/plain-vs-expert), as its README says. Measured 2026-12-15. Each language's figures as a multiple of C's on each program:

Time:

|           | C    | C (expert) | Rust | Rust (expert) | Goose | Faun |
| --------- | ---- | ---------- | ---- | ------------- | ----- | ---- |
| sum       | 1.00 | 1.00       | 0.85 | -             | 0.78  | 0.90 |
| push      | 1.00 | 1.00       | 0.99 | -             | 1.00  | 0.81 |
| strlist   | 1.00 | 0.60       | 1.09 | 0.71          | 0.66  | 0.76 |
| records   | 1.00 | 0.62       | 0.76 | -             | 0.46  | 0.83 |
| tree      | 1.00 | 0.54       | 1.12 | 0.59          | 0.52  | 1.60 |
| interp    | 1.00 | 0.51       | 1.20 | 0.47          | 0.40  | 0.82 |
| graph     | 1.00 | 0.38       | 1.05 | 0.42          | 1.66  | 1.62 |
| words     | 1.00 | 0.88       | 1.06 | 0.88          | 0.64  | 1.44 |
| particles | 1.00 | -          | 0.85 | -             | 1.17  | 1.26 |
| sexp      | 1.00 | 0.49       | 0.80 | 0.51          | 0.44  | 0.96 |
| scene     | 1.00 | 0.49       | 0.82 | 0.42          | 0.49  | 2.83 |
| calc      | 1.00 | 0.76       | 1.21 | 0.70          | 0.87  | 1.11 |
| bintrees  | 1.00 | 0.21       | 1.31 | 0.27          | 0.16  | 0.02 |
| respond   | 1.00 | 0.61       | 0.95 | 0.53          | 0.43  | 0.70 |
| blur      | 1.00 | 1.00       | 1.30 | 1.00          | 1.06  | 4.38 |
| mean      | 1.00 | 0.60       | 1.01 | 0.56          | 0.63  | 0.93 |

Instructions:

|           | C    | C (expert) | Rust | Rust (expert) | Goose | Faun |
| --------- | ---- | ---------- | ---- | ------------- | ----- | ---- |
| sum       | 1.00 | 1.00       | 1.02 | -             | 0.96  | 1.62 |
| push      | 1.00 | 0.97       | 1.14 | -             | 1.03  | 1.31 |
| strlist   | 1.00 | 0.59       | 1.30 | 0.84          | 0.54  | 0.84 |
| records   | 1.00 | 0.48       | 0.48 | -             | 0.23  | 0.53 |
| tree      | 1.00 | 0.39       | 1.04 | 0.51          | 0.33  | 0.50 |
| interp    | 1.00 | 0.53       | 1.09 | 0.64          | 0.47  | 0.40 |
| graph     | 1.00 | 0.37       | 1.16 | 0.59          | 0.46  | 1.38 |
| words     | 1.00 | 0.65       | 1.21 | 0.84          | 0.46  | 1.84 |
| particles | 1.00 | -          | 0.84 | -             | 1.20  | 1.39 |
| sexp      | 1.00 | 0.47       | 1.09 | 0.53          | 0.57  | 1.10 |
| scene     | 1.00 | 0.75       | 0.95 | 0.65          | 0.79  | 2.33 |
| calc      | 1.00 | 0.58       | 1.10 | 0.58          | 0.51  | 1.19 |
| bintrees  | 1.00 | 0.17       | 1.15 | 0.22          | 0.14  | 0.01 |
| respond   | 1.00 | 0.61       | 0.74 | 0.38          | 0.29  | 0.65 |
| blur      | 1.00 | 0.97       | 1.28 | 1.01          | 0.97  | 8.41 |
| mean      | 1.00 | 0.56       | 1.01 | 0.57          | 0.51  | 0.84 |

Memory:

|           | C    | C (expert) | Rust | Rust (expert) | Goose | Faun |
| --------- | ---- | ---------- | ---- | ------------- | ----- | ---- |
| sum       | 1.00 | 1.00       | 1.00 | -             | 1.01  | 0.48 |
| push      | 1.00 | 1.00       | 1.00 | -             | 1.00  | 0.49 |
| strlist   | 1.00 | 0.31       | 1.00 | 0.43          | 0.42  | 0.53 |
| records   | 1.00 | 0.62       | 0.77 | -             | 0.19  | 1.09 |
| tree      | 1.00 | 0.39       | 1.00 | 0.39          | 0.40  | 0.49 |
| interp    | 1.00 | 0.38       | 1.00 | 0.39          | 0.23  | 0.36 |
| graph     | 1.00 | 1.08       | 1.00 | 1.09          | 0.79  | 1.59 |
| words     | 1.00 | 1.25       | 1.03 | 1.25          | 0.79  | 0.48 |
| particles | 1.00 | -          | 1.01 | -             | 1.02  | 0.92 |
| sexp      | 1.00 | 0.37       | 0.81 | 0.37          | 0.21  | 0.71 |
| scene     | 1.00 | 0.76       | 1.02 | 0.76          | 0.75  | 1.35 |
| calc      | 1.00 | 1.00       | 1.05 | 1.05          | 1.05  | 0.05 |
| bintrees  | 1.00 | 0.39       | 1.00 | 0.40          | 0.40  | 0.36 |
| respond   | 1.00 | 1.00       | 1.06 | 1.05          | 1.04  | 0.05 |
| blur      | 1.00 | 0.99       | 1.01 | 1.01          | 1.01  | 0.94 |
| mean      | 1.00 | 0.68       | 0.98 | 0.66          | 0.59  | 0.48 |

### plain-vs-expert/sum, 16,000,000

Running, and the source:

|            | Time (ms) | Times | Instr. (G) | RSS (MB) | Lines | Gzip (B) |
| ---------- | --------- | ----- | ---------- | -------- | ----- | -------- |
| C          | 69.6      | 1.28  | 0.75       | 66.0     | 32    | 420      |
| C (expert) | 69.2      | 1.27  | 0.75       | 65.8     | 34    | 437      |
| Rust       | 58.8      | 1.08  | 0.77       | 66.0     | 32    | 335      |
| Goose      | 54.6      | 1.00  | 0.72       | 66.4     | 17    | 201      |
| Faun       | 62.4      | 1.14  | 1.22       | 32.0     | 13    | 304      |

Compiling, and the binary:

|            | Time (ms) | CPU (ms) | Instr. (M) | Mem. (MB) | Binary (kB) |
| ---------- | --------- | -------- | ---------- | --------- | ----------- |
| C          | 56        | 56       | 371        | 10.3      | 14.5        |
| C (expert) | 57        | 57       | 367        | 10.5      | 14.5        |
| Rust       | 170       | 171      | 829        | 45.0      | 402.2       |
| Goose      | 165       | 165      | 1,372      | 25.3      | 14.7        |
| Faun       | 22        | 22       | 153        | 11.3      | 8.7         |

### plain-vs-expert/push, 16,000,000

Running, and the source:

|            | Time (ms) | Times | Instr. (G) | RSS (MB) | Lines | Gzip (B) |
| ---------- | --------- | ----- | ---------- | -------- | ----- | -------- |
| C          | 63.4      | 1.24  | 0.61       | 132      | 47    | 584      |
| C (expert) | 63.6      | 1.24  | 0.60       | 132      | 49    | 601      |
| Rust       | 62.9      | 1.23  | 0.70       | 132      | 45    | 428      |
| Goose      | 63.3      | 1.24  | 0.63       | 132      | 22    | 277      |
| Faun       | 51.2      | 1.00  | 0.81       | 65       | 21    | 348      |

Compiling, and the binary:

|            | Time (ms) | CPU (ms) | Instr. (M) | Mem. (MB) | Binary (kB) |
| ---------- | --------- | -------- | ---------- | --------- | ----------- |
| C          | 61        | 61       | 425        | 10.8      | 14          |
| C (expert) | 60        | 60       | 421        | 11.0      | 14          |
| Rust       | 158       | 159      | 750        | 44.3      | 402         |
| Goose      | 170       | 170      | 1,444      | 25.9      | 19          |
| Faun       | 22        | 22       | 155        | 11.7      | 11          |

### plain-vs-expert/strlist, 2,000,000

Running, and the source:

|               | Time (ms) | Times | Instr. (G) | RSS (MB) | Lines | Gzip (B) |
| ------------- | --------- | ----- | ---------- | -------- | ----- | -------- |
| C             | 128       | 1.67  | 1.52       | 139      | 65    | 763      |
| C (expert)    | 77        | 1.00  | 0.89       | 43       | 68    | 753      |
| Rust          | 140       | 1.82  | 1.98       | 139      | 38    | 430      |
| Rust (expert) | 91        | 1.19  | 1.27       | 59       | 38    | 420      |
| Goose         | 84        | 1.10  | 0.82       | 58       | 25    | 294      |
| Faun          | 97        | 1.27  | 1.27       | 73       | 28    | 462      |

Compiling, and the binary:

|               | Time (ms) | CPU (ms) | Instr. (M) | Mem. (MB) | Binary (kB) |
| ------------- | --------- | -------- | ---------- | --------- | ----------- |
| C             | 70        | 69       | 502        | 10.9      | 14          |
| C (expert)    | 70        | 70       | 498        | 10.9      | 14          |
| Rust          | 209       | 210      | 1,066      | 46.1      | 406         |
| Rust (expert) | 197       | 198      | 992        | 45.9      | 406         |
| Goose         | 187       | 187      | 1,693      | 26.8      | 19          |
| Faun          | 24        | 24       | 174        | 12.0      | 12          |

### plain-vs-expert/records, 4,000,000

Running, and the source:

|            | Time (ms) | Times | Instr. (G) | RSS (MB) | Lines | Gzip (B) |
| ---------- | --------- | ----- | ---------- | -------- | ----- | -------- |
| C          | 243       | 2.16  | 2.67       | 210      | 104   | 1,204    |
| C (expert) | 150       | 1.33  | 1.27       | 130      | 95    | 1,083    |
| Rust       | 184       | 1.64  | 1.28       | 162      | 71    | 642      |
| Goose      | 113       | 1.00  | 0.60       | 39       | 52    | 500      |
| Faun       | 203       | 1.80  | 1.40       | 229      | 39    | 596      |

Compiling, and the binary:

|            | Time (ms) | CPU (ms) | Instr. (G) | Mem. (MB) | Binary (kB) |
| ---------- | --------- | -------- | ---------- | --------- | ----------- |
| C          | 73        | 73       | 0.51       | 10.8      | 15          |
| C (expert) | 70        | 69       | 0.49       | 10.7      | 14          |
| Rust       | 177       | 178      | 0.89       | 45.3      | 406         |
| Goose      | 196       | 195      | 1.82       | 27.1      | 19          |
| Faun       | 27        | 27       | 0.21       | 13.2      | 17          |

### plain-vs-expert/tree, 20

Running, and the source:

|               | Time (ms) | Times | Instr. (G) | RSS (MB) | Lines | Gzip (B) |
| ------------- | --------- | ----- | ---------- | -------- | ----- | -------- |
| C             | 56.7      | 1.91  | 1.08       | 69.4     | 41    | 570      |
| C (expert)    | 30.4      | 1.02  | 0.42       | 27.0     | 49    | 648      |
| Rust          | 63.3      | 2.13  | 1.13       | 69.5     | 52    | 493      |
| Rust (expert) | 33.4      | 1.13  | 0.55       | 27.2     | 61    | 569      |
| Goose         | 29.7      | 1.00  | 0.35       | 27.6     | 28    | 384      |
| Faun          | 90.7      | 3.06  | 0.54       | 33.9     | 20    | 413      |

Compiling, and the binary:

|               | Time (ms) | CPU (ms) | Instr. (M) | Mem. (MB) | Binary (kB) |
| ------------- | --------- | -------- | ---------- | --------- | ----------- |
| C             | 97        | 96       | 919        | 12.4      | 19          |
| C (expert)    | 74        | 74       | 550        | 10.8      | 14          |
| Rust          | 147       | 148      | 652        | 43.7      | 402         |
| Rust (expert) | 155       | 156      | 707        | 45.0      | 402         |
| Goose         | 186       | 186      | 1,620      | 26.1      | 19          |
| Faun          | 22        | 22       | 149        | 11.6      | 11          |

### plain-vs-expert/interp, 24

Running, and the source:

|               | Time (ms) | Times | Instr. (G) | RSS (MB) | Lines | Gzip (B) |
| ------------- | --------- | ----- | ---------- | -------- | ----- | -------- |
| C             | 136       | 2.48  | 1.77       | 102      | 61    | 902      |
| C (expert)    | 69        | 1.26  | 0.94       | 39       | 59    | 746      |
| Rust          | 163       | 2.98  | 1.93       | 102      | 58    | 582      |
| Rust (expert) | 64        | 1.17  | 1.14       | 39       | 61    | 632      |
| Goose         | 55        | 1.00  | 0.84       | 24       | 35    | 467      |
| Faun          | 111       | 2.03  | 0.71       | 36       | 35    | 545      |

Compiling, and the binary:

|               | Time (ms) | CPU (ms) | Instr. (M) | Mem. (MB) | Binary (kB) |
| ------------- | --------- | -------- | ---------- | --------- | ----------- |
| C             | 65        | 65       | 413        | 11.0      | 15          |
| C (expert)    | 73        | 73       | 572        | 10.7      | 14          |
| Rust          | 148       | 148      | 701        | 43.5      | 402         |
| Rust (expert) | 154       | 156      | 724        | 44.1      | 402         |
| Goose         | 198       | 197      | 1,772      | 27.5      | 19          |
| Faun          | 21        | 21       | 147        | 12.1      | 11          |

### plain-vs-expert/graph, 500,000

Running, and the source:

|               | Time (ms) | Times | Instr. (G) | RSS (MB) | Lines | Gzip (B) |
| ------------- | --------- | ----- | ---------- | -------- | ----- | -------- |
| C             | 252       | 2.65  | 0.78       | 53.5     | 61    | 723      |
| C (expert)    | 95        | 1.00  | 0.29       | 57.9     | 63    | 774      |
| Rust          | 264       | 2.77  | 0.90       | 53.7     | 57    | 582      |
| Rust (expert) | 107       | 1.12  | 0.46       | 58.1     | 72    | 679      |
| Goose         | 418       | 4.39  | 0.36       | 42.4     | 58    | 578      |
| Faun          | 409       | 4.29  | 1.08       | 85.2     | 31    | 657      |

Compiling, and the binary:

|               | Time (ms) | CPU (ms) | Instr. (G) | Mem. (MB) | Binary (kB) |
| ------------- | --------- | -------- | ---------- | --------- | ----------- |
| C             | 61        | 61       | 0.42       | 10.6      | 14          |
| C (expert)    | 68        | 68       | 0.52       | 10.7      | 14          |
| Rust          | 201       | 202      | 1.04       | 47.3      | 406         |
| Rust (expert) | 198       | 199      | 1.08       | 46.2      | 406         |
| Goose         | 180       | 179      | 1.63       | 26.8      | 19          |
| Faun          | 27        | 27       | 0.21       | 13.1      | 15          |

### plain-vs-expert/words, 4,000,000

Running, and the source:

|               | Time (ms) | Times | Instr. (G) | RSS (MB) | Lines | Gzip (B) |
| ------------- | --------- | ----- | ---------- | -------- | ----- | -------- |
| C             | 276       | 1.56  | 2.11       | 142      | 103   | 1,162    |
| C (expert)    | 243       | 1.37  | 1.36       | 177      | 104   | 1,225    |
| Rust          | 291       | 1.65  | 2.56       | 146      | 51    | 598      |
| Rust (expert) | 243       | 1.38  | 1.77       | 177      | 82    | 816      |
| Goose         | 177       | 1.00  | 0.98       | 111      | 36    | 422      |
| Faun          | 399       | 2.26  | 3.87       | 68       | 28    | 523      |

Compiling, and the binary:

|               | Time (ms) | CPU (ms) | Instr. (G) | Mem. (MB) | Binary (kB) |
| ------------- | --------- | -------- | ---------- | --------- | ----------- |
| C             | 145       | 144      | 1.30       | 15.8      | 19          |
| C (expert)    | 89        | 89       | 0.69       | 11.5      | 14          |
| Rust          | 218       | 362      | 1.96       | 53.1      | 410         |
| Rust (expert) | 240       | 241      | 1.25       | 47.6      | 406         |
| Goose         | 274       | 273      | 3.05       | 35.0      | 27          |
| Faun          | 29        | 29       | 0.31       | 15.2      | 23          |

### plain-vs-expert/particles, 1,000,000

Running, and the source:

|       | Time (ms) | Times | Instr. (G) | RSS (MB) | Lines | Gzip (B) |
| ----- | --------- | ----- | ---------- | -------- | ----- | -------- |
| C     | 177       | 1.18  | 4.18       | 25.9     | 49    | 657      |
| Rust  | 151       | 1.00  | 3.50       | 26.1     | 77    | 641      |
| Goose | 208       | 1.38  | 5.01       | 26.4     | 37    | 414      |
| Faun  | 223       | 1.48  | 5.81       | 23.9     | 43    | 688      |

Compiling, and the binary:

|       | Time (ms) | CPU (ms) | Instr. (G) | Mem. (MB) | Binary (kB) |
| ----- | --------- | -------- | ---------- | --------- | ----------- |
| C     | 59        | 59       | 0.41       | 11.3      | 14          |
| Rust  | 161       | 162      | 0.76       | 45.7      | 402         |
| Goose | 182       | 181      | 1.59       | 26.9      | 19          |
| Faun  | 45        | 45       | 0.44       | 16.0      | 15          |

### plain-vs-expert/sexp, 100,000

Running, and the source:

|               | Time (s) | Times | Instr. (G) | RSS (MB) | Lines | Gzip (B) |
| ------------- | -------- | ----- | ---------- | -------- | ----- | -------- |
| C             | 0.90     | 2.26  | 6.14       | 625      | 142   | 1,451    |
| C (expert)    | 0.44     | 1.11  | 2.88       | 233      | 132   | 1,451    |
| Rust          | 0.72     | 1.82  | 6.70       | 504      | 169   | 1,326    |
| Rust (expert) | 0.46     | 1.15  | 3.22       | 233      | 162   | 1,347    |
| Goose         | 0.40     | 1.00  | 3.48       | 131      | 98    | 1,046    |
| Faun          | 0.86     | 2.17  | 6.75       | 444      | 63    | 993      |

Compiling, and the binary:

|               | Time (ms) | CPU (ms) | Instr. (G) | Mem. (MB) | Binary (kB) |
| ------------- | --------- | -------- | ---------- | --------- | ----------- |
| C             | 160       | 160      | 1.67       | 16.6      | 23          |
| C (expert)    | 149       | 148      | 1.47       | 15.6      | 19          |
| Rust          | 220       | 221      | 1.13       | 46.7      | 406         |
| Rust (expert) | 208       | 208      | 1.07       | 46.4      | 406         |
| Goose         | 270       | 269      | 2.73       | 31.6      | 27          |
| Faun          | 25        | 25       | 0.24       | 14.1      | 17          |

### plain-vs-expert/scene, 14

Running, and the source:

|               | Time (ms) | Times | Instr. (G) | RSS (MB) | Lines | Gzip (B) |
| ------------- | --------- | ----- | ---------- | -------- | ----- | -------- |
| C             | 120       | 2.39  | 1.08       | 43.0     | 107   | 1,322    |
| C (expert)    | 59        | 1.18  | 0.81       | 32.5     | 109   | 1,295    |
| Rust          | 99        | 1.97  | 1.02       | 44.0     | 140   | 1,138    |
| Rust (expert) | 50        | 1.00  | 0.70       | 32.7     | 138   | 1,169    |
| Goose         | 59        | 1.18  | 0.85       | 32.2     | 70    | 897      |
| Faun          | 340       | 6.77  | 2.51       | 58.1     | 78    | 1,213    |

Compiling, and the binary:

|               | Time (ms) | CPU (ms) | Instr. (G) | Mem. (MB) | Binary (kB) |
| ------------- | --------- | -------- | ---------- | --------- | ----------- |
| C             | 153       | 152      | 1.59       | 14.0      | 19          |
| C (expert)    | 115       | 115      | 1.02       | 12.8      | 19          |
| Rust          | 191       | 191      | 0.95       | 46.6      | 406         |
| Rust (expert) | 182       | 182      | 0.89       | 47.1      | 406         |
| Goose         | 233       | 232      | 2.40       | 29.9      | 23          |
| Faun          | 46        | 46       | 0.48       | 16.5      | 28          |

### plain-vs-expert/calc, 400,000

Running, and the source:

|               | Time (ms) | Times | Instr. (G) | RSS (kB) | Lines | Gzip (B) |
| ------------- | --------- | ----- | ---------- | -------- | ----- | -------- |
| C             | 168       | 1.43  | 2.16       | 2,314    | 213   | 1,727    |
| C (expert)    | 129       | 1.09  | 1.25       | 2,306    | 206   | 1,721    |
| Rust          | 203       | 1.73  | 2.38       | 2,441    | 226   | 1,567    |
| Rust (expert) | 118       | 1.00  | 1.24       | 2,441    | 237   | 1,652    |
| Goose         | 146       | 1.24  | 1.10       | 2,425    | 152   | 1,321    |
| Faun          | 187       | 1.59  | 2.57       | 127      | 135   | 1,599    |

Compiling, and the binary:

|               | Time (ms) | CPU (ms) | Instr. (G) | Mem. (MB) | Binary (kB) |
| ------------- | --------- | -------- | ---------- | --------- | ----------- |
| C             | 164       | 164      | 1.63       | 15.5      | 23          |
| C (expert)    | 128       | 128      | 0.97       | 12.1      | 19          |
| Rust          | 212       | 213      | 1.10       | 46.8      | 406         |
| Rust (expert) | 213       | 214      | 1.08       | 47.3      | 406         |
| Goose         | 245       | 244      | 2.33       | 30.1      | 27          |
| Faun          | 34        | 34       | 0.27       | 13.7      | 17          |

### plain-vs-expert/bintrees, 19

Running, and the source:

|               | Time (ms) | Times | Instr. (M) | RSS (MB) | Lines | Gzip (B) |
| ------------- | --------- | ----- | ---------- | -------- | ----- | -------- |
| C             | 839       | 45.82 | 28,933     | 69.4     | 47    | 506      |
| C (expert)    | 173       | 9.44  | 4,784      | 27.3     | 54    | 673      |
| Rust          | 1,097     | 59.95 | 33,170     | 69.5     | 47    | 446      |
| Rust (expert) | 223       | 12.16 | 6,298      | 27.5     | 52    | 530      |
| Goose         | 137       | 7.51  | 4,092      | 27.6     | 37    | 411      |
| Faun          | 18        | 1.00  | 182        | 25.2     | 25    | 401      |

Compiling, and the binary:

|               | Time (ms) | CPU (ms) | Instr. (M) | Mem. (MB) | Binary (kB) |
| ------------- | --------- | -------- | ---------- | --------- | ----------- |
| C             | 138       | 138      | 1,565      | 16.0      | 19          |
| C (expert)    | 107       | 107      | 973        | 13.6      | 19          |
| Rust          | 148       | 150      | 671        | 44.1      | 402         |
| Rust (expert) | 157       | 159      | 724        | 44.4      | 402         |
| Goose         | 194       | 193      | 1,802      | 26.7      | 19          |
| Faun          | 22        | 23       | 158        | 11.9      | 14          |

### plain-vs-expert/respond, 400,000

Running, and the source:

|               | Time (ms) | Times | Instr. (G) | RSS (kB) | Lines | Gzip (B) |
| ------------- | --------- | ----- | ---------- | -------- | ----- | -------- |
| C             | 264       | 2.33  | 6.24       | 2,314    | 145   | 1,500    |
| C (expert)    | 161       | 1.42  | 3.78       | 2,306    | 114   | 1,160    |
| Rust          | 251       | 2.22  | 4.63       | 2,449    | 125   | 1,043    |
| Rust (expert) | 139       | 1.23  | 2.36       | 2,441    | 89    | 837      |
| Goose         | 113       | 1.00  | 1.82       | 2,417    | 100   | 983      |
| Faun          | 185       | 1.64  | 4.08       | 127      | 58    | 969      |

Compiling, and the binary:

|               | Time (ms) | CPU (ms) | Instr. (G) | Mem. (MB) | Binary (kB) |
| ------------- | --------- | -------- | ---------- | --------- | ----------- |
| C             | 133       | 132      | 1.22       | 15.7      | 19          |
| C (expert)    | 135       | 135      | 1.38       | 17.5      | 19          |
| Rust          | 238       | 239      | 1.33       | 46.8      | 406         |
| Rust (expert) | 207       | 208      | 1.25       | 45.2      | 406         |
| Goose         | 232       | 231      | 2.39       | 32.0      | 19          |
| Faun          | 35        | 35       | 0.31       | 14.5      | 18          |

### plain-vs-expert/blur, 4,096

Running, and the source:

|               | Time (ms) | Times | Instr. (G) | RSS (MB) | Lines | Gzip (B) |
| ------------- | --------- | ----- | ---------- | -------- | ----- | -------- |
| C             | 71        | 1.00  | 1.51       | 35.6     | 51    | 628      |
| C (expert)    | 71        | 1.01  | 1.46       | 35.4     | 44    | 577      |
| Rust          | 92        | 1.31  | 1.93       | 35.8     | 53    | 503      |
| Rust (expert) | 70        | 1.00  | 1.52       | 35.8     | 56    | 581      |
| Goose         | 75        | 1.07  | 1.46       | 36.0     | 32    | 344      |
| Faun          | 309       | 4.40  | 12.69      | 33.6     | 37    | 616      |

Compiling, and the binary:

|               | Time (ms) | CPU (ms) | Instr. (M) | Mem. (MB) | Binary (kB) |
| ------------- | --------- | -------- | ---------- | --------- | ----------- |
| C             | 90        | 90       | 770        | 12.4      | 14.5        |
| C (expert)    | 94        | 94       | 857        | 12.3      | 14.5        |
| Rust          | 168       | 169      | 912        | 44.2      | 406.3       |
| Rust (expert) | 174       | 175      | 913        | 44.5      | 402.2       |
| Goose         | 209       | 209      | 2,312      | 32.5      | 18.8        |
| Faun          | 24        | 24       | 176        | 12.0      | 9.4         |

## Koka

[Koka](suites/koka), as its README says. Measured 2026-12-15. Each language's figures as a multiple of C's on each program:

Time:

|           | C    | Rust | Go   | Faun |
| --------- | ---- | ---- | ---- | ---- |
| rbtree    | 1.00 | 4.30 | 0.85 | 1.01 |
| rbtree-ck | 1.00 | 1.25 | 4.45 | 0.46 |
| deriv     | 1.00 | 1.69 | 4.34 | 1.26 |
| cfold     | 1.00 | 1.11 | 1.71 | 0.20 |
| nqueens   | 1.00 | 1.69 | 1.23 | 2.07 |
| msort     | 1.00 | 0.83 | 1.13 | 0.60 |
| qsort     | 1.00 | 0.99 | 0.83 | 0.54 |
| tmap      | 1.00 | 1.17 | 2.94 | 1.24 |
| mean      | 1.00 | 1.42 | 1.77 | 0.75 |

Instructions:

|           | C    | Rust  | Go   | Faun |
| --------- | ---- | ----- | ---- | ---- |
| rbtree    | 1.00 | 17.05 | 2.54 | 3.81 |
| rbtree-ck | 1.00 | 1.14  | 3.57 | 0.39 |
| deriv     | 1.00 | 1.42  | 2.93 | 0.93 |
| cfold     | 1.00 | 1.15  | 2.76 | 0.24 |
| nqueens   | 1.00 | 1.20  | 1.97 | 3.12 |
| msort     | 1.00 | 1.66  | 6.43 | 1.95 |
| qsort     | 1.00 | 1.56  | 3.38 | 2.03 |
| tmap      | 1.00 | 1.25  | 2.63 | 0.71 |
| mean      | 1.00 | 1.82  | 3.09 | 1.14 |

Memory:

|           | C    | Rust | Go   | Faun |
| --------- | ---- | ---- | ---- | ---- |
| rbtree    | 1.00 | 1.33 | 1.07 | 0.83 |
| rbtree-ck | 1.00 | 0.99 | 1.56 | 0.62 |
| deriv     | 1.00 | 0.87 | 1.22 | 0.39 |
| cfold     | 1.00 | 1.19 | 2.38 | 0.48 |
| nqueens   | 1.00 | 0.65 | 0.45 | 1.96 |
| msort     | 1.00 | 0.93 | 1.30 | 0.59 |
| qsort     | 1.00 | 1.02 | 1.17 | 0.23 |
| tmap      | 1.00 | 1.02 | 2.24 | 0.74 |
| mean      | 1.00 | 0.98 | 1.28 | 0.61 |

### koka/rbtree, 4,200,000

Running, and the source:

|      | Time (s) | Times | Instr. (G) | RSS (MB) | Lines | Gzip (B) |
| ---- | -------- | ----- | ---------- | -------- | ----- | -------- |
| C    | 0.53     | 1.18  | 3.18       | 204      | 162   | 1,087    |
| Rust | 2.27     | 5.07  | 54.29      | 271      | 123   | 915      |
| Go   | 0.45     | 1.00  | 8.09       | 218      | 146   | 807      |
| Faun | 0.53     | 1.19  | 12.13      | 168      | 47    | 787      |

Compiling, and the binary:

|      | Time (ms) | CPU (ms) | Instr. (M) | Mem. (MB) | Binary (kB) |
| ---- | --------- | -------- | ---------- | --------- | ----------- |
| C    | 139       | 139      | 1,326      | 14.3      | 19          |
| Rust | 173       | 174      | 895        | 45.9      | 406         |
| Go   | 70        | 136      | 633        | 39.4      | 1,610       |
| Faun | 23        | 23       | 168        | 12.4      | 20          |

### koka/rbtree-ck, 1,000,000

Running, and the source:

|      | Time (s) | Times | Instr. (G) | RSS (MB) | Lines | Gzip (B) |
| ---- | -------- | ----- | ---------- | -------- | ----- | -------- |
| C    | 0.53     | 2.19  | 8.36       | 416      | 133   | 1,191    |
| Rust | 0.66     | 2.74  | 9.50       | 411      | 147   | 1,112    |
| Go   | 2.35     | 9.72  | 29.85      | 648      | 124   | 951      |
| Faun | 0.24     | 1.00  | 3.22       | 257      | 53    | 913      |

Compiling, and the binary:

|      | Time (ms) | CPU (ms) | Instr. (M) | Mem. (MB) | Binary (kB) |
| ---- | --------- | -------- | ---------- | --------- | ----------- |
| C    | 105       | 104      | 947        | 12.3      | 19          |
| Rust | 229       | 230      | 1,373      | 46.9      | 406         |
| Go   | 71        | 141      | 659        | 38.5      | 1,614       |
| Faun | 25        | 25       | 179        | 12.9      | 22          |

### koka/deriv, 10

Running, and the source:

|      | Time (s) | Times | Instr. (G) | RSS (MB) | Lines | Gzip (B) |
| ---- | -------- | ----- | ---------- | -------- | ----- | -------- |
| C    | 0.67     | 1.00  | 10.12      | 1,175    | 228   | 1,274    |
| Rust | 1.13     | 1.69  | 14.35      | 1,022    | 100   | 876      |
| Go   | 2.92     | 4.34  | 29.64      | 1,437    | 139   | 945      |
| Faun | 0.85     | 1.26  | 9.37       | 455      | 61    | 797      |

Compiling, and the binary:

|      | Time (ms) | CPU (ms) | Instr. (G) | Mem. (MB) | Binary (kB) |
| ---- | --------- | -------- | ---------- | --------- | ----------- |
| C    | 140       | 140      | 1.41       | 15.5      | 19          |
| Rust | 208       | 209      | 1.18       | 45.6      | 406         |
| Go   | 71        | 141      | 0.64       | 39.9      | 1,622       |
| Faun | 34        | 34       | 0.31       | 18.9      | 43          |

### koka/cfold, 50

Running, and the source:

|      | Time (ms) | Times | Instr. (G) | RSS (MB) | Lines | Gzip (B) |
| ---- | --------- | ----- | ---------- | -------- | ----- | -------- |
| C    | 582       | 5.03  | 7.94       | 16.63    | 206   | 1,184    |
| Rust | 649       | 5.60  | 9.16       | 19.73    | 94    | 683      |
| Go   | 995       | 8.59  | 21.92      | 39.55    | 95    | 708      |
| Faun | 116       | 1.00  | 1.94       | 7.95     | 51    | 653      |

Compiling, and the binary:

|      | Time (ms) | CPU (ms) | Instr. (M) | Mem. (MB) | Binary (kB) |
| ---- | --------- | -------- | ---------- | --------- | ----------- |
| C    | 192       | 191      | 2,493      | 17.0      | 23          |
| Rust | 179       | 180      | 953        | 45.2      | 406         |
| Go   | 71        | 139      | 618        | 39.1      | 1,610       |
| Faun | 24        | 24       | 170        | 12.6      | 16          |

### koka/nqueens, 13

Running, and the source:

|      | Time (s) | Times | Instr. (G) | RSS (MB) | Lines | Gzip (B) |
| ---- | -------- | ----- | ---------- | -------- | ----- | -------- |
| C    | 0.54     | 1.00  | 5.06       | 301      | 86    | 613      |
| Rust | 0.92     | 1.69  | 6.07       | 196      | 43    | 479      |
| Go   | 0.67     | 1.23  | 9.98       | 136      | 65    | 495      |
| Faun | 1.13     | 2.07  | 15.78      | 590      | 22    | 435      |

Compiling, and the binary:

|      | Time (ms) | CPU (ms) | Instr. (M) | Mem. (MB) | Binary (kB) |
| ---- | --------- | -------- | ---------- | --------- | ----------- |
| C    | 75        | 75       | 482        | 11.1      | 14          |
| Rust | 176       | 177      | 837        | 44.9      | 402         |
| Go   | 69        | 136      | 616        | 39.0      | 1,610       |
| Faun | 20        | 21       | 142        | 11.2      | 11          |

### koka/msort, 100,000

Running, and the source:

|      | Time (s) | Times | Instr. (G) | RSS (MB) | Lines | Gzip (B) |
| ---- | -------- | ----- | ---------- | -------- | ----- | -------- |
| C    | 1.43     | 1.65  | 4.12       | 10.01    | 126   | 946      |
| Rust | 1.18     | 1.37  | 6.83       | 9.35     | 124   | 1,024    |
| Go   | 1.62     | 1.88  | 26.46      | 13.00    | 111   | 803      |
| Faun | 0.86     | 1.00  | 8.03       | 5.88     | 42    | 685      |

Compiling, and the binary:

|      | Time (ms) | CPU (ms) | Instr. (M) | Mem. (MB) | Binary (kB) |
| ---- | --------- | -------- | ---------- | --------- | ----------- |
| C    | 67        | 67       | 459        | 10.7      | 14          |
| Rust | 196       | 197      | 964        | 44.5      | 406         |
| Go   | 71        | 140      | 625        | 38.7      | 1,622       |
| Faun | 25        | 25       | 175        | 12.3      | 15          |

### koka/qsort, 100,000

Running, and the source:

|      | Time (s) | Times | Instr. (G) | RSS (MB) | Lines | Gzip (B) |
| ---- | -------- | ----- | ---------- | -------- | ----- | -------- |
| C    | 1.36     | 1.86  | 3.51       | 8.70     | 76    | 678      |
| Rust | 1.35     | 1.84  | 5.47       | 8.84     | 78    | 679      |
| Go   | 1.13     | 1.54  | 11.85      | 10.17    | 73    | 581      |
| Faun | 0.73     | 1.00  | 7.13       | 1.99     | 23    | 407      |

Compiling, and the binary:

|      | Time (ms) | CPU (ms) | Instr. (M) | Mem. (MB) | Binary (kB) |
| ---- | --------- | -------- | ---------- | --------- | ----------- |
| C    | 82        | 82       | 689        | 10.7      | 14.5        |
| Rust | 150       | 151      | 671        | 42.7      | 402.2       |
| Go   | 69        | 135      | 614        | 39.4      | 1,618.1     |
| Faun | 20        | 20       | 136        | 11.3      | 9.6         |

### koka/tmap, 100,000

Running, and the source:

|      | Time (s) | Times | Instr. (G) | RSS (MB) | Lines | Gzip (B) |
| ---- | -------- | ----- | ---------- | -------- | ----- | -------- |
| C    | 0.85     | 1.00  | 20.9       | 8.70     | 66    | 634      |
| Rust | 1.00     | 1.17  | 26.1       | 8.84     | 50    | 511      |
| Go   | 2.51     | 2.94  | 55.0       | 19.50    | 57    | 481      |
| Faun | 1.06     | 1.24  | 14.8       | 6.48     | 25    | 438      |

Compiling, and the binary:

|      | Time (ms) | CPU (ms) | Instr. (M) | Mem. (MB) | Binary (kB) |
| ---- | --------- | -------- | ---------- | --------- | ----------- |
| C    | 165       | 165      | 1,836      | 15.9      | 23          |
| Rust | 141       | 142      | 635        | 42.5      | 402         |
| Go   | 69        | 131      | 599        | 38.8      | 1,618       |
| Faun | 20        | 20       | 132        | 11.7      | 11          |

## Are We Fast Yet

[Are We Fast Yet](suites/are-we-fast-yet), as its README says. Measured 2026-12-15. Each language's figures as a multiple of C's on each program:

Time:

|           | C    | Rust | Go   | Faun |
| --------- | ---- | ---- | ---- | ---- |
| richards  | 1.00 | 1.33 | 1.80 | 7.38 |
| deltablue | 1.00 | 0.59 | 1.61 | 2.13 |
| havlak    | 1.00 | 1.18 | 2.60 | 3.58 |
| json      | 1.00 | 1.07 | 1.10 | 0.87 |
| cd        | 1.00 | 1.20 | 1.63 | 2.56 |
| sieve     | 1.00 | 1.00 | 1.45 | 1.91 |
| towers    | 1.00 | 1.66 | 3.00 | 6.17 |
| permute   | 1.00 | 0.95 | 0.96 | 1.53 |
| mean      | 1.00 | 1.08 | 1.65 | 2.63 |

Instructions:

|           | C    | Rust | Go   | Faun  |
| --------- | ---- | ---- | ---- | ----- |
| richards  | 1.00 | 2.09 | 2.00 | 12.78 |
| deltablue | 1.00 | 1.14 | 2.55 | 7.15  |
| havlak    | 1.00 | 1.14 | 2.46 | 2.60  |
| json      | 1.00 | 0.87 | 1.10 | 0.80  |
| cd        | 1.00 | 0.79 | 2.10 | 3.95  |
| sieve     | 1.00 | 0.87 | 1.72 | 2.31  |
| towers    | 1.00 | 1.64 | 2.48 | 6.67  |
| permute   | 1.00 | 3.91 | 4.16 | 7.84  |
| mean      | 1.00 | 1.34 | 2.18 | 4.16  |

Memory:

|           | C    | Rust | Go   | Faun |
| --------- | ---- | ---- | ---- | ---- |
| richards  | 1.00 | 1.06 | 2.86 | 0.05 |
| deltablue | 1.00 | 0.67 | 1.89 | 1.01 |
| havlak    | 1.00 | 0.81 | 1.65 | 0.85 |
| json      | 1.00 | 1.05 | 2.43 | 0.29 |
| cd        | 1.00 | 0.91 | 9.83 | 0.60 |
| sieve     | 1.00 | 1.07 | 1.02 | 0.03 |
| towers    | 1.00 | 1.06 | 3.26 | 0.03 |
| permute   | 1.00 | 1.06 | 2.94 | 0.02 |
| mean      | 1.00 | 0.95 | 2.60 | 0.14 |

### are-we-fast-yet/richards, 4,000

Running, and the source:

|      | Time (s) | Times | Instr. (G) | RSS (kB) | Lines | Gzip (B) |
| ---- | -------- | ----- | ---------- | -------- | ----- | -------- |
| C    | 0.91     | 1.00  | 13         | 2,302    | 281   | 2,544    |
| Rust | 1.21     | 1.33  | 27         | 2,441    | 407   | 2,671    |
| Go   | 1.64     | 1.80  | 26         | 6,574    | 263   | 1,880    |
| Faun | 6.71     | 7.38  | 167        | 111      | 205   | 2,502    |

Compiling, and the binary:

|      | Time (ms) | CPU (ms) | Instr. (G) | Mem. (MB) | Binary (kB) |
| ---- | --------- | -------- | ---------- | --------- | ----------- |
| C    | 102       | 102      | 0.81       | 11.7      | 14          |
| Rust | 235       | 237      | 1.36       | 47.7      | 406         |
| Go   | 74        | 152      | 0.72       | 40.1      | 1,626       |
| Faun | 55        | 55       | 0.56       | 24.4      | 64          |

### are-we-fast-yet/deltablue, 600,000

Running, and the source:

|      | Time (s) | Times | Instr. (G) | RSS (MB) | Lines | Gzip (B) |
| ---- | -------- | ----- | ---------- | -------- | ----- | -------- |
| C    | 0.72     | 1.69  | 5.78       | 300      | 509   | 4,213    |
| Rust | 0.43     | 1.00  | 6.57       | 202      | 595   | 3,772    |
| Go   | 1.16     | 2.73  | 14.71      | 568      | 492   | 3,186    |
| Faun | 1.53     | 3.60  | 41.29      | 303      | 300   | 3,828    |

Compiling, and the binary:

|      | Time (ms) | CPU (ms) | Instr. (G) | Mem. (MB) | Binary (kB) |
| ---- | --------- | -------- | ---------- | --------- | ----------- |
| C    | 181       | 180      | 1.86       | 16.2      | 23          |
| Rust | 290       | 361      | 2.40       | 53.2      | 415         |
| Go   | 70        | 173      | 0.86       | 49.4      | 1,651       |
| Faun | 192       | 191      | 2.58       | 66.9      | 234         |

### are-we-fast-yet/havlak, 2,000

Running, and the source:

|      | Time (s) | Times | Instr. (G) | RSS (MB) | Lines | Gzip (B) |
| ---- | -------- | ----- | ---------- | -------- | ----- | -------- |
| C    | 0.84     | 1.00  | 24.0       | 6.85     | 543   | 5,001    |
| Rust | 0.99     | 1.18  | 27.4       | 5.53     | 491   | 3,944    |
| Go   | 2.18     | 2.60  | 59.1       | 11.33    | 452   | 3,455    |
| Faun | 2.99     | 3.58  | 62.4       | 5.82     | 280   | 3,699    |

Compiling, and the binary:

|      | Time (ms) | CPU (ms) | Instr. (G) | Mem. (MB) | Binary (kB) |
| ---- | --------- | -------- | ---------- | --------- | ----------- |
| C    | 223       | 222      | 2.42       | 18.2      | 23          |
| Rust | 412       | 537      | 4.53       | 56.8      | 423         |
| Go   | 67        | 158      | 0.86       | 47.2      | 1,639       |
| Faun | 118       | 118      | 1.50       | 51.6      | 193         |

### are-we-fast-yet/json, 8,000

Running, and the source:

|      | Time (s) | Times | Instr. (G) | RSS (MB) | Lines | Gzip (B) |
| ---- | -------- | ----- | ---------- | -------- | ----- | -------- |
| C    | 1.00     | 1.15  | 28.6       | 3.19     | 776   | 9,835    |
| Rust | 1.07     | 1.23  | 24.9       | 3.35     | 773   | 9,477    |
| Go   | 1.10     | 1.26  | 31.5       | 7.75     | 794   | 9,282    |
| Faun | 0.87     | 1.00  | 22.8       | 0.91     | 623   | 9,217    |

Compiling, and the binary:

|      | Time (ms) | CPU (ms) | Instr. (G) | Mem. (MB) | Binary (kB) |
| ---- | --------- | -------- | ---------- | --------- | ----------- |
| C    | 162       | 162      | 1.39       | 16.0      | 43          |
| Rust | 329       | 330      | 2.21       | 52.2      | 443         |
| Go   | 77        | 174      | 0.88       | 49.2      | 1,671       |
| Faun | 54        | 54       | 0.57       | 21.0      | 90          |

### are-we-fast-yet/cd, 20,000

Running, and the source:

|      | Time (s) | Times | Instr. (G) | RSS (MB) | Lines | Gzip (B) |
| ---- | -------- | ----- | ---------- | -------- | ----- | -------- |
| C    | 0.59     | 1.00  | 6.65       | 9.70     | 548   | 4,867    |
| Rust | 0.71     | 1.20  | 5.25       | 8.87     | 753   | 5,028    |
| Go   | 0.97     | 1.63  | 13.96      | 95.41    | 589   | 4,100    |
| Faun | 1.52     | 2.56  | 26.28      | 5.79     | 203   | 2,591    |

Compiling, and the binary:

|      | Time (ms) | CPU (ms) | Instr. (G) | Mem. (MB) | Binary (kB) |
| ---- | --------- | -------- | ---------- | --------- | ----------- |
| C    | 209       | 209      | 2.62       | 23.3      | 27          |
| Rust | 383       | 435      | 3.88       | 57.8      | 439         |
| Go   | 78        | 209      | 1.21       | 67.8      | 1,663       |
| Faun | 171       | 170      | 2.37       | 58.3      | 167         |

### are-we-fast-yet/sieve, 200,000

Running, and the source:

|      | Time (s) | Times | Instr. (G) | RSS (kB) | Lines | Gzip (B) |
| ---- | -------- | ----- | ---------- | -------- | ----- | -------- |
| C    | 0.64     | 1.00  | 16.6       | 2,302    | 39    | 465      |
| Rust | 0.64     | 1.00  | 14.5       | 2,458    | 35    | 408      |
| Go   | 0.92     | 1.45  | 28.7       | 2,343    | 42    | 397      |
| Faun | 1.22     | 1.91  | 38.4       | 61       | 37    | 534      |

Compiling, and the binary:

|      | Time (ms) | CPU (ms) | Instr. (M) | Mem. (MB) | Binary (kB) |
| ---- | --------- | -------- | ---------- | --------- | ----------- |
| C    | 53        | 53       | 326        | 11.0      | 14          |
| Rust | 138       | 139      | 581        | 43.0      | 402         |
| Go   | 67        | 128      | 592        | 39.1      | 1,618       |
| Faun | 23        | 24       | 168        | 12.0      | 11          |

### are-we-fast-yet/towers, 100,000

Running, and the source:

|      | Time (s) | Times | Instr. (G) | RSS (kB) | Lines | Gzip (B) |
| ---- | -------- | ----- | ---------- | -------- | ----- | -------- |
| C    | 1.07     | 1.00  | 28         | 2,302    | 86    | 930      |
| Rust | 1.77     | 1.66  | 46         | 2,441    | 82    | 865      |
| Go   | 3.20     | 3.00  | 69         | 7,500    | 77    | 718      |
| Faun | 6.59     | 6.17  | 187        | 66       | 78    | 1,047    |

Compiling, and the binary:

|      | Time (ms) | CPU (ms) | Instr. (G) | Mem. (MB) | Binary (kB) |
| ---- | --------- | -------- | ---------- | --------- | ----------- |
| C    | 72        | 72       | 0.50       | 10.4      | 14          |
| Rust | 159       | 159      | 0.71       | 45.2      | 406         |
| Go   | 69        | 135      | 0.62       | 40.1      | 1,680       |
| Faun | 28        | 28       | 0.23       | 13.4      | 19          |

### are-we-fast-yet/permute, 100,000

Running, and the source:

|      | Time (s) | Times | Instr. (G) | RSS (kB) | Lines | Gzip (B) |
| ---- | -------- | ----- | ---------- | -------- | ----- | -------- |
| C    | 1.37     | 1.05  | 8.61       | 2,302    | 54    | 563      |
| Rust | 1.30     | 1.00  | 33.68      | 2,433    | 45    | 509      |
| Go   | 1.31     | 1.00  | 35.85      | 6,758    | 51    | 476      |
| Faun | 2.10     | 1.61  | 67.53      | 57       | 49    | 684      |

Compiling, and the binary:

|      | Time (ms) | CPU (ms) | Instr. (G) | Mem. (MB) | Binary (kB) |
| ---- | --------- | -------- | ---------- | --------- | ----------- |
| C    | 74        | 74       | 0.51       | 10.5      | 14          |
| Rust | 143       | 145      | 0.63       | 44.4      | 402         |
| Go   | 67        | 124      | 0.59       | 39.0      | 1,618       |
| Faun | 30        | 30       | 0.25       | 12.3      | 12          |

## plb2

[plb2](suites/plb2), as its README says. Measured 2026-12-15. Each language's figures as a multiple of C's on each program:

Time:

|        | C    | Rust | Go   | Faun |
| ------ | ---- | ---- | ---- | ---- |
| sudoku | 1.00 | 1.05 | 1.29 | 0.02 |
| bedcov | 1.00 | 1.18 | 1.19 | 2.02 |
| matmul | 1.00 | 1.05 | 1.67 | 4.13 |
| mean   | 1.00 | 1.09 | 1.37 | 0.51 |

Instructions:

|        | C    | Rust | Go   | Faun |
| ------ | ---- | ---- | ---- | ---- |
| sudoku | 1.00 | 1.31 | 2.03 | 0.04 |
| bedcov | 1.00 | 1.32 | 1.58 | 3.61 |
| matmul | 1.00 | 0.82 | 1.75 | 4.61 |
| mean   | 1.00 | 1.12 | 1.78 | 0.84 |

Memory:

|        | C    | Rust | Go   | Faun |
| ------ | ---- | ---- | ---- | ---- |
| sudoku | 1.00 | 1.12 | 1.28 | 0.48 |
| bedcov | 1.00 | 1.25 | 1.02 | 0.62 |
| matmul | 1.00 | 1.00 | 1.01 | 1.37 |
| mean   | 1.00 | 1.12 | 1.10 | 0.74 |

### plb2/sudoku, 200

Running, and the source:

|      | Time (ms) | Times | Instr. (G) | RSS (MB) | Lines | Gzip (B) |
| ---- | --------- | ----- | ---------- | -------- | ----- | -------- |
| C    | 1,173     | 62.68 | 11.26      | 2.18     | 156   | 1,874    |
| Rust | 1,232     | 65.83 | 14.76      | 2.45     | 186   | 1,864    |
| Go   | 1,519     | 81.17 | 22.81      | 2.80     | 190   | 1,758    |
| Faun | 19        | 1.00  | 0.40       | 1.05     | 117   | 2,021    |

Compiling, and the binary:

|      | Time (ms) | CPU (ms) | Instr. (G) | Mem. (MB) | Binary (kB) |
| ---- | --------- | -------- | ---------- | --------- | ----------- |
| C    | 161       | 161      | 1.80       | 16.8      | 19          |
| Rust | 242       | 243      | 1.78       | 46.1      | 410         |
| Go   | 71        | 135      | 0.63       | 39.8      | 1,610       |
| Faun | 43        | 43       | 0.39       | 14.9      | 28          |

### plb2/bedcov, 1,000,000

Running, and the source:

|      | Time (s) | Times | Instr. (G) | RSS (MB) | Lines | Gzip (B) |
| ---- | -------- | ----- | ---------- | -------- | ----- | -------- |
| C    | 0.49     | 1.00  | 3.95       | 65.8     | 180   | 2,018    |
| Rust | 0.58     | 1.18  | 5.22       | 82.0     | 188   | 1,503    |
| Go   | 0.59     | 1.19  | 6.24       | 67.1     | 225   | 1,782    |
| Faun | 0.99     | 2.02  | 14.27      | 40.8     | 97    | 1,376    |

Compiling, and the binary:

|      | Time (ms) | CPU (ms) | Instr. (G) | Mem. (MB) | Binary (kB) |
| ---- | --------- | -------- | ---------- | --------- | ----------- |
| C    | 155       | 154      | 1.22       | 13.5      | 19          |
| Rust | 189       | 318      | 1.75       | 52.5      | 410         |
| Go   | 71        | 137      | 0.63       | 38.9      | 1,610       |
| Faun | 30        | 30       | 0.23       | 13.1      | 18          |

### plb2/matmul, 2,000

Running, and the source:

|      | Time (s) | Times | Instr. (G) | RSS (MB) | Lines | Gzip (B) |
| ---- | -------- | ----- | ---------- | -------- | ----- | -------- |
| C    | 1.08     | 1.00  | 32         | 98       | 49    | 465      |
| Rust | 1.14     | 1.05  | 26         | 98       | 33    | 386      |
| Go   | 1.79     | 1.67  | 56         | 99       | 52    | 447      |
| Faun | 4.45     | 4.13  | 148        | 134      | 25    | 453      |

Compiling, and the binary:

|      | Time (ms) | CPU (ms) | Instr. (G) | Mem. (MB) | Binary (kB) |
| ---- | --------- | -------- | ---------- | --------- | ----------- |
| C    | 74        | 74       | 0.49       | 11.2      | 14          |
| Rust | 189       | 190      | 0.92       | 45.3      | 427         |
| Go   | 69        | 129      | 0.60       | 39.6      | 1,614       |
| Faun | 48        | 48       | 0.46       | 16.5      | 22          |

## Formats

[Formats](suites/formats), as its README says. Measured 2026-12-15. Each language's figures as a multiple of C's on each program:

Time:

|        | C    | Rust | Go   | Faun |
| ------ | ---- | ---- | ---- | ---- |
| md5    | 1.00 | 1.05 | 0.69 | 1.24 |
| sha256 | 1.00 | 0.87 | 0.18 | 1.47 |
| json   | 1.00 | 1.48 | 2.41 | 1.42 |
| mean   | 1.00 | 1.11 | 0.67 | 1.37 |

Instructions:

|        | C    | Rust | Go   | Faun |
| ------ | ---- | ---- | ---- | ---- |
| md5    | 1.00 | 1.41 | 0.36 | 2.06 |
| sha256 | 1.00 | 1.03 | 0.04 | 1.91 |
| json   | 1.00 | 0.80 | 2.36 | 0.87 |
| mean   | 1.00 | 1.05 | 0.32 | 1.50 |

Memory:

|        | C    | Rust | Go   | Faun  |
| ------ | ---- | ---- | ---- | ----- |
| md5    | 1.00 | 1.21 | 1.25 | 0.06  |
| sha256 | 1.00 | 1.10 | 1.14 | 29.52 |
| json   | 1.00 | 1.03 | 0.99 | 0.72  |
| mean   | 1.00 | 1.11 | 1.12 | 1.08  |

### formats/md5, 67,108,864

Running, and the source:

|      | Time (ms) | Times | Instr. (G) | RSS (kB) | Lines | Gzip (B) |
| ---- | --------- | ----- | ---------- | -------- | ----- | -------- |
| C    | 96        | 1.45  | 1.94       | 2,064    | 125   | 1,584    |
| Rust | 101       | 1.52  | 2.74       | 2,507    | 107   | 1,551    |
| Go   | 66        | 1.00  | 0.69       | 2,585    | 16    | 199      |
| Faun | 120       | 1.81  | 4.00       | 123      | 15    | 356      |

Compiling, and the binary:

|      | Time (ms) | CPU (ms) | Instr. (M) | Mem. (MB) | Binary (kB) |
| ---- | --------- | -------- | ---------- | --------- | ----------- |
| C    | 74        | 74       | 555        | 10.8      | 14          |
| Rust | 182       | 233      | 1,113      | 50.1      | 406         |
| Go   | 79        | 152      | 689        | 44.3      | 1,897       |
| Faun | 25        | 25       | 197        | 13.1      | 11          |

### formats/sha256, 67,108,864

Running, and the source:

|      | Time (ms) | Times | Instr. (M) | RSS (MB) | Lines | Gzip (B) |
| ---- | --------- | ----- | ---------- | -------- | ----- | -------- |
| C    | 163       | 5.49  | 4,295      | 2.27     | 71    | 1,260    |
| Rust | 142       | 4.78  | 4,435      | 2.51     | 116   | 1,622    |
| Go   | 30        | 1.00  | 164        | 2.58     | 16    | 201      |
| Faun | 239       | 8.05  | 8,196      | 67.11    | 9     | 294      |

Compiling, and the binary:

|      | Time (ms) | CPU (ms) | Instr. (M) | Mem. (MB) | Binary (kB) |
| ---- | --------- | -------- | ---------- | --------- | ----------- |
| C    | 88        | 88       | 753        | 11.3      | 14.5        |
| Rust | 173       | 222      | 1,089      | 49.8      | 406.4       |
| Go   | 79        | 157      | 706        | 45.9      | 1,892.5     |
| Faun | 25        | 25       | 191        | 13.1      | 9.7         |

### formats/json, 200,000

Running, and the source:

|      | Time (s) | Times | Instr. (G) | RSS (MB) | Lines | Gzip (B) |
| ---- | -------- | ----- | ---------- | -------- | ----- | -------- |
| C    | 0.30     | 1.00  | 5.39       | 442      | 246   | 2,300    |
| Rust | 0.44     | 1.48  | 4.29       | 454      | 217   | 1,848    |
| Go   | 0.72     | 2.41  | 12.70      | 438      | 47    | 447      |
| Faun | 0.42     | 1.42  | 4.67       | 319      | 25    | 577      |

Compiling, and the binary:

|      | Time (ms) | CPU (ms) | Instr. (G) | Mem. (MB) | Binary (kB) |
| ---- | --------- | -------- | ---------- | --------- | ----------- |
| C    | 155       | 155      | 1.48       | 13.8      | 19          |
| Rust | 280       | 345      | 2.00       | 51.6      | 439         |
| Go   | 82        | 169      | 0.76       | 45.4      | 2,052       |
| Faun | 120       | 120      | 1.41       | 37.9      | 99          |
