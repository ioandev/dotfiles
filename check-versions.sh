#!/bin/bash

set -e

for pkg in gimp niri; do
    if command -v pacman &>/dev/null && pacman -Q "$pkg" &>/dev/null; then
        pacman -Q "$pkg"
    elif command -v "$pkg" &>/dev/null; then
        "$pkg" --version | head -n 1
    else
        echo "$pkg: not installed"
    fi
done
