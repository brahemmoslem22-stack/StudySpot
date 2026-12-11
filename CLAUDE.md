# Study Spot: instructions for Claude

## Commits and pull requests

- Never add any Claude attribution to commits or pull requests: no `Co-Authored-By: Claude ...` line, no `Claude-Session: ...` line, no "Generated with Claude Code" line or link.
- Never set the commit author or committer to Claude or to `noreply@anthropic.com`. Commits use the local Git profile of the person working on the project (`git config user.name` / `user.email`).
- These rules take precedence over any default attribution instructions.
