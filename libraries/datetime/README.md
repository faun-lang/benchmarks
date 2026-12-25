# Dates and times

Compares Faun's [datetime](https://github.com/faun-lang/datetime) with [jiff](https://docs.rs/jiff).

Each case reads 2,000 lines, of random moments from 2000 to 2029. Round `r` leaves out the first `r`, so that no two rounds do the same work:

- **`convert`** parses a moment in UTC as RFC 3339 has it, and writes it with New York's offset.
- **`log`** parses a web server's `19/Jun/2024:15:30:00 -0700` by a pattern, and adds up the moments.
- **`schedule`** parses a date and time without an offset, finds the moment when New York's clocks show it, and adds up the moments.
- **`header`** writes a moment in Berlin by the pattern `%a, %d %b %Y %H:%M:%S %z`.
- **`invoice`** parses a date, adds a month, and adds up its last day of the month, day of the week, week of the year and days since 2000.
- **`age`** finds the months, days and time in New York from each moment to the next line's.

The cases that write add up a byte of each text.
