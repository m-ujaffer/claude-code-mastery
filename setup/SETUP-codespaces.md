# Setup: GitHub Codespaces (about 10 minutes)

Welcome! This is the only setup you need. Everything runs in a cloud
sandbox called a **Codespace**, so there's nothing to install on your laptop, and if
anything ever gets into a weird state you can throw the Codespace away and make a new one.

## Before you begin

You need:
- a **GitHub account** (your work account is fine) with **write access to the course repository**.
  Your admin adds you; accept the invitation email if you get one.
- the **Anthropic API key** your course admin sent you. It starts with `sk-ant-`.
  Treat it like a password: never paste it into a file, a chat or a commit.

---

## Step 1: Open the course repository

Everyone in the cohort works in the **same course repository**, each on their **own branch**.
You'll create your branch (`firstname-lastname`, for example `jane-doe`) in the very first lab, and push it at the
end of every day. That's how your instructor follows your progress.

1. Open the course repository on GitHub (your admin sends the link).
2. Check you can see it, and that you've accepted any invitation.

> Never push to `main`. It's everyone's starting point, and it's usually protected so you can't.

<a id="step-2"></a>

## Step 2: Store your API key as a Codespaces secret

Codespaces secrets are encrypted and injected as environment variables, so your key
never touches the repository.

1. Go to **github.com → your avatar → Settings → Codespaces**.
2. Under **Secrets**, click **New secret**.
3. Name: `ANTHROPIC_API_KEY`. Value: your key.
4. **Repository access**: choose the course repository.
5. Click **Add secret**.

> If you skip this step, GitHub will ask for the secret when you create the Codespace,
> because the course declares it as a recommended secret. Either way works.

## Step 3: Create the Codespace

1. On the course repository page, click **Code → Codespaces → Create codespace on main**.
   (You'll switch to your own branch in Day 1, step 1.)
2. Wait 2–4 minutes for the first build. It installs Python 3.12, `uv`, the GitHub CLI and
   **Claude Code**, then runs `.devcontainer/post-create.sh`.
3. When the terminal shows **"All set!"**, you're ready.

> **Downloads timing out?** Some Codespaces can't download packages with `uv`, even though the network
> works. The setup script detects this and installs with `pip` instead, so you may see
> **"Falling back to pip"** before "All set!". That's fine, and nothing else changes for you.
> If you missed the setup output, or `uv` commands time out later, see
> [If package downloads fail](#if-package-downloads-fail) below.

## Step 4: Check everything works (free)

In the Codespace terminal:

```bash
uv run labcheck doctor
```

Every line should show a green ✔. If one doesn't, see [troubleshooting.md](troubleshooting.md).

### If package downloads fail

If `uv run labcheck doctor` (or any `uv` command) fails with `Failed to download …` or
`operation timed out`, install the course packages with pip instead. Run this from the repo root:

```bash
bash scripts/pip_fallback.sh
```

Then, in the same terminal:

```bash
export UV_NO_SYNC=1
uv run labcheck doctor
```

- `pip_fallback.sh` installs exactly the versions the course pins, including the Week 4 and Week 6 packages.
- `UV_NO_SYNC=1` tells `uv run` to use what pip installed instead of downloading again. The script adds it
  to `~/.bashrc`, so new terminals get it automatically. You only type the `export` in this terminal.
- From now on, skip any `uv sync` line in a lab: your packages are already installed.

If pip fails too, the Codespace has no connection to PyPI. Run `bash scripts/netcheck.sh` and follow its
verdict, or see [troubleshooting.md](troubleshooting.md#download-timeout).

## Step 5: Start Claude Code for the first time

Always launch Claude Code from the **repo root**:

```bash
claude
```

On the first run:
1. Pick a theme.
2. Claude Code detects `ANTHROPIC_API_KEY` and asks whether to use it. Choose **Yes**.
   (Don't log in with a personal Claude subscription for this course. Course work should
   be billed to the course key so your admin can see usage.)
3. Trust the folder when asked.
4. Look at the bottom of the screen. You should see the course **status line**, something like:
   `[Sonnet] | session $0.00 | month ~$0.00/$30 | ctx 2%`

Type `/exit` (or press `Ctrl+D` twice) to quit for now.

## Step 6: Good Codespace habits

- **Stop your Codespace when you're done for the day**: Codespaces menu → *Stop current codespace*.
  It also stops automatically when idle. Your files are kept.
- **Don't delete it** until the course is over. Your cost ledger lives in it.
  Your *work* is safe on GitHub as long as you push your branch at the end of every day: `git push`.
- **New Codespace?** If you ever create a fresh one, switch to your branch first:
  `git fetch && git switch firstname-lastname`.
- A 2-core machine is plenty.

---

## And that's it!

Open [`1_foundations/1_lab1_first_session.md`](../1_foundations/1_lab1_first_session.md) and let's begin.
