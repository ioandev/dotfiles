#!/bin/bash

# Ioan's Foliate - the e-book reader, built from the personal fork (github.com/ioandev/foliate).
#
# Installed for this user only, in ~/.local, so it needs no sudo. Its packages are in the
# `reading` group of .chezmoidata/machine.yaml. It copies the books, notes and progress of
# the original Foliate the first time it's opened.
#
# chezmoi runs this again only when this file changes. So after pushing to the fork, put the
# new commit in WANT below: then every machine gets it with its next `chezmoi update`. Or
# get it right away on one machine: ~/.local/share/chezmoi/recipes/ioans-foliate.sh
# To remove it: ninja -C <checkout>/build uninstall
#
# Env overrides: FOLIATE_REPO (the checkout), FOLIATE_BRANCH

set -e

. /etc/os-release 2>/dev/null || true

# The oldest version that's good enough. It's always the newest one that gets installed.
WANT=e0481d792c0bc94da438b2684712eff591cbc87c

BRANCH="${FOLIATE_BRANCH:-ioans-foliate}"
PREFIX="$HOME/.local"

if [[ "$ID" != "manjaro" ]] && [[ "$ID_LIKE" != *"arch"* ]]; then
    echo "Ioan's Foliate is only wired up for Arch-based distros; skipping." >&2
    echo "Dependencies for other distros: https://github.com/ioandev/foliate#run-time-dependencies" >&2
    exit 0
fi

# ---------------------------------------------------------------- checkout

# Checkouts live in /repos on some machines, and in ~/Documents/repos on the others.
if [ -d /repos ]; then REPOS_ROOT=/repos; else REPOS_ROOT="$HOME/Documents/repos"; fi
REPO="${FOLIATE_REPO:-$REPOS_ROOT/foliate}"

# The SSH alias is needed for pushing; without it, clone over HTTPS, which is read-only.
if grep -qs 'Host github-ioandev' "$HOME/.ssh/config"; then
    URL=git@github-ioandev:ioandev/foliate.git
else
    URL=https://github.com/ioandev/foliate.git
fi

if [ ! -e "$REPO/.git" ]; then
    echo "Cloning foliate into $REPO..."
    mkdir -p "$(dirname "$REPO")"
    git clone --branch "$BRANCH" --recurse-submodules "$URL" "$REPO"
else
    echo "foliate already present at $REPO; fetching..."
    git -C "$REPO" fetch --prune origin
    git -C "$REPO" checkout "$BRANCH"
    # Follow the fork. Local commits or edits are never thrown away: then it stays where it is.
    git -C "$REPO" merge --ff-only "origin/$BRANCH" || \
        echo "warning: $REPO has local work on $BRANCH; using it as it is" >&2
    git -C "$REPO" submodule update --init
fi

if ! git -C "$REPO" merge-base --is-ancestor "$WANT" HEAD 2>/dev/null; then
    echo "warning: $REPO doesn't have ${WANT:0:7} yet, so this isn't the newest version" >&2
fi

# ---------------------------------------------------------------- build + install

echo "Building Ioan's Foliate..."
cd "$REPO"
if [ -f build/build.ninja ]; then
    meson setup --reconfigure build --prefix "$PREFIX"
else
    meson setup build --prefix "$PREFIX"
fi
ninja -C build install

# ~/.local/bin isn't always in the PATH of the program that starts it, like the app launcher.
sed -i "s|^Exec=ioans-foliate|Exec=$PREFIX/bin/ioans-foliate|" \
    "$PREFIX/share/applications/dev.ioan.Foliate.desktop"

echo "Ioan's Foliate $(git rev-parse --short HEAD) is installed. Open it from the launcher, or run ioans-foliate."
