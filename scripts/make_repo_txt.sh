#!/usr/bin/env bash
# Writes the GitHub link needed for Teams, based on the project's existing origin.
set -euo pipefail
REMOTE="$(git remote get-url origin)"
case "$REMOTE" in
  git@github.com:*) URL="https://github.com/${REMOTE#git@github.com:}" ;;
  https://github.com/*) URL="$REMOTE" ;;
  *) echo "Origin is not a GitHub remote: $REMOTE" >&2; exit 1 ;;
esac
URL="${URL%.git}"
printf '%s\n' "$URL" > repo.txt
cat repo.txt
