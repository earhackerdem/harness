## PreCompact does not accept `additionalContext` <a id="precompact"></a>
- **Fact:** the PreCompact hook can block compaction but cannot talk to the model; `transcript_path` remains on disk
  after compacting.
- **Source:** the course harness's `.claude/hooks/memorias-compactacion.py`, tested on binary 2.1.231 on 2026-08-17 ·
  **[VERIFIED by third parties]**. **Review if:** Claude Code's hook schema changes.
