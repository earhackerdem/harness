- 2026-11-02 · 0.5.1 · **The orchestrator, fixed where real runs measured it** (C-22, asked by Saúl Pérez after a day of headless
  children).
  - **Merging into your own branch passes; merging onto a protected or stage branch does not.** `orchestrate.sh deny` no longer
    denies `git merge *`: a glob cannot see the branch, so it also blocked `git merge main` on the child's own branch, and two
    children did the same merge with `git pull --no-rebase origin main`. The `guard-commands` hook now reads the branch a
    `git merge` or `git pull` lands on (following `cd`, `git -C` and a `checkout` earlier in the command) and stops it on a
    protected or `branch_flow` stage branch. Syncing a branch with its own remote and `git merge --abort` pass. It reads the
    command quote-aware: a `-m "$(cat <<'EOF' …)"` message does not hide the branch. It also reads past `if`, `!`,
    `timeout`, `sudo` and `xargs`, and into `sh -c` and `eval`.
  - **A resumed child is no longer STALLED at once.** Silence counts from the run's start or the jsonl's last write, whichever
    is later (measured before: 36403 s and 35984 s right after a resume).
  - **The main checkout goes back to its branch.** When a child ends or is stopped with a clean tree on another branch, the
    launcher switches back and says so; `resume` takes it to the child's branch first. A dirty tree only warns, as before.
  - **`make checks`** runs every change's `check.sh` with the argument its `Usage:` line declares (`<hooks-dir>` or the root)
    and prints one total; `LIST=1` shows the arguments, `ONLY=` narrows it. A check without the line fails, unrun.
  - The orchestrator's brief, for a **public repo**: no client name of any project anywhere in the repo, the names only in the
    brief, and a grep of the diff and the commit messages before every push.
  - The AGENTS.md map lists the recipes, the key and the skills of C-17, C-20, C-21 and C-22.
  - Check: `changes/C-22-orquestador-medido/check.sh`.
