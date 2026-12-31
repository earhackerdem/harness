# 2026-12-30 — C-36: la puerta del mock (0.7.0)

Saúl Pérez (author) pidió asegurar el flujo «mock en la app antes de programar» antes de seguir el producto en
GlobalHealth. Acordado: bloquea en los dos perfiles, «sin mock» la salta, el autopilot para una sola vez (mock y plan
técnico juntos) y después solo ante un cambio drástico. Aprobado por chat: «si es suficiente aclaracion de acuerdo».
Sigue: `stage: pre-release | released`, luego `make harness-update` en GlobalHealth y encender `harness.json → mock`.
