---
id: ADR-002
titulo: La primera versión jugable es una demo narrativa, no un slice de action-RPG
fecha: 2026-08-24
estado: aceptada
---

## Contexto

El Game Director tiene como referencias Diablo y WoW: combate, loot, progresión,
comunidad. Pero lo que el repo tiene construido es un RPG narrativo de decisiones
morales: la quest "Las Cenizas que Quedan" con 7 caminos y dos NPCs de ~2.000 líneas
cada uno.

El combate, en cambio, es lo más flaco del proyecto: `player.gd` tiene 197 líneas, sin
skills, sin level-up, sin loot con rareza.

El gusto del director y el estado del repo apuntan en direcciones distintas. Definir
qué significa "jugable" obliga a elegir cuál gana primero.

## Opciones consideradas

1. **Slice de action-RPG** — sistema de skills, recursos, loot con rareza, level-up con
   UI, variedad de enemigos, dungeon. Reusa ~10% de lo construido. Estimado: 4 a 6 meses
   part-time antes de tener algo mostrable. Descartada por costo y por dejar la quest
   —el activo más fuerte del proyecto— en segundo plano.
2. **Demo narrativa** — la quest existente jugable de punta a punta, con combate
   suficiente para no molestar. Reusa ~80% de lo construido. Estimado: 6 a 10 semanas.
   Elegida.

## Decisión

**La primera versión jugable es una demo narrativa de 20-30 minutos** que permite
completar la quest "Las Cenizas que Quedan" por cualquiera de sus caminos, de principio
a fin, sin crashes.

El combate debe ser **decente, no profundo**: que se sienta bien pegar y que no
distraiga de la historia. No es el foco.

## Por qué

- El 80% del trabajo ya está hecho. El camino más corto a "terminado" pasa por acá.
- La quest es el activo diferencial del proyecto: siete caminos con dilema moral real
  es algo que la mayoría de los juegos indie no tiene.
- Terminar algo mostrable en semanas, después de tres meses de parálisis, vale más que
  empezar un sistema de skills que tarda meses en verse.

**Lo que se sacrifica:** la fantasía Diablo (skills, loot, build) se posterga. No se
cancela — se construye sobre una base terminada en vez de sobre una incompleta.

## Consecuencias

- El milestone activo pasa a ser **M1 — Demo jugable**, con el alcance cerrado en
  `docs/progreso.md`.
- El refactor de diálogo a datos **no está en el camino crítico** de M1: la demo tiene
  dos NPCs ya escritos. Se posterga hasta después de M1, cuando aparezca el tercer NPC
  o cuando la traducción se vuelva prioritaria.
- Los 168 casos de QA en `qa/` pasan a ser el criterio de salida, no documentación
  decorativa.
