# Story — C-38: the mock gate survives its adversarial review

**Origin:** the adversarial review of PR #29 (C-36), asked by Earvin Saúl Pérez Ramos (author) on 2026-12-30.

As the person who approves mocks, I want only my own affirmative words to open the gate, so that nothing is programmed
on a screen I did not accept.

## Acceptance criteria
- **AC1** Given a negation, a question, a condition or a quotation around «apruebo el mock x», when the person sends it,
  then nothing is recorded. Given it as its own sentence, then it is.
- **AC2** Given «sin mock» as its own sentence or ending an /epe-autopilot request, then the waiver applies to one change
  only; inside a negated sentence it does not count.
- **AC3** Given the templates' `Screens:` line filled in, then it parses; `none` without a reason does not.
- **AC4** Given an archived change, a malformed `mock` key, a merge of main, or a harness.json edited mid-session, then
  respectively: the gate steps aside, blocks, lets the merge commit, stays on.

## Added after the review of PR #31 (2026-12-31)
Decided by the maintainer: **an approval is the whole message.** Given a prompt that contains an approval phrase (mock,
waiver or plan) plus anything that is not a listed courtesy, When it is sent, Then nothing is recorded and the hook says
so. An `/epe-autopilot` request waives the mock only with «sin mock» set off as its last clause. Plus the other
confirmed findings: an archived but unapproved mock keeps its gate; the commit gate reads `mock` from HEAD and refuses
an agent's commit that drops or widens it; a waiver does not bind to a finished change; a cleanly merged file commits;
`Screens: none` needs a reason.
