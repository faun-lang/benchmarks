# Results

2026-12-08, AMD Ryzen 9 9950X 16-Core Processor, Linux 6.12.118, full sizes. [README.md](README.md) says what is measured. Each figure is the median of its samples. `Times` is the time as a multiple of the fastest, `RSS` the peak memory, `Lines` the source's lines that are neither blank nor only comment, and `Gzip` the source compressed.

**Measured without waiting for a quiet machine:** other work kept 3.8 threads busy on average, so the times are rough.

- gcc (GCC) 15.3.0
- rustc 1.95.0 (59807616e 2026-04-14) (built from a source tarball)
- faun 0.1.0 (cd9f871)
- goose 052dc6f (runtime 7dae532b125a)
- go version go1.26.10 linux/amd64

## Across suites

Each language's time, instructions and peak memory as a multiple of the best language's on each program, so 1.00 is the best. A suite's row is the geometric mean of its programs, and the last row the mean of the suites' means, so that a large suite counts for no more than a small one. `C+` and `Rust+` are `expert.c` and `expert.rs`. A language in one suite alone has no mean across suites.

Time:

|                   | C    | C+   | Rust | Rust+ | Go   | Goose | Faun |
| ----------------- | ---- | ---- | ---- | ----- | ---- | ----- | ---- |
| Everyday programs | 1.15 | -    | 1.18 | -     | 1.47 | -     | 3.06 |
| Benchmarks game   | 1.16 | -    | 1.30 | -     | 1.81 | -     | 1.80 |
| Goose             | 1.87 | 1.10 | 2.16 | 1.23  | -    | 1.24  | 4.46 |
| mean              | 1.36 | -    | 1.49 | -     | 1.63 | -     | 2.91 |

Instructions:

|                   | C    | C+   | Rust | Rust+ | Go   | Goose | Faun |
| ----------------- | ---- | ---- | ---- | ----- | ---- | ----- | ---- |
| Everyday programs | 1.19 | -    | 1.38 | -     | 2.07 | -     | 5.35 |
| Benchmarks game   | 1.18 | -    | 1.43 | -     | 2.09 | -     | 2.80 |
| Goose             | 1.87 | 1.11 | 2.15 | 1.35  | -    | 1.09  | 4.79 |
| mean              | 1.38 | -    | 1.62 | -     | 2.08 | -     | 4.15 |

Memory:

|                   | C    | C+   | Rust | Rust+ | Go   | Goose | Faun  |
| ----------------- | ---- | ---- | ---- | ----- | ---- | ----- | ----- |
| Everyday programs | 1.79 | -    | 1.69 | -     | 3.16 | -     | 15.15 |
| Benchmarks game   | 6.61 | -    | 6.74 | -     | 6.74 | -     | 1.95  |
| Goose             | 2.70 | 2.07 | 2.76 | 2.09  | -    | 1.75  | 2.66  |
| mean              | 3.18 | -    | 3.16 | -     | 4.61 | -     | 4.28  |

## Everyday programs

[Everyday programs](suites/everyday), as its README says. Measured 2026-12-07 with faun 0.1.0 (6585551). Each language's figures as a multiple of the best's on each program:

Time:

|                    | C    | Rust | Go   | Faun  |
| ------------------ | ---- | ---- | ---- | ----- |
| greeting           | 2.96 | 3.63 | 7.04 | 1.00  |
| fizzbuzz           | 1.00 | 1.09 | 2.47 | 1.92  |
| shapes             | 1.45 | 1.00 | 1.35 | 3.84  |
| quicksort          | 1.06 | 1.00 | 1.12 | 6.15  |
| error-handling     | 1.02 | 1.00 | 1.14 | 3.90  |
| shopping-cart      | 1.00 | 1.38 | 1.31 | 3.48  |
| support-ticket     | 1.00 | 1.11 | 1.04 | 2.46  |
| group-by           | 2.14 | 1.00 | 2.19 | 3.14  |
| dynamic-dispatch   | 1.74 | 1.71 | 1.97 | 1.00  |
| expression-problem | 1.09 | 1.00 | 1.02 | 1.04  |
| binary-search-tree | 1.03 | 1.05 | 1.00 | 1.98  |
| shortest-path      | 1.03 | 1.00 | 1.43 | 5.43  |
| run-length         | 1.89 | 1.79 | 1.00 | 4.56  |
| edit-distance      | 1.20 | 1.00 | 1.46 | 17.25 |
| word-frequency     | 1.20 | 1.00 | 1.34 | 1.84  |
| calculator         | 1.00 | 1.42 | 2.81 | 3.49  |
| access-log         | 1.60 | 1.00 | 1.39 | 6.75  |
| interpreter        | 1.07 | 1.40 | 1.00 | 1.77  |
| primes             | 1.09 | 1.00 | 1.11 | 1.42  |
| sudoku             | 1.00 | 1.06 | 1.21 | 1.87  |
| game-of-life       | 1.00 | 3.10 | 5.23 | 5.63  |
| mean               | 1.15 | 1.18 | 1.47 | 3.06  |

Instructions:

|                    | C     | Rust  | Go     | Faun  |
| ------------------ | ----- | ----- | ------ | ----- |
| greeting           | 51.74 | 94.37 | 124.08 | 1.00  |
| fizzbuzz           | 1.05  | 1.00  | 2.24   | 1.55  |
| shapes             | 1.77  | 1.00  | 1.33   | 3.17  |
| quicksort          | 1.27  | 1.00  | 1.07   | 9.61  |
| error-handling     | 1.00  | 1.28  | 1.60   | 4.40  |
| shopping-cart      | 1.09  | 1.00  | 1.13   | 2.74  |
| support-ticket     | 1.12  | 1.02  | 1.00   | 2.40  |
| group-by           | 1.26  | 1.00  | 2.00   | 2.68  |
| dynamic-dispatch   | 1.00  | 1.23  | 2.68   | 1.84  |
| expression-problem | 1.33  | 1.44  | 1.62   | 1.00  |
| binary-search-tree | 1.28  | 1.00  | 1.79   | 5.88  |
| shortest-path      | 1.00  | 2.15  | 4.03   | 51.05 |
| run-length         | 3.53  | 2.27  | 1.00   | 7.18  |
| edit-distance      | 1.00  | 1.12  | 1.55   | 17.77 |
| word-frequency     | 1.00  | 1.26  | 1.71   | 2.51  |
| calculator         | 1.00  | 2.04  | 4.80   | 5.44  |
| access-log         | 1.79  | 1.00  | 1.41   | 6.08  |
| interpreter        | 1.00  | 1.88  | 1.23   | 2.66  |
| primes             | 1.16  | 1.00  | 1.45   | 2.18  |
| sudoku             | 1.00  | 1.86  | 3.15   | 5.04  |
| game-of-life       | 1.00  | 3.95  | 10.53  | 15.55 |
| mean               | 1.19  | 1.38  | 2.07   | 5.35  |

Memory:

|                    | C     | Rust  | Go    | Faun   |
| ------------------ | ----- | ----- | ----- | ------ |
| greeting           | 54.20 | 54.40 | 37.20 | 1.00   |
| fizzbuzz           | 1.04  | 1.00  | 3.16  | 60.88  |
| shapes             | 1.10  | 1.00  | 3.10  | 305.22 |
| quicksort          | 1.01  | 1.00  | 2.52  | 29.84  |
| error-handling     | 1.05  | 1.00  | 3.11  | 503.29 |
| shopping-cart      | 1.00  | 1.15  | 2.25  | 232.60 |
| support-ticket     | 1.00  | 2.19  | 2.60  | 12.67  |
| group-by           | 1.00  | 1.97  | 4.29  | 6.91   |
| dynamic-dispatch   | 41.64 | 39.07 | 28.64 | 1.00   |
| expression-problem | 1.37  | 1.37  | 1.00  | 1.87   |
| binary-search-tree | 1.24  | 1.23  | 1.00  | 6.86   |
| shortest-path      | 6.10  | 1.00  | 2.29  | 1.83   |
| run-length         | 1.00  | 1.00  | 2.96  | 296.69 |
| edit-distance      | 1.05  | 1.00  | 3.12  | 329.28 |
| word-frequency     | 1.00  | 14.13 | 29.83 | 27.88  |
| calculator         | 1.05  | 1.00  | 3.10  | 700.68 |
| access-log         | 1.04  | 1.00  | 2.67  | 429.69 |
| interpreter        | 2.97  | 3.29  | 5.81  | 1.00   |
| primes             | 1.00  | 1.00  | 1.00  | 2.31   |
| sudoku             | 1.07  | 1.00  | 1.22  | 2.25   |
| game-of-life       | 17.84 | 17.81 | 54.10 | 1.00   |
| mean               | 1.79  | 1.69  | 3.16  | 15.15  |

### everyday/greeting

Running, and the source:

|      | Time (µs) | Times | Instr. (k) | RSS (kB) | Lines | Gzip (B) |
| ---- | --------- | ----- | ---------- | -------- | ----- | -------- |
| C    | 300       | 2.96  | 197.4      | 2,220    | 6     | 141      |
| Rust | 369       | 3.63  | 360.1      | 2,228    | 5     | 124      |
| Go   | 716       | 7.04  | 473.5      | 1,524    | 12    | 135      |
| Faun | 102       | 1.00  | 3.8        | 41       | 5     | 112      |

Compiling, and the binary:

|      | Time (ms) | CPU (ms) | Instr. (M) | Memory (MB) | Binary (kB) |
| ---- | --------- | -------- | ---------- | ----------- | ----------- |
| C    | 34        | 40       | 240        | 10.30       | 14.4        |
| Rust | 122       | 125      | 459        | 40.27       | 398.1       |
| Go   | 70        | 127      | 579        | 38.31       | 1,609.9     |
| Faun | 19        | 19       | 150        | 9.16        | 6.6         |

### everyday/fizzbuzz, 10,000,000

Running, and the source:

|      | Time (ms) | Times | Instr. (G) | RSS (MB) | Lines | Gzip (B) |
| ---- | --------- | ----- | ---------- | -------- | ----- | -------- |
| C    | 162       | 1.00  | 4.61       | 2.3      | 17    | 245      |
| Rust | 176       | 1.09  | 4.40       | 2.2      | 20    | 313      |
| Go   | 399       | 2.47  | 9.84       | 7.1      | 35    | 316      |
| Faun | 310       | 1.92  | 6.83       | 136.4    | 12    | 218      |

Compiling, and the binary:

|      | Time (ms) | CPU (ms) | Instr. (G) | Memory (MB) | Binary (kB) |
| ---- | --------- | -------- | ---------- | ----------- | ----------- |
| C    | 35        | 40       | 0.30       | 10.4        | 14.5        |
| Rust | 158       | 160      | 0.90       | 44.4        | 406.3       |
| Go   | 66        | 123      | 0.63       | 41.9        | 1,667.2     |
| Faun | 24        | 24       | 0.20       | 10.6        | 9.6         |

### everyday/shapes, 5,000,000

Running, and the source:

|      | Time (s) | Times | Instr. (G) | RSS (MB) | Lines | Gzip (B) |
| ---- | -------- | ----- | ---------- | -------- | ----- | -------- |
| C    | 0.36     | 1.45  | 10.39      | 2.5      | 44    | 554      |
| Rust | 0.25     | 1.00  | 5.88       | 2.2      | 46    | 539      |
| Go   | 0.34     | 1.35  | 7.81       | 7.0      | 58    | 619      |
| Faun | 0.96     | 3.84  | 18.66      | 685.1    | 25    | 442      |

Compiling, and the binary:

|      | Time (ms) | CPU (ms) | Instr. (G) | Memory (MB) | Binary (kB) |
| ---- | --------- | -------- | ---------- | ----------- | ----------- |
| C    | 44        | 50       | 0.32       | 10.9        | 14          |
| Rust | 212       | 214      | 1.10       | 46.5        | 406         |
| Go   | 77        | 144      | 0.66       | 42.9        | 1,696       |
| Faun | 30        | 30       | 0.28       | 13.9        | 18          |

### everyday/quicksort, 3,000,000

Running, and the source:

|      | Time (s) | Times | Instr. (G) | RSS (MB) | Lines | Gzip (B) |
| ---- | -------- | ----- | ---------- | -------- | ----- | -------- |
| C    | 0.25     | 1.06  | 3.76       | 26       | 30    | 419      |
| Rust | 0.24     | 1.00  | 2.95       | 26       | 29    | 355      |
| Go   | 0.26     | 1.12  | 3.15       | 65       | 42    | 395      |
| Faun | 1.45     | 6.15  | 28.35      | 772      | 15    | 296      |

Compiling, and the binary:

|      | Time (ms) | CPU (ms) | Instr. (G) | Memory (MB) | Binary (kB) |
| ---- | --------- | -------- | ---------- | ----------- | ----------- |
| C    | 76        | 82       | 0.72       | 10.5        | 14          |
| Rust | 179       | 182      | 0.81       | 45.3        | 406         |
| Go   | 75        | 144      | 0.64       | 42.5        | 1,675       |
| Faun | 32        | 32       | 0.29       | 12.9        | 19          |

### everyday/error-handling, 5,000,000

Running, and the source:

|      | Time (s) | Times | Instr. (G) | RSS (MB) | Lines | Gzip (B) |
| ---- | -------- | ----- | ---------- | -------- | ----- | -------- |
| C    | 0.32     | 1.02  | 5.11       | 2.4      | 80    | 977      |
| Rust | 0.31     | 1.00  | 6.53       | 2.3      | 69    | 871      |
| Go   | 0.36     | 1.14  | 8.17       | 7.1      | 90    | 798      |
| Faun | 1.22     | 3.90  | 22.49      | 1,144.1  | 44    | 733      |

Compiling, and the binary:

|      | Time (ms) | CPU (ms) | Instr. (G) | Memory (MB) | Binary (kB) |
| ---- | --------- | -------- | ---------- | ----------- | ----------- |
| C    | 56        | 61       | 0.41       | 10.3        | 15          |
| Rust | 210       | 352      | 1.78       | 52.6        | 410         |
| Go   | 81        | 157      | 0.68       | 43.7        | 1,700       |
| Faun | 39        | 39       | 0.38       | 15.6        | 24          |

### everyday/shopping-cart, 5,000,000

Running, and the source:

|      | Time (s) | Times | Instr. (G) | RSS (MB) | Lines | Gzip (B) |
| ---- | -------- | ----- | ---------- | -------- | ----- | -------- |
| C    | 0.37     | 1.00  | 8.44       | 3.4      | 67    | 837      |
| Rust | 0.50     | 1.38  | 7.74       | 3.9      | 53    | 668      |
| Go   | 0.48     | 1.31  | 8.78       | 7.7      | 69    | 646      |
| Faun | 1.27     | 3.48  | 21.18      | 793.6    | 30    | 538      |

Compiling, and the binary:

|      | Time (ms) | CPU (ms) | Instr. (G) | Memory (MB) | Binary (kB) |
| ---- | --------- | -------- | ---------- | ----------- | ----------- |
| C    | 61        | 67       | 0.46       | 10.2        | 15          |
| Rust | 212       | 282      | 1.38       | 48.8        | 410         |
| Go   | 78        | 156      | 0.69       | 41.8        | 1,704       |
| Faun | 34        | 34       | 0.32       | 14.7        | 22          |

### everyday/support-ticket, 3,000,000

Running, and the source:

|      | Time (s) | Times | Instr. (G) | RSS (MB) | Lines | Gzip (B) |
| ---- | -------- | ----- | ---------- | -------- | ----- | -------- |
| C    | 0.79     | 1.00  | 6.70       | 55       | 53    | 760      |
| Rust | 0.87     | 1.11  | 6.13       | 121      | 55    | 673      |
| Go   | 0.82     | 1.04  | 5.98       | 143      | 74    | 635      |
| Faun | 1.94     | 2.46  | 14.38      | 699      | 30    | 584      |

Compiling, and the binary:

|      | Time (ms) | CPU (ms) | Instr. (G) | Memory (MB) | Binary (kB) |
| ---- | --------- | -------- | ---------- | ----------- | ----------- |
| C    | 100       | 105      | 0.94       | 12.7        | 15          |
| Rust | 187       | 314      | 2.03       | 55.2        | 415         |
| Go   | 70        | 137      | 0.66       | 42.0        | 1,692       |
| Faun | 48        | 48       | 0.50       | 17.7        | 28          |

### everyday/group-by, 60,000

Running, and the source:

|      | Time (ms) | Times | Instr. (M) | RSS (MB) | Lines | Gzip (B) |
| ---- | --------- | ----- | ---------- | -------- | ----- | -------- |
| C    | 23.9      | 2.14  | 210        | 5.43     | 63    | 896      |
| Rust | 11.2      | 1.00  | 167        | 10.69    | 53    | 658      |
| Go   | 24.5      | 2.19  | 333        | 23.26    | 67    | 750      |
| Faun | 35.2      | 3.14  | 447        | 37.49    | 25    | 549      |

Compiling, and the binary:

|      | Time (ms) | CPU (ms) | Instr. (G) | Memory (MB) | Binary (kB) |
| ---- | --------- | -------- | ---------- | ----------- | ----------- |
| C    | 63        | 69       | 0.42       | 10.5        | 14          |
| Rust | 268       | 854      | 5.05       | 66.2        | 439         |
| Go   | 90        | 228      | 0.96       | 53.5        | 1,733       |
| Faun | 63        | 63       | 0.68       | 21.9        | 47          |

### everyday/dynamic-dispatch, 200,000,000

Running, and the source:

|      | Time (s) | Times | Instr. (G) | RSS (kB) | Lines | Gzip (B) |
| ---- | -------- | ----- | ---------- | -------- | ----- | -------- |
| C    | 1.86     | 1.74  | 18.0       | 2,388    | 43    | 608      |
| Rust | 1.83     | 1.71  | 22.2       | 2,241    | 59    | 581      |
| Go   | 2.10     | 1.97  | 48.2       | 1,642    | 69    | 603      |
| Faun | 1.07     | 1.00  | 33.2       | 57       | 25    | 455      |

Compiling, and the binary:

|      | Time (ms) | CPU (ms) | Instr. (G) | Memory (MB) | Binary (kB) |
| ---- | --------- | -------- | ---------- | ----------- | ----------- |
| C    | 53        | 59       | 0.37       | 10.4        | 14          |
| Rust | 194       | 243      | 1.17       | 47.9        | 410         |
| Go   | 79        | 152      | 0.67       | 43.2        | 1,786       |
| Faun | 34        | 34       | 0.32       | 14.9        | 19          |

### everyday/expression-problem, 22

Running, and the source:

|      | Time (s) | Times | Instr. (G) | RSS (MB) | Lines | Gzip (B) |
| ---- | -------- | ----- | ---------- | -------- | ----- | -------- |
| C    | 0.48     | 1.09  | 4.10       | 282      | 87    | 903      |
| Rust | 0.44     | 1.00  | 4.42       | 282      | 62    | 644      |
| Go   | 0.45     | 1.02  | 4.99       | 206      | 71    | 654      |
| Faun | 0.46     | 1.04  | 3.07       | 385      | 40    | 537      |

Compiling, and the binary:

|      | Time (ms) | CPU (ms) | Instr. (G) | Memory (MB) | Binary (kB) |
| ---- | --------- | -------- | ---------- | ----------- | ----------- |
| C    | 158       | 164      | 1.55       | 12.3        | 19          |
| Rust | 153       | 155      | 0.67       | 41.4        | 402         |
| Go   | 74        | 144      | 0.63       | 39.4        | 1,671       |
| Faun | 27        | 27       | 0.24       | 11.6        | 15          |

### everyday/binary-search-tree, 2,000,000

Running, and the source:

|      | Time (s) | Times | Instr. (G) | RSS (MB) | Lines | Gzip (B) |
| ---- | -------- | ----- | ---------- | -------- | ----- | -------- |
| C    | 0.83     | 1.03  | 3.47       | 66       | 40    | 440      |
| Rust | 0.85     | 1.05  | 2.71       | 66       | 39    | 433      |
| Go   | 0.81     | 1.00  | 4.86       | 54       | 51    | 438      |
| Faun | 1.61     | 1.98  | 15.93      | 368      | 21    | 374      |

Compiling, and the binary:

|      | Time (ms) | CPU (ms) | Instr. (G) | Memory (MB) | Binary (kB) |
| ---- | --------- | -------- | ---------- | ----------- | ----------- |
| C    | 117       | 123      | 1.26       | 13.0        | 19          |
| Rust | 170       | 173      | 0.75       | 44.2        | 406         |
| Go   | 76        | 144      | 0.64       | 41.4        | 1,684       |
| Faun | 32        | 31       | 0.27       | 13.0        | 18          |

### everyday/shortest-path, 5,000

Running, and the source:

|      | Time (ms) | Times | Instr. (G) | RSS (MB) | Lines | Gzip (B) |
| ---- | --------- | ----- | ---------- | -------- | ----- | -------- |
| C    | 145       | 1.03  | 0.38       | 164      | 39    | 563      |
| Rust | 141       | 1.00  | 0.81       | 27       | 35    | 468      |
| Go   | 202       | 1.43  | 1.52       | 62       | 40    | 428      |
| Faun | 766       | 5.43  | 19.32      | 49       | 22    | 465      |

Compiling, and the binary:

|      | Time (ms) | CPU (ms) | Instr. (G) | Memory (MB) | Binary (kB) |
| ---- | --------- | -------- | ---------- | ----------- | ----------- |
| C    | 54        | 60       | 0.39       | 10.4        | 14          |
| Rust | 167       | 170      | 0.70       | 44.4        | 406         |
| Go   | 78        | 143      | 0.62       | 38.7        | 1,667       |
| Faun | 26        | 26       | 0.22       | 11.5        | 13          |

### everyday/run-length, 2,000,000

Running, and the source:

|      | Time (s) | Times | Instr. (G) | RSS (MB) | Lines | Gzip (B) |
| ---- | -------- | ----- | ---------- | -------- | ----- | -------- |
| C    | 0.92     | 1.89  | 22.32      | 2.4      | 18    | 251      |
| Rust | 0.87     | 1.79  | 14.35      | 2.4      | 16    | 287      |
| Go   | 0.49     | 1.00  | 6.31       | 7.0      | 34    | 355      |
| Faun | 2.22     | 4.56  | 45.33      | 700.0    | 11    | 244      |

Compiling, and the binary:

|      | Time (ms) | CPU (ms) | Instr. (G) | Memory (MB) | Binary (kB) |
| ---- | --------- | -------- | ---------- | ----------- | ----------- |
| C    | 43        | 49       | 0.29       | 10.4        | 14          |
| Rust | 171       | 232      | 1.08       | 47.3        | 406         |
| Go   | 77        | 144      | 0.63       | 42.1        | 1,675       |
| Faun | 25        | 25       | 0.21       | 11.1        | 11          |

### everyday/edit-distance, 2,000,000

Running, and the source:

|      | Time (s) | Times | Instr. (G) | RSS (MB) | Lines | Gzip (B) |
| ---- | -------- | ----- | ---------- | -------- | ----- | -------- |
| C    | 0.66     | 1.20  | 11         | 2.4      | 30    | 421      |
| Rust | 0.55     | 1.00  | 12         | 2.3      | 27    | 419      |
| Go   | 0.81     | 1.46  | 16         | 7.0      | 45    | 401      |
| Faun | 9.55     | 17.25 | 187        | 743.2    | 23    | 439      |

Compiling, and the binary:

|      | Time (ms) | CPU (ms) | Instr. (G) | Memory (MB) | Binary (kB) |
| ---- | --------- | -------- | ---------- | ----------- | ----------- |
| C    | 52        | 57       | 0.36       | 10.6        | 14          |
| Rust | 193       | 257      | 1.22       | 46.9        | 406         |
| Go   | 77        | 141      | 0.63       | 42.7        | 1,675       |
| Faun | 35        | 36       | 0.35       | 14.1        | 18          |

### everyday/word-frequency, 10,000,000

Running, and the source:

|      | Time (s) | Times | Instr. (G) | RSS (MB) | Lines | Gzip (B) |
| ---- | -------- | ----- | ---------- | -------- | ----- | -------- |
| C    | 0.67     | 1.20  | 6.00       | 6.7      | 56    | 730      |
| Rust | 0.56     | 1.00  | 7.58       | 94.6     | 20    | 409      |
| Go   | 0.75     | 1.34  | 10.29      | 199.8    | 46    | 513      |
| Faun | 1.04     | 1.84  | 15.05      | 186.7    | 16    | 395      |

Compiling, and the binary:

|      | Time (ms) | CPU (ms) | Instr. (G) | Memory (MB) | Binary (kB) |
| ---- | --------- | -------- | ---------- | ----------- | ----------- |
| C    | 119       | 121      | 1.03       | 14.6        | 15          |
| Rust | 225       | 480      | 2.71       | 58.3        | 427         |
| Go   | 86        | 184      | 0.81       | 45.0        | 1,696       |
| Faun | 43        | 43       | 0.43       | 15.4        | 25          |

### everyday/calculator, 5,000,000

Running, and the source:

|      | Time (s) | Times | Instr. (G) | RSS (MB) | Lines | Gzip (B) |
| ---- | -------- | ----- | ---------- | -------- | ----- | -------- |
| C    | 0.97     | 1.00  | 11.0       | 2.4      | 92    | 930      |
| Rust | 1.38     | 1.42  | 22.4       | 2.3      | 100   | 873      |
| Go   | 2.74     | 2.81  | 52.6       | 7.1      | 123   | 922      |
| Faun | 3.39     | 3.49  | 59.7       | 1,601.4  | 71    | 844      |

Compiling, and the binary:

|      | Time (ms) | CPU (ms) | Instr. (G) | Memory (MB) | Binary (kB) |
| ---- | --------- | -------- | ---------- | ----------- | ----------- |
| C    | 87        | 91       | 0.72       | 11.6        | 14          |
| Rust | 262       | 457      | 2.55       | 56.2        | 423         |
| Go   | 76        | 151      | 0.66       | 42.6        | 1,688       |
| Faun | 62        | 62       | 0.69       | 21.5        | 40          |

### everyday/access-log, 3,000,000

Running, and the source:

|      | Time (s) | Times | Instr. (G) | RSS (MB) | Lines | Gzip (B) |
| ---- | -------- | ----- | ---------- | -------- | ----- | -------- |
| C    | 0.63     | 1.60  | 13.56      | 2.8      | 67    | 948      |
| Rust | 0.39     | 1.00  | 7.60       | 2.7      | 55    | 708      |
| Go   | 0.54     | 1.39  | 10.69      | 7.1      | 81    | 774      |
| Faun | 2.64     | 6.75  | 46.19      | 1,142.3  | 29    | 612      |

Compiling, and the binary:

|      | Time (ms) | CPU (ms) | Instr. (G) | Memory (MB) | Binary (kB) |
| ---- | --------- | -------- | ---------- | ----------- | ----------- |
| C    | 93        | 97       | 1.02       | 13.6        | 15          |
| Rust | 200       | 472      | 3.30       | 63.3        | 431         |
| Go   | 70        | 148      | 0.78       | 42.1        | 1,712       |
| Faun | 56        | 56       | 0.61       | 20.7        | 34          |

### everyday/interpreter, 4,000

Running, and the source:

|      | Time (s) | Times | Instr. (G) | RSS (MB) | Lines | Gzip (B) |
| ---- | -------- | ----- | ---------- | -------- | ----- | -------- |
| C    | 1.40     | 1.07  | 23.4       | 2.83     | 150   | 1,567    |
| Rust | 1.84     | 1.40  | 44.1       | 3.14     | 143   | 1,499    |
| Go   | 1.31     | 1.00  | 28.9       | 5.55     | 161   | 1,297    |
| Faun | 2.33     | 1.77  | 62.4       | 0.95     | 81    | 1,377    |

Compiling, and the binary:

|      | Time (ms) | CPU (ms) | Instr. (G) | Memory (MB) | Binary (kB) |
| ---- | --------- | -------- | ---------- | ----------- | ----------- |
| C    | 102       | 107      | 0.76       | 11.4        | 15          |
| Rust | 313       | 427      | 2.22       | 53.3        | 423         |
| Go   | 78        | 161      | 0.70       | 38.7        | 1,725       |
| Faun | 49        | 48       | 0.48       | 18.6        | 36          |

### everyday/primes, 100,000,000

Running, and the source:

|      | Time (s) | Times | Instr. (G) | RSS (MB) | Lines | Gzip (B) |
| ---- | -------- | ----- | ---------- | -------- | ----- | -------- |
| C    | 0.30     | 1.09  | 1.97       | 102      | 23    | 340      |
| Rust | 0.27     | 1.00  | 1.70       | 102      | 22    | 331      |
| Go   | 0.31     | 1.11  | 2.46       | 102      | 37    | 334      |
| Faun | 0.39     | 1.42  | 3.71       | 235      | 13    | 327      |

Compiling, and the binary:

|      | Time (ms) | CPU (ms) | Instr. (G) | Memory (MB) | Binary (kB) |
| ---- | --------- | -------- | ---------- | ----------- | ----------- |
| C    | 46        | 52       | 0.32       | 10.7        | 14          |
| Rust | 163       | 166      | 0.70       | 43.2        | 398         |
| Go   | 71        | 131      | 0.60       | 38.7        | 1,675       |
| Faun | 25        | 25       | 0.21       | 10.8        | 12          |

### everyday/sudoku, 10,000

Running, and the source:

|      | Time (s) | Times | Instr. (G) | RSS (MB) | Lines | Gzip (B) |
| ---- | -------- | ----- | ---------- | -------- | ----- | -------- |
| C    | 0.42     | 1.00  | 3.54       | 2.40     | 28    | 391      |
| Rust | 0.45     | 1.06  | 6.58       | 2.26     | 36    | 436      |
| Go   | 0.51     | 1.21  | 11.13      | 2.75     | 48    | 434      |
| Faun | 0.79     | 1.87  | 17.85      | 5.07     | 34    | 532      |

Compiling, and the binary:

|      | Time (ms) | CPU (ms) | Instr. (G) | Memory (MB) | Binary (kB) |
| ---- | --------- | -------- | ---------- | ----------- | ----------- |
| C    | 50        | 55       | 0.55       | 10.2        | 14          |
| Rust | 148       | 151      | 0.97       | 43.8        | 406         |
| Go   | 65        | 122      | 0.63       | 42.3        | 1,671       |
| Faun | 27        | 27       | 0.24       | 12.1        | 11          |

### everyday/game-of-life, 20,000

Running, and the source:

|      | Time (s) | Times | Instr. (G) | RSS (kB) | Lines | Gzip (B) |
| ---- | -------- | ----- | ---------- | -------- | ----- | -------- |
| C    | 0.26     | 1.00  | 2.40       | 2,265    | 62    | 785      |
| Rust | 0.82     | 3.10  | 9.47       | 2,261    | 56    | 704      |
| Go   | 1.38     | 5.23  | 25.24      | 6,869    | 73    | 633      |
| Faun | 1.49     | 5.63  | 37.29      | 127      | 28    | 511      |

Compiling, and the binary:

|      | Time (ms) | CPU (ms) | Instr. (G) | Memory (MB) | Binary (kB) |
| ---- | --------- | -------- | ---------- | ----------- | ----------- |
| C    | 59        | 63       | 0.55       | 10.6        | 14          |
| Rust | 196       | 328      | 2.01       | 52.9        | 415         |
| Go   | 66        | 131      | 0.67       | 43.7        | 1,675       |
| Faun | 32        | 32       | 0.29       | 13.4        | 18          |

## Benchmarks game

[Benchmarks game](suites/benchmarks-game), as its README says. Measured 2026-12-07 with faun 0.1.0 (6585551). Each language's figures as a multiple of the best's on each program:

Time:

|                | C    | Rust | Go   | Faun |
| -------------- | ---- | ---- | ---- | ---- |
| binary-trees   | 1.51 | 1.06 | 2.91 | 1.00 |
| k-nucleotide   | 1.00 | 2.21 | 2.03 | 3.26 |
| fannkuch-redux | 1.00 | 1.07 | 1.03 | 1.44 |
| n-body         | 1.40 | 1.00 | 2.12 | 1.82 |
| spectral-norm  | 1.00 | 1.47 | 1.50 | 2.23 |
| mean           | 1.16 | 1.30 | 1.81 | 1.80 |

Instructions:

|                | C    | Rust | Go   | Faun |
| -------------- | ---- | ---- | ---- | ---- |
| binary-trees   | 1.23 | 1.46 | 3.11 | 1.00 |
| k-nucleotide   | 1.00 | 2.21 | 1.81 | 3.25 |
| fannkuch-redux | 1.19 | 1.00 | 1.53 | 3.76 |
| n-body         | 1.59 | 1.00 | 2.18 | 3.11 |
| spectral-norm  | 1.00 | 1.84 | 2.11 | 4.49 |
| mean           | 1.18 | 1.43 | 2.09 | 2.80 |

Memory:

|                | C     | Rust  | Go    | Faun  |
| -------------- | ----- | ----- | ----- | ----- |
| binary-trees   | 1.35  | 1.34  | 1.43  | 1.00  |
| k-nucleotide   | 1.00  | 1.24  | 1.70  | 28.51 |
| fannkuch-redux | 37.80 | 36.00 | 24.93 | 1.00  |
| n-body         | 43.62 | 42.08 | 29.08 | 1.00  |
| spectral-norm  | 5.70  | 5.49  | 7.90  | 1.00  |
| mean           | 6.61  | 6.74  | 6.74  | 1.95  |

### benchmarks-game/binary-trees, 21

Running, and the source:

|      | Time (s) | Times | Instr. (G) | RSS (MB) | Lines | Gzip (B) |
| ---- | -------- | ----- | ---------- | -------- | ----- | -------- |
| C    | 7.08     | 1.51  | 118        | 271      | 90    | 650      |
| Rust | 4.98     | 1.06  | 140        | 271      | 38    | 519      |
| Go   | 13.66    | 2.91  | 298        | 288      | 45    | 476      |
| Faun | 4.69     | 1.00  | 96         | 201      | 30    | 474      |

Compiling, and the binary:

|      | Time (ms) | CPU (ms) | Instr. (G) | Memory (MB) | Binary (kB) |
| ---- | --------- | -------- | ---------- | ----------- | ----------- |
| C    | 152       | 158      | 1.98       | 20.0        | 19          |
| Rust | 154       | 156      | 0.65       | 43.5        | 402         |
| Go   | 72        | 135      | 0.61       | 39.1        | 1,675       |
| Faun | 28        | 28       | 0.25       | 11.8        | 17          |

### benchmarks-game/k-nucleotide, 2,500,000

Running, and the source:

|      | Time (s) | Times | Instr. (G) | RSS (MB) | Lines | Gzip (B) |
| ---- | -------- | ----- | ---------- | -------- | ----- | -------- |
| C    | 0.32     | 1.00  | 6.37       | 19       | 135   | 1,484    |
| Rust | 0.70     | 2.21  | 14.07      | 23       | 73    | 931      |
| Go   | 0.64     | 2.03  | 11.55      | 32       | 95    | 910      |
| Faun | 1.03     | 3.26  | 20.72      | 533      | 39    | 785      |

Compiling, and the binary:

|      | Time (ms) | CPU (ms) | Instr. (G) | Memory (MB) | Binary (kB) |
| ---- | --------- | -------- | ---------- | ----------- | ----------- |
| C    | 150       | 155      | 1.64       | 15.0        | 19          |
| Rust | 226       | 494      | 3.57       | 59.8        | 451         |
| Go   | 74        | 166      | 0.79       | 43.4        | 1,696       |
| Faun | 83        | 83       | 0.95       | 21.2        | 33          |

### benchmarks-game/fannkuch-redux, 11

Running, and the source:

|      | Time (s) | Times | Instr. (G) | RSS (kB) | Lines | Gzip (B) |
| ---- | -------- | ----- | ---------- | -------- | ----- | -------- |
| C    | 1.80     | 1.00  | 16.3       | 2,322    | 62    | 504      |
| Rust | 1.94     | 1.07  | 13.7       | 2,212    | 44    | 512      |
| Go   | 1.86     | 1.03  | 20.9       | 1,532    | 59    | 503      |
| Faun | 2.60     | 1.44  | 51.4       | 61       | 36    | 611      |

Compiling, and the binary:

|      | Time (ms) | CPU (ms) | Instr. (G) | Memory (MB) | Binary (kB) |
| ---- | --------- | -------- | ---------- | ----------- | ----------- |
| C    | 63        | 68       | 0.48       | 10.2        | 14          |
| Rust | 191       | 193      | 0.89       | 45.5        | 398         |
| Go   | 74        | 138      | 0.63       | 39.8        | 1,675       |
| Faun | 39        | 39       | 0.38       | 13.5        | 22          |

### benchmarks-game/n-body, 50,000,000

Running, and the source:

|      | Time (s) | Times | Instr. (G) | RSS (kB) | Lines | Gzip (B) |
| ---- | -------- | ----- | ---------- | -------- | ----- | -------- |
| C    | 1.70     | 1.40  | 27.5       | 2,322    | 123   | 1,166    |
| Rust | 1.21     | 1.00  | 17.3       | 2,241    | 159   | 1,493    |
| Go   | 2.57     | 2.12  | 37.6       | 1,548    | 115   | 1,213    |
| Faun | 2.21     | 1.82  | 53.7       | 53       | 89    | 1,510    |

Compiling, and the binary:

|      | Time (ms) | CPU (ms) | Instr. (G) | Memory (MB) | Binary (kB) |
| ---- | --------- | -------- | ---------- | ----------- | ----------- |
| C    | 92        | 98       | 0.76       | 14.4        | 15          |
| Rust | 176       | 178      | 0.91       | 44.7        | 427         |
| Go   | 73        | 138      | 0.62       | 38.5        | 1,680       |
| Faun | 66        | 66       | 0.78       | 16.7        | 16          |

### benchmarks-game/spectral-norm, 5,500

Running, and the source:

|      | Time (s) | Times | Instr. (G) | RSS (MB) | Lines | Gzip (B) |
| ---- | -------- | ----- | ---------- | -------- | ----- | -------- |
| C    | 0.62     | 1.00  | 11.0       | 2.45     | 40    | 378      |
| Rust | 0.91     | 1.47  | 20.3       | 2.36     | 27    | 417      |
| Go   | 0.93     | 1.50  | 23.3       | 3.40     | 59    | 427      |
| Faun | 1.39     | 2.23  | 49.6       | 0.43     | 32    | 491      |

Compiling, and the binary:

|      | Time (ms) | CPU (ms) | Instr. (G) | Memory (MB) | Binary (kB) |
| ---- | --------- | -------- | ---------- | ----------- | ----------- |
| C    | 120       | 126      | 1.06       | 16.9        | 19          |
| Rust | 218       | 220      | 1.01       | 45.1        | 427         |
| Go   | 73        | 137      | 0.63       | 39.1        | 1,675       |
| Faun | 65        | 65       | 0.73       | 17.6        | 22          |

## Goose

[Goose](suites/goose), as its README says. Measured 2026-12-08. Each language's figures as a multiple of the best's on each program:

Time:

|           | C    | C+   | Rust | Rust+ | Goose | Faun  |
| --------- | ---- | ---- | ---- | ----- | ----- | ----- |
| sum       | 1.21 | 1.20 | 1.06 | -     | 1.00  | 2.09  |
| push      | 1.33 | 1.05 | 2.30 | -     | 1.00  | 1.16  |
| strlist   | 1.74 | 1.00 | 2.13 | 1.22  | 1.15  | 5.27  |
| records   | 1.51 | 1.13 | 1.87 | -     | 1.00  | 4.56  |
| tree      | 1.72 | 1.01 | 2.13 | 1.77  | 1.00  | 6.14  |
| interp    | 1.78 | 1.21 | 2.92 | 1.12  | 1.00  | 2.44  |
| graph     | 3.23 | 1.00 | 3.60 | 1.14  | 7.51  | 5.11  |
| words     | 1.47 | 1.14 | 2.02 | 1.33  | 1.00  | 5.40  |
| particles | 1.00 | -    | 1.06 | -     | 1.36  | 3.27  |
| sexp      | 2.70 | 1.11 | 1.90 | 1.16  | 1.00  | 2.73  |
| scene     | 2.37 | 1.03 | 1.97 | 1.00  | 1.15  | 26.09 |
| calc      | 1.74 | 1.00 | 1.87 | 1.08  | 1.39  | 2.41  |
| bintrees  | 6.70 | 1.00 | 8.43 | 1.75  | 1.09  | 3.22  |
| respond   | 2.00 | 1.52 | 2.21 | 1.23  | 1.00  | 4.87  |
| blur      | 1.32 | 1.06 | 1.69 | 1.00  | 1.23  | 26.09 |
| mean      | 1.87 | 1.10 | 2.16 | 1.23  | 1.24  | 4.46  |

Instructions:

|           | C    | C+   | Rust | Rust+ | Goose | Faun  |
| --------- | ---- | ---- | ---- | ----- | ----- | ----- |
| sum       | 1.04 | 1.00 | 1.07 | -     | 1.00  | 4.44  |
| push      | 1.05 | 1.00 | 1.17 | -     | 1.08  | 1.61  |
| strlist   | 1.85 | 1.07 | 2.40 | 1.54  | 1.00  | 4.20  |
| records   | 1.61 | 1.00 | 2.17 | -     | 1.02  | 5.62  |
| tree      | 2.80 | 1.16 | 3.17 | 1.54  | 1.00  | 3.08  |
| interp    | 2.23 | 1.13 | 2.29 | 1.35  | 1.00  | 1.65  |
| graph     | 2.69 | 1.00 | 3.13 | 1.57  | 1.22  | 4.89  |
| words     | 1.68 | 1.03 | 2.62 | 1.78  | 1.00  | 8.93  |
| particles | 1.00 | -    | 1.07 | -     | 1.52  | 3.80  |
| sexp      | 2.09 | 1.00 | 2.31 | 1.11  | 1.20  | 4.09  |
| scene     | 1.52 | 1.17 | 1.46 | 1.00  | 1.22  | 7.35  |
| calc      | 1.98 | 1.12 | 2.17 | 1.13  | 1.00  | 4.35  |
| bintrees  | 7.73 | 1.00 | 9.51 | 1.81  | 1.17  | 2.74  |
| respond   | 2.73 | 2.29 | 2.54 | 1.30  | 1.00  | 6.99  |
| blur      | 1.01 | 1.00 | 1.37 | 1.06  | 1.00  | 44.10 |
| mean      | 1.87 | 1.11 | 2.15 | 1.35  | 1.09  | 4.79  |

Memory:

|           | C     | C+    | Rust  | Rust+ | Goose | Faun  |
| --------- | ----- | ----- | ----- | ----- | ----- | ----- |
| sum       | 2.07  | 2.06  | 2.05  | -     | 2.07  | 1.00  |
| push      | 2.00  | 2.00  | 1.99  | -     | 2.00  | 1.00  |
| strlist   | 2.85  | 1.00  | 3.22  | 1.36  | 1.35  | 9.45  |
| records   | 4.11  | 2.49  | 4.10  | -     | 1.00  | 14.27 |
| tree      | 2.58  | 1.01  | 2.58  | 1.00  | 1.03  | 3.74  |
| interp    | 2.66  | 1.29  | 2.64  | 1.22  | 1.00  | 2.91  |
| graph     | 1.26  | 1.37  | 1.26  | 1.36  | 1.00  | 3.04  |
| words     | 1.00  | 1.81  | 1.67  | 2.01  | 1.27  | 9.19  |
| particles | 1.09  | -     | 1.07  | -     | 1.10  | 1.00  |
| sexp      | 4.76  | 1.78  | 3.84  | 1.78  | 1.00  | 6.75  |
| scene     | 1.34  | 1.02  | 1.36  | 1.01  | 1.00  | 8.33  |
| calc      | 19.00 | 18.93 | 18.23 | 18.23 | 19.93 | 1.00  |
| bintrees  | 2.30  | 1.03  | 2.29  | 1.00  | 1.05  | 1.01  |
| respond   | 19.03 | 18.97 | 18.17 | 18.23 | 19.87 | 1.00  |
| blur      | 1.23  | 1.23  | 1.23  | 1.23  | 1.28  | 1.00  |
| mean      | 2.70  | 2.07  | 2.76  | 2.09  | 1.75  | 2.66  |

### goose/sum, 16,000,000

Running, and the source:

|       | Time (ms) | Times | Instr. (G) | RSS (MB) | Lines | Gzip (B) |
| ----- | --------- | ----- | ---------- | -------- | ----- | -------- |
| C     | 63        | 1.21  | 0.75       | 66.2     | 33    | 409      |
| C+    | 62        | 1.20  | 0.72       | 66.0     | 29    | 379      |
| Rust  | 55        | 1.06  | 0.77       | 65.7     | 35    | 368      |
| Goose | 52        | 1.00  | 0.72       | 66.4     | 17    | 201      |
| Faun  | 108       | 2.09  | 3.20       | 32.0     | 17    | 318      |

Compiling, and the binary:

|       | Time (ms) | CPU (ms) | Instr. (G) | Memory (MB) | Binary (kB) |
| ----- | --------- | -------- | ---------- | ----------- | ----------- |
| C     | 50        | 55       | 0.37       | 9.47        | 14          |
| C+    | 49        | 53       | 0.35       | 9.51        | 14          |
| Rust  | 170       | 171      | 0.83       | 44.39       | 398         |
| Goose | 149       | 157      | 1.37       | 24.46       | 15          |
| Faun  | 25        | 25       | 0.23       | 10.55       | 11          |

### goose/push, 16,000,000

Running, and the source:

|       | Time (ms) | Times | Instr. (G) | RSS (MB) | Lines | Gzip (B) |
| ----- | --------- | ----- | ---------- | -------- | ----- | -------- |
| C     | 83        | 1.33  | 0.61       | 132      | 47    | 562      |
| C+    | 65        | 1.05  | 0.58       | 132      | 43    | 547      |
| Rust  | 143       | 2.30  | 0.68       | 132      | 48    | 445      |
| Goose | 62        | 1.00  | 0.63       | 132      | 22    | 277      |
| Faun  | 72        | 1.16  | 0.94       | 66       | 25    | 351      |

Compiling, and the binary:

|       | Time (ms) | CPU (ms) | Instr. (G) | Memory (MB) | Binary (kB) |
| ----- | --------- | -------- | ---------- | ----------- | ----------- |
| C     | 49        | 53       | 0.42       | 10.03       | 14          |
| C+    | 52        | 56       | 0.40       | 9.53        | 14          |
| Rust  | 168       | 170      | 0.72       | 41.54       | 402         |
| Goose | 145       | 153      | 1.44       | 24.94       | 19          |
| Faun  | 24        | 24       | 0.22       | 10.42       | 13          |

### goose/strlist, 2,000,000

Running, and the source:

|       | Time (ms) | Times | Instr. (G) | RSS (MB) | Lines | Gzip (B) |
| ----- | --------- | ----- | ---------- | -------- | ----- | -------- |
| C     | 114       | 1.74  | 1.52       | 123      | 68    | 748      |
| C+    | 65        | 1.00  | 0.88       | 43       | 61    | 701      |
| Rust  | 139       | 2.13  | 1.97       | 139      | 41    | 468      |
| Rust+ | 80        | 1.22  | 1.26       | 59       | 41    | 459      |
| Goose | 75        | 1.15  | 0.82       | 58       | 25    | 294      |
| Faun  | 344       | 5.27  | 3.46       | 408      | 32    | 462      |

Compiling, and the binary:

|       | Time (ms) | CPU (ms) | Instr. (G) | Memory (MB) | Binary (kB) |
| ----- | --------- | -------- | ---------- | ----------- | ----------- |
| C     | 61        | 65       | 0.50       | 9.48        | 14          |
| C+    | 60        | 64       | 0.51       | 9.49        | 14          |
| Rust  | 209       | 210      | 1.06       | 44.06       | 406         |
| Rust+ | 195       | 196      | 0.99       | 43.67       | 402         |
| Goose | 170       | 186      | 1.69       | 25.74       | 19          |
| Faun  | 27        | 26       | 0.25       | 11.51       | 15          |

### goose/records, 4,000,000

Running, and the source:

|       | Time (ms) | Times | Instr. (G) | RSS (MB) | Lines | Gzip (B) |
| ----- | --------- | ----- | ---------- | -------- | ----- | -------- |
| C     | 154       | 1.51  | 0.95       | 162      | 84    | 912      |
| C+    | 115       | 1.13  | 0.59       | 98       | 77    | 856      |
| Rust  | 191       | 1.87  | 1.28       | 162      | 74    | 681      |
| Goose | 102       | 1.00  | 0.60       | 39       | 52    | 500      |
| Faun  | 465       | 4.56  | 3.32       | 563      | 44    | 629      |

Compiling, and the binary:

|       | Time (ms) | CPU (ms) | Instr. (G) | Memory (MB) | Binary (kB) |
| ----- | --------- | -------- | ---------- | ----------- | ----------- |
| C     | 68        | 72       | 0.64       | 10.5        | 14          |
| C+    | 81        | 87       | 0.57       | 10.1        | 14          |
| Rust  | 196       | 200      | 0.87       | 42.4        | 406         |
| Goose | 188       | 196      | 1.81       | 26.6        | 19          |
| Faun  | 34        | 34       | 0.30       | 13.1        | 19          |

### goose/tree, 20

Running, and the source:

|       | Time (ms) | Times | Instr. (G) | RSS (MB) | Lines | Gzip (B) |
| ----- | --------- | ----- | ---------- | -------- | ----- | -------- |
| C     | 51        | 1.72  | 0.99       | 69       | 47    | 525      |
| C+    | 30        | 1.01  | 0.41       | 27       | 46    | 550      |
| Rust  | 64        | 2.13  | 1.13       | 69       | 55    | 536      |
| Rust+ | 53        | 1.77  | 0.55       | 27       | 64    | 618      |
| Goose | 30        | 1.00  | 0.35       | 28       | 28    | 384      |
| Faun  | 183       | 6.14  | 1.09       | 101      | 23    | 416      |

Compiling, and the binary:

|       | Time (ms) | CPU (ms) | Instr. (G) | Memory (MB) | Binary (kB) |
| ----- | --------- | -------- | ---------- | ----------- | ----------- |
| C     | 84        | 85       | 0.93       | 11.36       | 19          |
| C+    | 59        | 64       | 0.51       | 9.45        | 14          |
| Rust  | 145       | 145      | 0.63       | 40.53       | 402         |
| Rust+ | 150       | 150      | 0.69       | 41.25       | 402         |
| Goose | 166       | 175      | 1.61       | 25.36       | 19          |
| Faun  | 23        | 22       | 0.21       | 10.74       | 12          |

### goose/interp, 20

Running, and the source:

|       | Time (ms) | Times | Instr. (M) | RSS (MB) | Lines | Gzip (B) |
| ----- | --------- | ----- | ---------- | -------- | ----- | -------- |
| C     | 8.87      | 1.78  | 177        | 11.76    | 73    | 700      |
| C+    | 6.03      | 1.21  | 90         | 5.69     | 63    | 739      |
| Rust  | 14.55     | 2.92  | 182        | 11.65    | 61    | 619      |
| Rust+ | 5.61      | 1.12  | 107        | 5.41     | 64    | 665      |
| Goose | 4.99      | 1.00  | 80         | 4.42     | 35    | 467      |
| Faun  | 12.17     | 2.44  | 132        | 12.86    | 38    | 539      |

Compiling, and the binary:

|       | Time (ms) | CPU (ms) | Instr. (G) | Memory (MB) | Binary (kB) |
| ----- | --------- | -------- | ---------- | ----------- | ----------- |
| C     | 59        | 63       | 0.56       | 10.5        | 14          |
| C+    | 59        | 63       | 0.57       | 10.8        | 14          |
| Rust  | 129       | 131      | 0.68       | 41.6        | 402         |
| Rust+ | 141       | 140      | 0.71       | 42.4        | 402         |
| Goose | 169       | 177      | 1.77       | 26.9        | 19          |
| Faun  | 21        | 21       | 0.21       | 10.8        | 13          |

### goose/graph, 500,000

Running, and the source:

|       | Time (ms) | Times | Instr. (G) | RSS (MB) | Lines | Gzip (B) |
| ----- | --------- | ----- | ---------- | -------- | ----- | -------- |
| C     | 376       | 3.23  | 0.78       | 54       | 59    | 710      |
| C+    | 116       | 1.00  | 0.29       | 58       | 60    | 722      |
| Rust  | 418       | 3.60  | 0.91       | 53       | 56    | 603      |
| Rust+ | 133       | 1.14  | 0.46       | 58       | 71    | 702      |
| Goose | 873       | 7.51  | 0.36       | 42       | 58    | 578      |
| Faun  | 593       | 5.11  | 1.42       | 129      | 30    | 599      |

Compiling, and the binary:

|       | Time (ms) | CPU (ms) | Instr. (G) | Memory (MB) | Binary (kB) |
| ----- | --------- | -------- | ---------- | ----------- | ----------- |
| C     | 216       | 88       | 0.42       | 9.41        | 14          |
| C+    | 169       | 99       | 0.51       | 9.58        | 14          |
| Rust  | 565       | 338      | 1.04       | 44.35       | 406         |
| Rust+ | 598       | 306      | 1.06       | 43.81       | 406         |
| Goose | 731       | 321      | 1.62       | 27.12       | 19          |
| Faun  | 135       | 52       | 0.30       | 12.00       | 17          |

### goose/words, 4,000,000

Running, and the source:

|       | Time (s) | Times | Instr. (G) | RSS (MB) | Lines | Gzip (B) |
| ----- | -------- | ----- | ---------- | -------- | ----- | -------- |
| C     | 0.71     | 1.47  | 1.64       | 88       | 77    | 913      |
| C+    | 0.55     | 1.14  | 1.01       | 158      | 95    | 1,072    |
| Rust  | 0.97     | 2.02  | 2.56       | 146      | 51    | 617      |
| Rust+ | 0.64     | 1.33  | 1.74       | 177      | 82    | 841      |
| Goose | 0.48     | 1.00  | 0.98       | 111      | 36    | 422      |
| Faun  | 2.61     | 5.40  | 8.74       | 806      | 32    | 535      |

Compiling, and the binary:

|       | Time (ms) | CPU (ms) | Instr. (G) | Memory (MB) | Binary (kB) |
| ----- | --------- | -------- | ---------- | ----------- | ----------- |
| C     | 128       | 133      | 1.30       | 15.2        | 19          |
| C+    | 80        | 81       | 0.73       | 11.3        | 15          |
| Rust  | 213       | 349      | 1.96       | 50.9        | 410         |
| Rust+ | 188       | 239      | 1.32       | 46.9        | 406         |
| Goose | 275       | 295      | 3.04       | 34.2        | 27          |
| Faun  | 37        | 36       | 0.40       | 12.8        | 23          |

### goose/particles, 1,000,000

Running, and the source:

|       | Time (ms) | Times | Instr. (G) | RSS (MB) | Lines | Gzip (B) |
| ----- | --------- | ----- | ---------- | -------- | ----- | -------- |
| C     | 158       | 1.00  | 3.29       | 26.1     | 56    | 651      |
| Rust  | 168       | 1.06  | 3.51       | 25.8     | 77    | 674      |
| Goose | 215       | 1.36  | 5.01       | 26.4     | 37    | 414      |
| Faun  | 517       | 3.27  | 12.51      | 24.1     | 44    | 673      |

Compiling, and the binary:

|       | Time (ms) | CPU (ms) | Instr. (G) | Memory (MB) | Binary (kB) |
| ----- | --------- | -------- | ---------- | ----------- | ----------- |
| C     | 310       | 85       | 0.42       | 9.48        | 14          |
| Rust  | 537       | 252      | 0.74       | 43.81       | 398         |
| Goose | 166       | 176      | 1.58       | 25.94       | 19          |
| Faun  | 72        | 71       | 0.65       | 15.02       | 17          |

### goose/sexp, 100,000

Running, and the source:

|       | Time (s) | Times | Instr. (G) | RSS (MB) | Lines | Gzip (B) |
| ----- | -------- | ----- | ---------- | -------- | ----- | -------- |
| C     | 1.22     | 2.70  | 6.07       | 625      | 150   | 1,492    |
| C+    | 0.50     | 1.11  | 2.90       | 233      | 142   | 1,500    |
| Rust  | 0.86     | 1.90  | 6.70       | 503      | 172   | 1,364    |
| Rust+ | 0.52     | 1.16  | 3.22       | 233      | 165   | 1,389    |
| Goose | 0.45     | 1.00  | 3.48       | 131      | 98    | 1,046    |
| Faun  | 1.24     | 2.73  | 11.86      | 885      | 67    | 1,033    |

Compiling, and the binary:

|       | Time (ms) | CPU (ms) | Instr. (G) | Memory (MB) | Binary (kB) |
| ----- | --------- | -------- | ---------- | ----------- | ----------- |
| C     | 156       | 160      | 2.09       | 20.0        | 23          |
| C+    | 142       | 145      | 1.65       | 17.4        | 19          |
| Rust  | 187       | 188      | 1.11       | 45.0        | 406         |
| Rust+ | 179       | 181      | 1.05       | 44.2        | 406         |
| Goose | 232       | 249      | 2.73       | 30.9        | 27          |
| Faun  | 28        | 28       | 0.31       | 12.7        | 19          |

### goose/scene, 14

Running, and the source:

|       | Time (ms) | Times | Instr. (G) | RSS (MB) | Lines | Gzip (B) |
| ----- | --------- | ----- | ---------- | -------- | ----- | -------- |
| C     | 118       | 2.37  | 1.06       | 43       | 101   | 1,258    |
| C+    | 51        | 1.03  | 0.81       | 33       | 92    | 1,202    |
| Rust  | 98        | 1.97  | 1.02       | 44       | 140   | 1,159    |
| Rust+ | 50        | 1.00  | 0.70       | 32       | 138   | 1,194    |
| Goose | 57        | 1.15  | 0.85       | 32       | 70    | 897      |
| Faun  | 1,298     | 26.09 | 5.11       | 268      | 78    | 1,187    |

Compiling, and the binary:

|       | Time (ms) | CPU (ms) | Instr. (G) | Memory (MB) | Binary (kB) |
| ----- | --------- | -------- | ---------- | ----------- | ----------- |
| C     | 134       | 140      | 1.56       | 13.3        | 19          |
| C+    | 113       | 118      | 0.99       | 11.8        | 19          |
| Rust  | 157       | 159      | 0.94       | 45.4        | 406         |
| Rust+ | 185       | 187      | 0.88       | 45.7        | 406         |
| Goose | 226       | 239      | 2.39       | 29.6        | 23          |
| Faun  | 62        | 62       | 0.69       | 17.7        | 29          |

### goose/calc, 400,000

Running, and the source:

|       | Time (ms) | Times | Instr. (G) | RSS (kB) | Lines | Gzip (B) |
| ----- | --------- | ----- | ---------- | -------- | ----- | -------- |
| C     | 186       | 1.74  | 2.17       | 2,335    | 197   | 1,716    |
| C+    | 107       | 1.00  | 1.22       | 2,327    | 188   | 1,721    |
| Rust  | 200       | 1.87  | 2.38       | 2,241    | 226   | 1,594    |
| Rust+ | 116       | 1.08  | 1.24       | 2,241    | 237   | 1,684    |
| Goose | 148       | 1.39  | 1.10       | 2,449    | 152   | 1,321    |
| Faun  | 257       | 2.41  | 4.77       | 123      | 127   | 1,556    |

Compiling, and the binary:

|       | Time (ms) | CPU (ms) | Instr. (G) | Memory (MB) | Binary (kB) |
| ----- | --------- | -------- | ---------- | ----------- | ----------- |
| C     | 138       | 143      | 1.60       | 15.5        | 23          |
| C+    | 128       | 130      | 1.00       | 12.4        | 19          |
| Rust  | 211       | 215      | 1.09       | 44.9        | 406         |
| Rust+ | 216       | 218      | 1.07       | 45.8        | 406         |
| Goose | 231       | 245      | 2.33       | 29.6        | 27          |
| Faun  | 37        | 37       | 0.35       | 13.3        | 20          |

### goose/bintrees, 17

Running, and the source:

|       | Time (ms) | Times | Instr. (G) | RSS (MB) | Lines | Gzip (B) |
| ----- | --------- | ----- | ---------- | -------- | ----- | -------- |
| C     | 191       | 6.70  | 5.91       | 19.10    | 49    | 524      |
| C+    | 29        | 1.00  | 0.77       | 8.58     | 58    | 685      |
| Rust  | 241       | 8.43  | 7.27       | 19.00    | 50    | 480      |
| Rust+ | 50        | 1.75  | 1.38       | 8.29     | 55    | 562      |
| Goose | 31        | 1.09  | 0.89       | 8.73     | 37    | 411      |
| Faun  | 92        | 3.22  | 2.09       | 8.37     | 24    | 399      |

Compiling, and the binary:

|       | Time (ms) | CPU (ms) | Instr. (G) | Memory (MB) | Binary (kB) |
| ----- | --------- | -------- | ---------- | ----------- | ----------- |
| C     | 104       | 108      | 1.30       | 14.5        | 19          |
| C+    | 118       | 123      | 1.29       | 13.6        | 19          |
| Rust  | 132       | 134      | 0.65       | 41.7        | 402         |
| Rust+ | 158       | 161      | 0.71       | 41.8        | 402         |
| Goose | 173       | 186      | 1.80       | 26.5        | 19          |
| Faun  | 21        | 21       | 0.21       | 11.5        | 15          |

### goose/respond, 400,000

Running, and the source:

|       | Time (ms) | Times | Instr. (G) | RSS (kB) | Lines | Gzip (B) |
| ----- | --------- | ----- | ---------- | -------- | ----- | -------- |
| C     | 229       | 2.00  | 4.98       | 2,339    | 139   | 1,434    |
| C+    | 175       | 1.52  | 4.17       | 2,331    | 109   | 1,102    |
| Rust  | 253       | 2.21  | 4.63       | 2,232    | 125   | 1,073    |
| Rust+ | 141       | 1.23  | 2.36       | 2,241    | 89    | 869      |
| Goose | 115       | 1.00  | 1.82       | 2,441    | 100   | 983      |
| Faun  | 559       | 4.87  | 12.73      | 123      | 55    | 967      |

Compiling, and the binary:

|       | Time (ms) | CPU (ms) | Instr. (G) | Memory (MB) | Binary (kB) |
| ----- | --------- | -------- | ---------- | ----------- | ----------- |
| C     | 174       | 178      | 2.53       | 20.8        | 23          |
| C+    | 168       | 174      | 2.35       | 22.0        | 23          |
| Rust  | 197       | 199      | 1.33       | 46.2        | 406         |
| Rust+ | 195       | 197      | 1.25       | 43.5        | 406         |
| Goose | 219       | 231      | 2.39       | 31.5        | 19          |
| Faun  | 34        | 34       | 0.42       | 15.2        | 21          |

### goose/blur, 2,048

Running, and the source:

|       | Time (ms) | Times | Instr. (G) | RSS (MB) | Lines | Gzip (B) |
| ----- | --------- | ----- | ---------- | -------- | ----- | -------- |
| C     | 22        | 1.32  | 0.37       | 10.41    | 43    | 512      |
| C+    | 18        | 1.06  | 0.37       | 10.41    | 46    | 568      |
| Rust  | 28        | 1.69  | 0.50       | 10.39    | 53    | 535      |
| Rust+ | 17        | 1.00  | 0.39       | 10.40    | 56    | 610      |
| Goose | 20        | 1.23  | 0.37       | 10.83    | 32    | 344      |
| Faun  | 432       | 26.09 | 16.19      | 8.45     | 30    | 531      |

Compiling, and the binary:

|       | Time (ms) | CPU (ms) | Instr. (G) | Memory (MB) | Binary (kB) |
| ----- | --------- | -------- | ---------- | ----------- | ----------- |
| C     | 67        | 71       | 0.71       | 11.1        | 14          |
| C+    | 82        | 88       | 0.77       | 11.9        | 14          |
| Rust  | 167       | 170      | 0.89       | 42.6        | 406         |
| Rust+ | 177       | 179      | 0.89       | 42.9        | 402         |
| Goose | 214       | 216      | 2.31       | 31.7        | 19          |
| Faun  | 29        | 29       | 0.28       | 11.8        | 15          |
