#!/bin/bash
# Prints the build number: 89, the number of the pull request that was merged last when the
# counting began, plus one for every pull request merged to main since then (product owner,
# 2026-12-27). A pull request is one commit on main, however it is merged, except by rebase.
# On another branch it is the number of the main that the branch started from.
# Nothing is stored, so there is no number to change by hand. Needs the whole history.
set -euo pipefail

base_number=89
base_commit=5755aa22fd17a046a37bd1e1f751c5e4ec487d80

cd "$(dirname "$0")/.."
on_main="$(git merge-base HEAD origin/main)"
git merge-base --is-ancestor "$base_commit" "$on_main"
echo $((base_number + $(git rev-list --count --first-parent "$base_commit..$on_main")))
