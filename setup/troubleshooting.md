# Troubleshooting

Start with `uv run labcheck doctor`. It checks most of the things below.

<a id="download-timeout"></a>

## `Failed to download …` / `operation timed out` during `uv sync` or `uv run`

`client error (Connect) … operation timed out` means uv couldn't open a connection to PyPI
(`files.pythonhosted.org`). In some Codespaces this happens **only with uv**: `curl` and `pip` connect fine,
because uv uses its own built-in TLS code rather than the system's OpenSSL. A longer `UV_HTTP_TIMEOUT` doesn't
help with this, because it only covers slow transfers, not connecting.

**The fix that works:** install the course environment with pip instead. It installs exactly the versions in
`uv.lock`, with hash checking:
```bash
bash scripts/pip_fallback.sh
export UV_NO_SYNC=1
uv run labcheck doctor
```
`UV_NO_SYNC=1` makes `uv run` use that environment instead of trying to download again. The script adds it to
`~/.bashrc`, so new terminals get it automatically. If the course's `uv.lock` changes later, run the script again.

The Codespace setup (`post-create.sh`) does this for you automatically when uv's downloads fail.

**Not sure which problem you have?** This check is free and changes nothing:
```bash
bash scripts/netcheck.sh
```
It tests IPv4, IPv6 and a real uv download, then prints one verdict with its fix:

| Verdict | Fix |
|---|---|
| The network works, but uv's own downloads time out | `bash scripts/pip_fallback.sh` (above) |
| Everything works now (it was a temporary failure) | `UV_CONCURRENT_DOWNLOADS=4 UV_HTTP_RETRIES=6 uv sync --all-groups` |
| No connection at all | Stop and restart the Codespace. If that fails, push your branch and create a new Codespace, which usually lands on another host. Check githubstatus.com. |

**What gets installed when:** a plain `uv sync` or `uv run` installs only the core course packages. The larger
Week 4 (MCP) and Week 6 (Claude Agent SDK) packages come from:
```bash
uv sync --all-groups
```
The setup script runs this for you. If it didn't finish, run it before Week 4. `uv sync` without `--all-groups`
removes those packages again, so when you sync by hand, add `--all-groups`. If you installed with
`scripts/pip_fallback.sh`, the Week 4 and 6 packages are already included and you can skip `uv sync`.

<a id="claude-not-found"></a>

## `claude: command not found`

The devcontainer feature didn't finish. Try, in order:
1. Open a **new terminal** (the PATH may only be updated in new shells).
2. Command palette (`Ctrl/Cmd+Shift+P`) → **Codespaces: Rebuild Container**.
3. Install it by hand using the current command from https://code.claude.com/docs (Getting started).

## `ANTHROPIC_API_KEY` is not set

- Check the secret exists: github.com → Settings → Codespaces → Secrets, and that **your repo**
  is selected under *Repository access*.
- Secrets are injected when the Codespace **starts**. After adding one, rebuild the container
  or stop and restart the Codespace.
- Check from the terminal without printing the key: `test -n "$ANTHROPIC_API_KEY" && echo set`

## Claude Code asks me to log in instead of using the key

Choose the option to use the API key from the environment. If you logged in with a personal
account by mistake, run `/logout` inside Claude Code and start `claude` again.

## "Credit balance too low", "spend limit reached" or 429 errors

You've reached your workspace's monthly limit (or the org's). Tell your admin. Meanwhile, you
can still do everything that's offline: read ahead, take quizzes, run `labcheck`.

## The status line is missing or says `statusline: no data`

- Start Claude Code from the **repo root**. Project settings are read from the directory you
  launch from.
- Check the script runs: `echo '{}' | python3 .claude/statusline.py`

## labcheck fails but I think my work is right

- Run it with `-v` to see the hidden test output: `uv run labcheck w2d8 -v`
- Re-read the acceptance criteria in `practice-app/ISSUES.md`. They're precise on purpose.
- Compare with `solutions/`. Different code is fine as long as the behaviour matches.

## My practice-app is a mess and I'm behind

```bash
bash scripts/reset_to.sh week-3-start   # your current version is backed up to .backup/
```

## SQLite errors after a schema change ("no such column", "no such table")

The dev database was created with the old schema. It's disposable:
```bash
rm practice-app/taskforge.db
```

## `git push` is rejected, or says "no upstream branch"

- **"no upstream branch"**: you haven't pushed your branch yet. Run `git push -u origin <your-branch>` once.
- **Rejected on `main`**: `main` is protected. Make sure you're on your branch: `git branch --show-current`.
  If you committed on `main` by mistake: `git switch <your-branch> && git merge main`.
- **"fetch first" / non-fast-forward**: your branch changed elsewhere (another Codespace, or a PR merge).
  Run `git pull`, then push again.

## Port 8000 doesn't open

Open the **Ports** tab, find 8000 and click the globe icon. Add `/docs` to the URL for Swagger.
