# Git worktrees on local and remote machines

- Use Worktrunk (`wt`) whenever possible, in every repository, including on
  remote machines over SSH. Check `command -v wt` on the machine that owns
  the checkout. If needed, check `~/.local/bin/wt` and `~/.cargo/bin/wt` there.
- Use `wt switch --create <branch>` for a new branch. Specify `--base <ref>`
  when a particular starting point is required. Use `wt switch <branch>` for
  an existing branch and `wt remove <branch>` for authorized cleanup.
- Keep Worktrunk hooks enabled so BloodTree can prepare and clean up build
  layers. Respect hook approvals. In non-interactive shells, verify the
  worktree path and change to it explicitly before running project commands.
- Follow this preference even when a skill shows `git worktree add`. Use
  direct Git worktree commands only when requested or when Worktrunk is
  unavailable or cannot perform the operation. Explain any fallback.
  If a hook fails, check the worktree state before retrying.
