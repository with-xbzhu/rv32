#!/bin/bash

set -e

# Commit message
COMMIT_MSG="add c_boot test"

# Excluded files and directories
EXCLUDES=(
    "/.vscode/"
    "git_push.sh"
    "/sim/build/"
    "/sim/logs/"
    "/sim/vcs/"
    "/sim/waves/"
    "/sim/hex/"
)

cd "$(git rev-parse --show-toplevel)"

# Configure exclusions
EXCLUDE_FILE="$(git rev-parse --git-dir)/info/exclude"

mkdir -p "$(dirname "$EXCLUDE_FILE")"
touch "$EXCLUDE_FILE"

for path in "${EXCLUDES[@]}"; do
    if ! grep -Fxq "$path" "$EXCLUDE_FILE"; then
        printf '\n%s\n' "$path" >> "$EXCLUDE_FILE"
    fi
done

# Add and commit
git add -A

if git diff --cached --quiet; then
    echo "No changes to commit."
    exit 0
fi

git commit -m "$COMMIT_MSG"
git push