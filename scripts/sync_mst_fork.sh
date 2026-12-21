#!/usr/bin/env bash
# Sync the MST fork branch with upstream/main and verify the MST integration.
#
# Usage:
#   scripts/sync_mst_fork.sh          # sync + test, do not push
#   PUSH=1 scripts/sync_mst_fork.sh   # also push origin/feat/mst-integration
set -euo pipefail

BRANCH="${MST_BRANCH:-feat/mst-integration}"
UPSTREAM_REMOTE="${UPSTREAM_REMOTE:-upstream}"
UPSTREAM_BRANCH="${UPSTREAM_BRANCH:-main}"
PUSH="${PUSH:-0}"

ROOT="$(git rev-parse --show-toplevel)"
cd "$ROOT"

if [[ -n "$(git status --porcelain)" ]]; then
  echo "Working tree is dirty; commit or stash first." >&2
  exit 1
fi

if [[ "$(git rev-parse --abbrev-ref HEAD)" != "$BRANCH" ]]; then
  git switch "$BRANCH"
fi

git fetch "$UPSTREAM_REMOTE" "$UPSTREAM_BRANCH"
git fetch origin "$BRANCH"

ahead="$(git rev-list --count "$UPSTREAM_REMOTE/$UPSTREAM_BRANCH..HEAD")"
behind="$(git rev-list --count "HEAD..$UPSTREAM_REMOTE/$UPSTREAM_BRANCH")"
echo "MST branch: $ahead ahead, $behind behind $UPSTREAM_REMOTE/$UPSTREAM_BRANCH"

if [[ "$behind" -gt 0 ]]; then
  if ! git merge --no-edit "$UPSTREAM_REMOTE/$UPSTREAM_BRANCH"; then
    echo
    echo "Merge stopped on conflicts. Resolve them, then run:"
    echo "  git add <resolved files> && git commit --no-edit"
    echo "  scripts/sync_mst_fork.sh"
    exit 1
  fi
fi

uv run --no-sync pytest tests/tools/test_search_tools.py tests/webui/test_settings_api.py -q
uv run --no-sync ruff check \
  nanobot/agent/tools/web.py \
  nanobot/agent/tools/web_config.py \
  nanobot/webui/settings_capabilities.py \
  tests/tools/test_search_tools.py \
  tests/webui/test_settings_api.py

if [[ "$PUSH" == "1" ]]; then
  git push origin "$BRANCH"
else
  echo "Not pushed. Run with PUSH=1 to push to origin/$BRANCH."
fi
