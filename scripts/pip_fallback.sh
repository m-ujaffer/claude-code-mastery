#!/usr/bin/env bash
# Install the course environment with pip instead of uv.
#
#   bash scripts/pip_fallback.sh
#
# Use this when uv can't download packages ("client error (Connect) ...
# operation timed out") even though the network itself works (scripts/netcheck.sh
# says PyPI is reachable). pip uses the system's OpenSSL, like curl, and has
# worked in Codespaces where uv's own connections time out.
#
# It installs exactly the versions pinned in uv.lock, with hash checking, so the
# result matches a normal `uv sync --all-groups`.
set -euo pipefail

cd "$(dirname "$0")/.."
reqs="$(mktemp)"
trap 'rm -f "$reqs"' EXIT

echo "==> Exporting pinned versions from uv.lock (offline)"
uv export --frozen --all-groups --no-emit-project --quiet > "$reqs"

echo "==> Creating .venv with pip"
python="${PYTHON:-python3}"   # override with PYTHON=/path/to/python if needed
rm -rf .venv
if ! "$python" -m venv .venv; then
  rm -rf .venv
  cat <<'MSG'

  Could not create a virtual environment: this Python has no venv/ensurepip module.
  On Debian/Ubuntu install it with:   sudo apt-get install -y python3-venv
  or point the script at another Python:   PYTHON=/path/to/python3 bash scripts/pip_fallback.sh

MSG
  exit 1
fi
.venv/bin/python -m pip install --quiet --upgrade pip
.venv/bin/python -m pip install --require-hashes -r "$reqs"
.venv/bin/python -m pip install --no-deps -e .

# uv run would otherwise try (and fail) to re-sync with uv's own downloader.
marker='export UV_NO_SYNC=1  # claude-code-mastery: set by scripts/pip_fallback.sh'
if ! grep -qF 'claude-code-mastery: set by scripts/pip_fallback.sh' ~/.bashrc 2>/dev/null; then
  echo "$marker" >> ~/.bashrc
fi

cat <<'MSG'

  Done. The course environment was installed with pip.

  New terminals have UV_NO_SYNC=1, so `uv run ...` uses this environment without
  trying to download again. In THIS terminal, run:   export UV_NO_SYNC=1

  If the course's dependencies change later (a new uv.lock), run this script again.
  When uv downloads work again, remove the UV_NO_SYNC line from ~/.bashrc and use
  `uv sync --all-groups` as normal.

MSG
