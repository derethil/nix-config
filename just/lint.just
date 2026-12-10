# Run all linters and format checks, then evaluate the flake
check: lint
    nix flake check --all-systems

# Run all linters and format checks
lint:
    statix check --ignore .direnv .
    fd -e nix | xargs deadnix --fail
    pedantix --check $(fd -e nix)

# Auto-fix statix warnings and reformat with pedantix
fix:
    statix fix --ignore .direnv .
    pedantix $(fd -e nix)
