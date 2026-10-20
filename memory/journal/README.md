# Journal — one entry, one file

Every relevant piece of work is its own file `YYYY-MM-DD-slug.md`. Two concurrent sessions write to different files
and do not collide (measured at the source: an append-only monolith conflicts at the head and at the tail; one file
per entry merges cleanly). The date goes first so that `ls` sorts: the name **is** the index; there is no hand-kept index.

Contents: `# YYYY-MM-DD — Title` · **Who** (name and role, from the profile) · **Intent** · **What was done** ·
**Verification** (real numbers) · **Declared debt**. Append-only: if an earlier entry was wrong, a dated inline
correction, not a rewrite. Anchors from `closed.md` point by date + title, never by line number.
