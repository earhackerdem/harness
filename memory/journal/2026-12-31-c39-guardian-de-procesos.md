---
date: 2026-12-31
---
# C-39: process guard, and the database guard's false positives

Saúl Pérez (author) asked to apply both. Reviewed C-37's fixes first (the pending review), then built. One probe round
by the same agent over the new rules: 12 of 39 missed, several of them regressions; fixed, with cases. No independent
review.
