# 2026-10-18 · discovery-primero (template 0.1.0 → 0.2.0)

- Saúl Pérez detectó que el proceso no aplicaba su propia metodología de levantamiento (caso: expediente de
  GlobalHealth construido sobre un modelo de receta equivocado) y aprobó el análisis "Discovery primero"
  (P1–P8, artifact 2026-10-18) con "procede".
- Aplicado en 3 commits sobre git local (sin remoto, por decisión suya): P1 /product-discovery + plantillas;
  P4/P5 gate de prototipo con badges de criterios en epe-2-plan; P2 PRD derivado de la matriz; P3 preguntas de
  plataforma/interacción/concurrencia/entorno local; P6 make harness-harvest; P7 project.mk sembrado por make new
  + make install-hooks; P8 sin cambios en EPE/barrera/review (acordado).
- Contraste externo: google-research/harness2 no es SDLC (optimización recursiva del harness del agente); se
  tomó su "improvement harness" como inspiración del harvest.
- Pendiente de estreno: usar /product-discovery + gate de prototipo con la historia receta-mexicana de
  GlobalHealth (requiere harness-update en ese proyecto o uso directo del skill).
