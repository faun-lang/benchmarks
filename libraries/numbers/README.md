# Numbers

Compares Faun's [numbers](https://github.com/faun-lang/numbers) with [bigdecimal](https://docs.rs/bigdecimal) and, for fractions, [num-rational](https://docs.rs/num-rational).

- **`ledger`** reads a price, a quantity and a tax rate from each line, multiplies them, rounds each total to two places and adds the round's number of cents. It prints the sum of the totals.
- **`convert`** reads an amount and an exchange rate from each line and divides them, to two places. It prints the sum of the quotients.
- **`long-text`** reads two numbers of a thousand digits from each line, adds them and the round's number, and writes the sum. It prints the number of bytes written and the sum of the last bytes.
- **`pi-1000`, `pi-10000`** compute pi with the Gauss–Legendre method to the number of places in the input, and one more place each round. They print the last value.
- **`harmonic`** adds one over each number up to the input's, starting one later each round. It prints the length of the last sum.

Ties are rounded to even. `inputs.py` prints the inputs.

Rust's `/` keeps a hundred digits of a quotient, which `convert` then rounds. Pi needs more, so its program multiplies by `inverse_with_context`. Faun's program names the places in the division.
