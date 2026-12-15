set dotenv-load
set lazy

# Display available recipes
default:
    just --list --unsorted

alias fmt := format

# Format the code and docs, and name any table row too long to format
format:
    just --fmt
    dprint fmt
    fd -e nix -X nixfmt
    fd -e rs -X rustfmt --edition 2024
    fd -e go -X gofmt -w
    fd -e zig -X zig fmt
    # The trailing `.` is required: with no path, ripgrep reads stdin when
    # stdin is not a TTY and blocks forever instead of searching the tree.
    rg -l '[^\n]\z' --multiline . | xargs -r sed -i -e '$a\\'
    @fd -e md --hidden -E .git -X awk '/^[[:space:]]*[|]/ && length($0) > 80 {print FILENAME ":" FNR ": table row is " length($0) " chars (>80)"; bad=1} END {exit bad}'

# What `just format` would change, and table rows too long to format. Hidden:
# CI and the pre-commit hook run it.
[private]
check:
    just --fmt --check
    dprint check
    @fd -e md --hidden -E .git -X awk '/^[[:space:]]*[|]/ && length($0) > 80 {print FILENAME ":" FNR ": table row is " length($0) " chars (>80)"; bad=1} END {exit bad}'
    fd -e nix -X nixfmt --check
    fd -e rs -X rustfmt --edition 2024 --check
    test -z "$(fd -e go -X gofmt -l)"
    fd -e zig -X zig fmt --check
    ! rg -l '[^\n]\z' --multiline .

# Build every program, or those named, and check what it prints
test *names:
    python3 -B test_bench.py
    python3 bench.py check {{ names }}

# Measure at full size, or what is named, while the machine is quiet, add the run to results/, and write RESULTS.md
bench *names:
    python3 bench.py run {{ names }}
    python3 bench.py report > RESULTS.md
    dprint fmt
