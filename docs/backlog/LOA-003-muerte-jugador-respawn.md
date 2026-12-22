---
id: LOA-003
titulo: Muerte del jugador y respawn
estado: hecho
prioridad: P1
estimacion: S
area: gameplay
depende_de: [LOA-002]
---

## Decisión de diseño — ver ADR-004

[ADR-004](../decisiones/ADR-004-muerte-sin-castigo.md) responde las cuatro preguntas
que tenía abiertas este ticket:

1. **¿Dónde reaparece el jugador?** En el punto de entrada de la escena activa — la
   posición que tiene el nodo `Player` al cargar esa `.tscn` (`Vector2(512, 512)` en
   Valdrek, `Vector2(430, 500)` en Varek Camp, sujeto a que LOA-001 recalibre el spawn
   de Valdrek). No hay cambio de escena al morir.
2. **¿Se conserva el HP?** No: vuelve a `stats.max_hp` completo. No hay ningún castigo
   (ni oro, ni XP): la muerte es una interrupción, no una penalidad.
3. **¿Se borra el save?** No. `SaveSystem.delete_save()` deja de llamarse desde
   `_on_death()`.
4. **¿Puede morir durante un diálogo?** ADR-004 no lo aborda directamente porque hoy no
   es un escenario verificado en juego (Jeicok está en Valdrek, sin enemigos; el único
   combate real está en `varek_camp.tscn`). Queda documentado como riesgo abierto, no
   como bloqueo — ver "Riesgos".

**Ticket desbloqueado. Pasa a `listo`.**

## Contexto

`docs/progreso.md` define el bloque B1 de M1 como "feedback de golpe, knockback,
hitstop, muerte del player y respawn". LOA-002 cubre la primera mitad (qué pasa en el
instante del golpe). Este ticket cubre la segunda mitad: qué pasa cuando el HP del
jugador llega a cero.

Depende de LOA-002 porque el flujo de muerte debería usar el mismo lenguaje visual que
el resto del feedback de combate (flash, posible hitstop final) en vez de cortar en seco
a un fade a negro sin transición, como pasa hoy.

## Estado actual

Verificado leyendo `scenes/entities/player/player.gd` completo (197 líneas).

**Recepción de daño y disparo de muerte — `player.gd:112-116`:**
```gdscript
func take_damage(amount: int) -> void:
    StatsSystem.apply_damage(stats, amount)
    health_changed.emit(stats.hp, stats.max_hp)
    if not StatsSystem.is_alive(stats):
        _on_death()
```
`StatsSystem.apply_damage()` (`stats_system.gd:91-94`) resta daño mitigado por armadura
y clampea el HP a un mínimo de 0. `StatsSystem.is_alive()` (`stats_system.gd:131-132`)
devuelve `stats.hp > 0`. No hay ningún estado intermedio "muriendo" — en el mismo frame
en que el HP llega a 0 se dispara `_on_death()`.

**Manejo de muerte — `player.gd:131-133`, íntegro:**
```gdscript
func _on_death() -> void:
    SaveSystem.delete_save()
    Transition.to_scene("res://scenes/ui/main_menu/main_menu.tscn")
```
No hay animación de muerte, no hay pantalla de "Has muerto", no hay confirmación. El
único efecto visual es el fade a negro genérico de `Transition.to_scene()`
(`scripts/autoloads/transition.gd:18-24`: fade a negro en 0.35s, cambia de escena,
espera 0.08s, fade in en 0.45s — el mismo fade que usa cualquier transición normal de
zona, sin distinción para la muerte).

`SaveSystem.delete_save()` (`scripts/autoloads/save_system.gd:29-31`) borra
físicamente el archivo `user://savegame.json` si existe. Es irreversible: no hay
papelera ni backup.

No existe ningún concepto de "punto de reaparición" en el repo — ni en `player.gd`, ni
en `GameManager` (`scripts/autoloads/game_manager.gd`, 30 líneas, leído completo), ni en
`SaveSystem`. Lo único parecido a una posición persistida es
`SaveSystem.save()` (`save_system.gd:5-14`), que guarda `player.global_position` junto
con la escena activa (`player.get_tree().current_scene.scene_file_path`) — pero eso
solo se llama hoy al subir de nivel (`player.gd:129`, dentro de `gain_xp()`), no en
ningún punto de guardado explícito ni al entrar/salir de zonas.

`GameManager` (`scripts/autoloads/game_manager.gd`) no tiene ningún campo relacionado a
vidas, muertes o puntos de reaparición — solo `current_state`, `player_data`,
`is_new_game` y `save_applied`.

## Alcance

### Entra
- `_on_death()` (`player.gd:131-133`) deja de llamar a `SaveSystem.delete_save()` y a
  `Transition.to_scene("res://scenes/ui/main_menu/main_menu.tscn")`.
- Al morir, `stats.hp` se restaura a `stats.max_hp` y se emite `health_changed` para que
  el HUD refleje el HP completo.
- Al morir, `global_position` del jugador vuelve a la posición de entrada de la escena
  activa — la que tenía el nodo `Player` al cargar esa `.tscn`, capturada en tiempo de
  `_ready()` (antes de que el jugador se mueva).
- Se agrega un feedback visual breve en el instante de la muerte (ej. un fade a
  negro/rojo corto, sin cambio de escena) para que el respawn no se sienta como un
  teletransporte inexplicable — implementación libre, no se prescribe el mecanismo.
- Verificar en juego que, tras morir y reaparecer, el inventario y los flags de
  `DialogueManager` (progreso de la quest) quedan exactamente como estaban antes de
  morir.

### No entra
- Feedback de golpe, knockback, hitstop en combate normal — LOA-002.
- Cualquier sistema de "vidas" o penalidad económica (perder oro, XP, ítems) — ADR-004
  descarta explícitamente el castigo; agregarlo sería revertir la decisión.
- Autosave o puntos de guardado explícitos por zona — ADR-004 descarta esa opción para
  M1 (opción 2, "fuera de M1").
- Evitar que un enemigo golpee al jugador mientras hay un diálogo de quest activo — hoy
  no es un escenario verificado (ver "Riesgos"); no se agrega lógica nueva de bloqueo de
  combate durante diálogo en este ticket.
- Muerte de NPCs o enemigos — ya está cubierta en `enemy.gd:_on_death()` y no cambia.
- Pantallas de cierre de quest por camino completado — bloque B3 de M1, ticket aparte.
- Cambios a `map_loader.gd` o a los límites de cámara — no aplica: el jugador no cambia
  de escena al morir.

## Criterios de aceptación

- [ ] Al llegar `stats.hp` a 0, el jugador **no** es transicionado a
      `main_menu.tscn`; permanece en la escena activa.
- [ ] Tras morir, `stats.hp` es igual a `stats.max_hp` y el HUD de vida muestra la barra
      completa.
- [ ] Tras morir, `global_position` del jugador vuelve a la posición de entrada de la
      escena (ej. `Vector2(430, 500)` en `varek_camp.tscn`), no a donde estaba parado al
      morir.
- [ ] `SaveSystem.delete_save()` ya no se invoca desde `_on_death()`: si había una
      partida guardada antes de morir, `user://savegame.json` sigue existiendo después.
- [ ] Los flags de `DialogueManager` (ej. `jeicok_quest_state`) tienen el mismo valor
      antes y después de morir.
- [ ] El inventario (`InventorySystem`) tiene el mismo contenido antes y después de
      morir.
- [ ] En el instante de la muerte hay una señal visual perceptible (ej. fade) antes de
      que el jugador recupere el control en el punto de spawn — no es instantáneo.
- [ ] Morir no genera ningún error ni warning nuevo en la consola de Godot.

## Archivos probablemente afectados

- `scenes/entities/player/player.gd` — `_on_death()` (línea 131): quitar las dos líneas
  actuales, agregar reset de HP, reposicionamiento y disparo del feedback visual.
  Probablemente necesite guardar la posición de entrada de la escena (ej. en una
  variable nueva capturada en `_ready()`).
- `scripts/autoloads/save_system.gd` — sin cambios de comportamiento esperados;
  `delete_save()` sigue existiendo para otros usos, solo deja de invocarse en este flujo.
- `scripts/autoloads/transition.gd` — candidato si se decide reutilizar el `ColorRect`
  de fade existente para el feedback de muerte; no es obligatorio (puede resolverse
  localmente en `player.gd`).

## Riesgos

- **Enemigos no chequean diálogo activo.** `enemy.gd:_physics_process()` no verifica
  `DialogueManager.is_active()` antes de atacar (a diferencia de `player.gd`, que sí lo
  hace para bloquear input). En teoría, un `HollowGuard` en `varek_camp.tscn` podría
  golpear y matar al jugador mientras hay un diálogo de Varek activo, dejando
  `DialogueManager` en un estado que este ticket no contempla. No se corrige acá porque
  ADR-004 no lo señala como requisito; documentar si aparece en QA.
- **Bug de reseteo de stats al cambiar de escena** (detectado en LOA-001, vía
  `GameManager.save_applied`) no debería activarse en este flujo porque el respawn no
  cambia de escena — pero si el jugador muere inmediatamente después de cruzar de zona
  (antes de que el HP se estabilice), verificar que `stats.max_hp` usado para el reset
  sea el correcto y no un valor por defecto de `StatsSystem.create_character()`.
- Si se reutiliza el `ColorRect` de `transition.gd` para el fade de muerte, cuidado con
  `DialogueManager.force_close()` (línea llamada dentro de `to_scene()`): la muerte no
  debería forzar el cierre de un diálogo que no está relacionado, salvo que sea el caso
  del riesgo anterior.

## Casos de QA

| ID | Precondición | Pasos | Resultado esperado |
|----|--------------|-------|--------------------|
| TC-P-25 | Jugador en `varek_camp.tscn`, HP bajo, cerca de un `HollowGuard` | Dejar que el guardia lo mate | El jugador no va al menú principal; reaparece en `Vector2(430, 500)` con HP completo |
| TC-P-26 | Partida guardada previamente (ej. subió de nivel) | Morir en combate | `user://savegame.json` sigue existiendo después de morir |
| TC-P-27 | Jugador con `jeicok_quest_state` avanzado y algún ítem en el inventario | Morir en `varek_camp.tscn` | Tras reaparecer, el flag de quest y el inventario son idénticos a antes de morir |
| TC-P-28 | Jugador con HP a 0 | Observar el instante de la muerte | Aparece un feedback visual (ej. fade) antes de recuperar el control; no es instantáneo |
| TC-P-29 | Jugador muere y reaparece en el spawn | Revisar la consola de Godot | No aparece ningún error ni warning nuevo asociado a la muerte |

## Cierre

- Implementado según ADR-004 en `player.gd` (`_spawn_position` capturado al inicio de `_ready()`, guard `_dying`, `_on_death()` sin `SaveSystem.delete_save()` ni transición al menú, restauración de `hp = max_hp` y reposicionamiento) y `transition.gd` (`flash_respawn()` sin `DialogueManager.force_close()`).
- Casos de QA agregados en `qa/TC-05_player.csv` (`TC-P024`..`TC-P028`). Pendiente validación in-engine en Godot.
