#!/usr/bin/env bash
# Diagnose why uv can't download packages from PyPI (for example
# "Failed to download ... client error (Connect) ... operation timed out").
#
#   bash scripts/netcheck.sh
#
# Read-only: it changes nothing on your machine. It tests DNS, IPv4 and IPv6
# connections to PyPI, then prints a verdict and the command that fixes it.
set -u

HOSTS="${NETCHECK_HOST:-files.pythonhosted.org pypi.org}"
BOLD=$'\033[1m'; GREEN=$'\033[32m'; RED=$'\033[31m'; YELLOW=$'\033[33m'; RESET=$'\033[0m'

# Prints the HTTP status, or 000 if no connection could be made.
probe() {  # $1 = 4 or 6, $2 = host
  curl "-$1" -s -o /dev/null --connect-timeout 8 --max-time 15 -w '%{http_code}' "https://$2/" 2>/dev/null \
    || true
}

ok() { [ -n "$1" ] && [ "$1" != "000" ]; }

# Does this machine have a default IPv6 route? Without one, the OS doesn't try
# IPv6 at all, so IPv6 can't be the cause.
has_v6_route=0
if command -v ip >/dev/null 2>&1; then
  ip -6 route show default 2>/dev/null | grep -q . && has_v6_route=1
elif grep -q '^00000000000000000000000000000000 00 ' /proc/net/ipv6_route 2>/dev/null; then
  has_v6_route=1
fi

echo "${BOLD}PyPI connectivity check${RESET}"
v4_any=0; v6_any=0; has_v6=0
for host in $HOSTS; do
  # Real IPv6 addresses only (ignore IPv4-mapped ::ffff:a.b.c.d entries).
  if getent ahostsv6 "$host" 2>/dev/null | awk '{print $1}' | grep -v '^::ffff:' | grep -q ':'; then
    has_v6=1
  fi
  dns="$(getent ahosts "$host" 2>/dev/null | awk '{print $1}' | sort -u | head -3 | tr '\n' ' ')"
  r4="$(probe 4 "$host")"; r6="$(probe 6 "$host")"
  ok "$r4" && v4_any=1
  ok "$r6" && v6_any=1
  fmt() { if ok "$1"; then echo "${GREEN}ok ($1)${RESET}"; else echo "${RED}failed${RESET}"; fi; }
  printf '  %-24s IPv4 %-18s IPv6 %-18s DNS: %s\n' "$host" "$(fmt "$r4")" "$(fmt "$r6")" "${dns:-none}"
done

proxies="$(env | grep -i '_proxy=' | cut -d= -f1 | tr '\n' ' ')"
[ -n "$proxies" ] && echo "  Proxy variables set: $proxies"
if [ "$has_v6_route" = 1 ]; then
  echo "  This machine has an IPv6 route, so tools will try IPv6 first."
else
  echo "  This machine has no IPv6 route; only IPv4 is used (an IPv6 'failed' above is expected)."
fi
# Finally, try uv itself. uv has its own TLS stack, and in some Codespaces its
# connections time out even though curl and pip work fine.
uv_ok=0
if command -v uv >/dev/null 2>&1 && { [ "$v4_any" = 1 ] || [ "$v6_any" = 1 ]; }; then
  tmp="$(mktemp -d)"
  if timeout 60 env UV_HTTP_RETRIES=0 uv pip install --quiet --no-cache --no-deps \
       --python python3 --target "$tmp" six >/dev/null 2>&1; then
    uv_ok=1
    echo "  uv download test: ${GREEN}ok${RESET}"
  else
    echo "  uv download test: ${RED}failed${RESET} (curl works, uv doesn't)"
  fi
  rm -rf "$tmp"
fi
echo

if [ "$v4_any" = 0 ] && [ "$v6_any" = 0 ]; then
  cat <<MSG
${YELLOW}${BOLD}Verdict: no connection to PyPI at all from this machine.${RESET}
MSG
  if [ -n "$proxies" ]; then
    echo "Proxy variables are set ($proxies). Check they are correct, or unset them and retry."
  fi
  cat <<MSG
In a Codespace, the host's network is usually the problem:
  1. Codespaces menu → Stop current codespace, then start it again.
  2. Still failing? Push your branch, delete this Codespace and create a new one
     (it usually lands on a different host).
  3. Check https://www.githubstatus.com for Codespaces incidents.
MSG
  exit 1
elif [ "$uv_ok" = 0 ]; then
  cat <<MSG
${BOLD}Verdict: the network works, but uv's own downloads time out.${RESET}
Install the course environment with pip instead (same pinned versions, from uv.lock):

  bash scripts/pip_fallback.sh
MSG
  if [ "$v6_any" = 0 ] && [ "$has_v6" = 1 ] && [ "$has_v6_route" = 1 ]; then
    cat <<MSG

IPv6 also looks broken here. If you'd rather keep using uv, try preferring IPv4 first:
  echo 'precedence ::ffff:0:0/96 100' | sudo tee -a /etc/gai.conf
MSG
  fi
  exit 1
else
  cat <<MSG
${BOLD}Verdict: this machine and uv can reach PyPI right now.${RESET}
The failure was most likely temporary. Retry with fewer parallel downloads and more retries:

  UV_CONCURRENT_DOWNLOADS=4 UV_HTTP_RETRIES=6 uv sync --all-groups
MSG
  exit 0
fi
