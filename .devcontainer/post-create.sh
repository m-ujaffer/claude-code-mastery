#!/usr/bin/env bash
# Runs once when the Codespace is created. Safe to re-run by hand:
#   bash .devcontainer/post-create.sh
set -euo pipefail

# PyPI downloads occasionally fail. Be gentle and patient with the network:
# - UV_HTTP_TIMEOUT: longer *read* timeout for slow transfers (it does not change
#   the connect timeout, so "client error (Connect) ... timed out" needs the
#   fewer-parallel-downloads and retry settings, or scripts/netcheck.sh)
# - UV_CONCURRENT_DOWNLOADS: fewer parallel connections, which some networks drop
# - UV_HTTP_RETRIES: more retries per file
export UV_HTTP_TIMEOUT="${UV_HTTP_TIMEOUT:-120}"
export UV_CONCURRENT_DOWNLOADS="${UV_CONCURRENT_DOWNLOADS:-4}"
export UV_HTTP_RETRIES="${UV_HTTP_RETRIES:-6}"

retry() {  # two attempts: uv already retries each file internally
  local attempt
  for attempt in 1 2; do
    if "$@"; then
      return 0
    fi
    if [ "$attempt" -lt 2 ]; then
      echo "  ...attempt $attempt failed, retrying in 10 seconds"
      sleep 10
    fi
  done
  return 1
}

echo "==> Installing uv (Python package manager)"
if ! command -v uv >/dev/null 2>&1; then
  pipx install uv || python3 -m pip install --user uv
fi

echo "==> Installing course dependencies with uv"
if retry uv sync; then
  echo "==> Installing Week 4 and Week 6 packages (MCP, Claude Agent SDK)"
  if ! retry uv sync --all-groups; then
    cat <<'MSG'

  The optional Week 4/6 packages did not download. You don't need them until Week 4.
  Install them later with:   uv sync --all-groups

MSG
  fi
else
  # Some Codespaces can reach PyPI with curl and pip, but uv's own downloads
  # time out. Diagnose, then fall back to pip (same pinned versions from uv.lock).
  echo
  echo "  uv could not download the course packages. Checking the network..."
  echo
  bash scripts/netcheck.sh || true
  echo
  echo "==> Falling back to pip"
  if bash scripts/pip_fallback.sh; then
    export UV_NO_SYNC=1
  else
    cat <<'MSG'

  pip could not download the packages either, so this Codespace has no working
  connection to PyPI. Follow the verdict above, then run:   bash .devcontainer/post-create.sh
  More help: setup/troubleshooting.md ("Failed to download ... operation timed out").

MSG
    exit 1
  fi
fi

echo "==> Preparing your notes folder"
mkdir -p notes
[ -f notes/cost-log.csv ] || echo "lab,date,cost_usd,note" > notes/cost-log.csv

echo "==> Running environment checks"
uv run labcheck doctor || true

cat <<'MSG'

  All set! Open 1_foundations/1_lab1_first_session.md to begin.
  Always start Claude Code from the repo root:   claude

MSG
