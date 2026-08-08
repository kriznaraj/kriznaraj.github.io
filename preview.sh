#!/usr/bin/env bash
# Build the site and serve it locally:
#   http://localhost:4000/                        -> profile
#   http://localhost:4000/engineering-portfolio/  -> case studies
#
# This is a one-shot build. While actively editing, prefer `jekyll serve`,
# which rebuilds on save.
set -euo pipefail

PORT="${PORT:-4000}"
OUT="$(mktemp -d)"

export PATH="$HOME/.gem/ruby/2.6.0/bin:$PATH"

if ! command -v jekyll >/dev/null; then
  echo "jekyll not found. Install with: gem install jekyll -v 3.9.5 --user-install" >&2
  exit 1
fi

echo "building..."
jekyll build -d "$OUT" -q

trap 'rm -rf "$OUT"' EXIT
echo
echo "  profile    http://localhost:$PORT/"
echo "  portfolio  http://localhost:$PORT/engineering-portfolio/"
echo "  ctrl-c to stop"
echo
cd "$OUT" && python3 -m http.server "$PORT" >/dev/null 2>&1
