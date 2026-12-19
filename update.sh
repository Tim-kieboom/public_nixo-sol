#!/usr/bin/env bash
# Usage: ./update.sh [flake-input] [flake-input]
# Example1: ./update.sh nixpkgs
# Example2: ./update.sh trcode Soltop
set -e

input="${1:-}"

echo "Updating Nix flake inputs..."
if [[ $# -gt 0 ]]; then
  sudo nix flake update "$@"
else
  sudo nix flake update
fi

./rebuild.sh