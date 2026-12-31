# Disposable or persistent: what the agent may do to the database

The question is not «is it deployed?» but **«did this migration run on a database that cannot be deleted?»**: a staging
with data somebody uses, another developer's machine, your own local once real data is in it.

```json
"database": {"stage": "disposable", "migrations": ["backend/app/alembic/versions/"]}
```

| | `disposable` | `persistent` (also when the stage is missing or unknown) |
|---|---|---|
| Wrong column or table name | fix the original migration and rebuild | a new migration |
| Backfill for existing rows | not written | written |
| Editing a migration already on a protected branch | allowed | blocked, both profiles |
| `alembic downgrade`, `compose down -v`, `docker volume rm`, `dropdb`, `artisan migrate:fresh`, `prisma migrate reset`, `DROP` through `psql` | allowed (ask first if there is data) | blocked, both profiles |

Without the `database` key nothing changes. It says nothing about API compatibility: an app already installed on a phone
breaks whether the database is disposable or not.

**Who changes it:** the person. A session that started `persistent` stays `persistent`, and `pre-commit` refuses an
agent's commit that relaxes it. Turn it to `persistent` the day the first data that matters arrives.

## Limits
- `pre-commit` tells the agent from the person by `CLAUDECODE`: an agent in an IDE that does not set it is taken for the
  person. A command in a variable (`x=dropdb; $x app`) or inside a script file is not read.
- Not blocked: `DELETE FROM` without `WHERE`, `ALTER TABLE … DROP COLUMN`, `drop_all()` from application code and
  `docker rm -v` (anonymous volumes). They are still destructive: check the target and the backup first.
- «Published» is approximated by «on a protected branch». A migration only on your branch that already ran on your local
  with real data is not protected.
- Commands are matched by their usual spelling. A project's own script that wipes the database goes in
  `blocked_commands`; a guard inside the application (for Alembic, `env.py`) is the project's, not the harness's.
