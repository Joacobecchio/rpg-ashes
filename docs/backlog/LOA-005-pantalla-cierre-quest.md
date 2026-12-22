---
id: LOA-005
titulo: Pantalla de cierre de quest por camino (B3 — 7 epílogos)
estado: hecho
prioridad: P0
estimacion: M
area: narrativa / ui
depende_de: [LOA-001]
---

## Contexto

El criterio de salida de M1 exige que el jugador pueda completar cualquiera de los siete
caminos de *"Las Cenizas que Quedan"* (`A`, `B`, `C`, `D`, `E`, `F1`, `F2`) y ver una
pantalla de cierre. Hasta este ticket, todos los caminos cerraban en diálogo y devolvían
al jugador al mapa sin señal de fin de demo.

## Implementación

- **Catálogo (`scripts/systems/quest_endings.gd`):** 7 epílogos bilingües (ES neutro oscuro / EN) siguiendo la Regla de Oro de la quest (sin decirle al jugador quién tuvo razón) + regla `should_show()` que evita repetición salvo la escalada `B → E`.
- **UI (`scenes/ui/ending/ending_screen.tscn` + `ending_screen.gd`):** `CanvasLayer` en layer 22 (`PROCESS_MODE_ALWAYS`) con fade-in secuencial de overlay, título, epílogo y botones (*Seguir explorando* / *Volver al Menú*), habilitados recién al finalizar el fade. Ambos botones guardan partida antes de continuar o volver al menú.
- **Orquestación (`game_manager.gd`, `dialogue_manager.gd`, `pause_system.gd`):** flag `"demo_ending_shown"` persistido en save, `GameManager.trigger_quest_ending(path_id, delay)` con pausa de 0.6s post-diálogo y bloqueo de `PauseSystem` / `InventorySystem` mientras la pantalla está abierta.
- **Triggers en NPCs (`jeicok.gd` y `varek.gd`):**
  - `A`: `_continue_to_path_a_blessing()` → `_give_blessed_armor()`
  - `B`: `varek.gd:_give_tainted_armor()`
  - `C`: `_continue_to_path_c_blessing()` → `_give_blessed_armor()`
  - `D`: `_continue_to_path_d_blessing()` → `_give_blessed_armor()`
  - `E`: `varek.gd:_after_death_dialogue()` cuando `jeicok_dead == true`
  - `F1`: `_finish_f1_blessing()` y `_vdbm_late_blessing()` → `_give_blessed_armor()`
  - `F2`: `_vdbm_close_no_blessing()`, `_f2_no_longer_have()` y `_f2_no_need()`

## Casos de QA

- `qa/TC-03_quest_cenizas.csv`: `TC-Q078`..`TC-Q085` (disparo de cada camino + escalada `B → E` + no repetición).
- `qa/TC-06_ui.csv`: `TC-U053`..`TC-U056` (fade/pausa/bloqueo de ESC, *Seguir explorando*, *Volver al Menú*, idioma EN).
