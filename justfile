set dotenv-load
set lazy

# Display available recipes
default:
    just --list --unsorted

alias fmt := format

# Format the code and docs
format:
    just --fmt
    dprint fmt
    fd -e nix -X nixfmt
    fd -e rs -X rustfmt --edition 2024
    fd -e go -X gofmt -w
    # The trailing `.` is required: with no path, ripgrep reads stdin when
    # stdin is not a TTY and blocks forever instead of searching the tree.
    rg -l '[^\n]\z' --multiline . | xargs -r sed -i -e '$a\\'

# Check formatting without changing files
check:
    just --fmt --check
    dprint check
    @fd -e md --hidden -E .git -X awk '/^[[:space:]]*[|]/ && length($0) > 80 {print FILENAME ":" FNR ": table row is " length($0) " chars (>80)"; bad=1} END {exit bad}'
    fd -e nix -X nixfmt --check
    fd -e rs -X rustfmt --edition 2024 --check
    test -z "$(fd -e go -X gofmt -l)"
    ! rg -l '[^\n]\z' --multiline .

# Build every program and check what it prints; `--only` picks a program, a suite or a playlist
test *args:
    python3 -B test_bench.py
    python3 bench.py check {{ args }}

# Measure at small sizes without waiting for quiet and print the report, for trying a change here
quick *args:
    python3 bench.py run --quick --noisy --runs 3 --compiles 2 -o build/quick.json {{ args }}
    python3 bench.py report build/quick.json

# Measure at full size while the machine is quiet, add the run to results/, and write RESULTS.md; `--only SUITE` measures one suite
bench *args:
    python3 bench.py run -o build/full.json {{ args }}
    mkdir -p results
    cp build/full.json results/$(date -u +%Y-%m-%d-%H%M)-$FAUN_REVISION.json
    python3 bench.py report > RESULTS.md
    dprint fmt

# What changed in Faun's programs in the newest run, or between the two results given
compare *results:
    @python3 bench.py compare {{ results }}

# The first port in 3000-3050 that nothing answers on at 127.0.0.1, whoever
# runs it: a listener there or on every address stops a server binding it.
free_port := `bash -c 'for p in {3000..3050}; do (exec 3<>/dev/tcp/127.0.0.1/$p) 2>/dev/null || { echo $p; exit; }; done'`

# Build the site of the latest published results, or of the file given, in build/site
site *results:
    python3 site_data.py {{ results }}
    zola --root site build --force --output-dir build/site

# Serve the site until interrupted, on a free port or the one given, redrawing when it changes
serve port=free_port *results:
    python3 site_data.py {{ results }}
    zola --root site serve --port {{ port }} --base-url / --no-port-append

# Count what a Faun compiler does, for the history: the newest, or the commit given
history commit="":
    nix develop .#history --override-input faun github:faun-lang/faun/{{ commit }} --no-write-lock-file --command python3 history.py

# Move to the newest Faun
update-faun:
    nix flake update faun

# Move to the newest Goose, whose programs in suites/goose/ are copies to bring up to date by hand
update-goose:
    nix flake update goose
