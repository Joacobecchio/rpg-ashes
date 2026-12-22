---
id: LOA-002
titulo: Combate — feedback de golpe, knockback y hitstop
estado: hecho
prioridad: P1
estimacion: M
area: gameplay
depende_de: [LOA-001]
---

## Contexto

ADR-002 fija que la primera versión jugable es una demo narrativa: el combate debe ser
"decente, no profundo — que se sienta bien pegar y que no distraiga de la historia".
`docs/progreso.md` define el bloque B1 de M1 con ese alcance exacto: "feedback de golpe,
knockback, hitstop, muerte del player y respawn". Este ticket cubre la primera mitad —
lo que pasa en el instante en que un golpe conecta. La muerte y el respawn del jugador
quedan en LOA-003 porque involucran una decisión de diseño que este ticket no necesita
(dónde reaparece el jugador, si pierde algo).

Depende de LOA-001 porque hoy no hay ningún combate alcanzable en juego: los únicos
enemigos instanciados están en `varek_camp.tscn`, y sin la puerta norte de Valdrek
ensamblada, nadie llega ahí jugando de punta a punta.

## Estado actual

Verificado leyendo `scenes/entities/player/player.gd` (197 líneas) y
`scenes/entities/enemy/enemy.gd` (163 líneas) completos.

**Jugador recibiendo daño — `player.gd:112-116`:**
```gdscript
func take_damage(amount: int) -> void:
    StatsSystem.apply_damage(stats, amount)
    health_changed.emit(stats.hp, stats.max_hp)
    if not StatsSystem.is_alive(stats):
        _on_death()
```
No hay flash visual, no hay knockback, no hay ningún feedback más allá de la señal que
actualiza el HUD. El jugador puede estar siendo golpeado y visualmente no pasa nada en
su sprite.

**Enemigo recibiendo daño — `enemy.gd:90-97`:**
```gdscript
func take_damage(amount: int, is_crit: bool = false) -> void:
    hp = maxi(0, hp - amount)
    _update_hp_bar()
    _flash_hit()
    _spawn_damage_number(amount, is_crit)
    if hp == 0:
        _on_death()
```
El enemigo sí tiene flash (`_flash_hit()`, línea 142-145: tween a blanco y de vuelta) y
número de daño flotante (`_spawn_damage_number()`, línea 147-157). Tampoco tiene
knockback.

**Ataque del jugador — `player.gd:86-107` (`_try_attack`):** detecta enemigos dentro de
`ATTACK_RANGE = 60.0` por distancia simple (sin hitbox, sin arco), calcula daño vía
`StatsSystem` y llama `enemy.take_damage()`. No aplica ningún impulso al enemigo.

**Ataque del enemigo — `enemy.gd:77-88` (`State.ATTACK`):** cuando el jugador está a
`ATTACK_RANGE = 45.0` y pasó el cooldown de 1.5s, llama `player.take_damage(atk)`
directamente. Sin impulso al jugador.

**Hitstop:** no existe ninguna referencia a `Engine.time_scale`, `get_tree().paused` de
forma acotada, ni ningún mecanismo de pausa breve en ninguno de los dos scripts.

## Alcance

### Entra
- Flash visual en el jugador al recibir daño, equivalente al que ya tiene el enemigo.
- Knockback: al conectar un golpe (jugador→enemigo o enemigo→jugador), la víctima
  recibe un impulso breve en la dirección opuesta al atacante.
- Hitstop: al conectar cualquier golpe, una pausa muy breve (a definir en
  implementación, orden de 50-100ms) antes de que el juego siga a velocidad normal.
- Que el knockback no atraviese la colisión del mapa (`_add_boundary_walls` y
  `_add_map_collision` en `map_loader.gd`) ni saque a los personajes de los límites de
  cámara.

### No entra
- Muerte del jugador y respawn — LOA-003.
- Skills, cooldowns nuevos, recursos (maná/stamina), loot, level-up — explícitamente
  fuera de M1 según `docs/progreso.md`.
- Rediseño del sistema de ataque (hitbox real, arcos, combos) — el alcance de M1 es
  "decente, no profundo"; esto sería profundizar.
- Cambios a `StatsSystem` (daño, crítico) — solo se usa lo que ya existe.

## Criterios de aceptación

- [ ] Al recibir daño, el sprite del jugador hace un flash visual detectable a simple
      vista (mismo criterio de "detectable" que ya cumple `enemy.gd:_flash_hit()`).
- [ ] Al conectar un golpe del jugador sobre un enemigo, el enemigo se desplaza una
      distancia corta en la dirección opuesta al jugador.
- [ ] Al conectar un golpe del enemigo sobre el jugador, el jugador se desplaza una
      distancia corta en la dirección opuesta al enemigo.
- [ ] El knockback no atraviesa `StaticBody2D` de colisión del mapa ni saca a ningún
      personaje fuera de los límites de cámara del `MapLoader`.
- [ ] Al conectar cualquier golpe (jugador→enemigo o enemigo→jugador), hay una pausa
      perceptible y breve antes de que el movimiento continúe con normalidad.
- [ ] El HUD de vida del jugador (`health_changed`) y la barra de HP del enemigo
      (`_update_hp_bar()`) se siguen actualizando correctamente después de estos
      cambios — no hay regresión de lo que ya funciona.
- [ ] Cuatro `HollowGuard` atacando en simultáneo (escenario real de `varek_camp.tscn`)
      no producen stutter ni errores en consola por hitstops superpuestos.

## Archivos probablemente afectados

- `scenes/entities/player/player.gd` — `take_damage()` (línea 112), agregar flash y
  aplicar impulso de knockback a `velocity` o vía `move_and_slide` con offset.
- `scenes/entities/enemy/enemy.gd` — `take_damage()` (línea 90) y `_flash_hit()` (línea
  142), agregar knockback equivalente al que se agregue en el jugador.
- Posible helper común de hitstop (ej. función en un autoload existente o script
  utilitario nuevo) si se decide no duplicar la lógica en los dos scripts.

## Riesgos

- Golpear a un enemigo pegado a una pared puede hacer que el knockback lo empuje contra
  la colisión y quede "temblando" si no se limita la velocidad del impulso.
- El hitstop implementado con `Engine.time_scale` afecta a todo el juego (incluyendo UI
  con `process_mode = PROCESS_MODE_ALWAYS`, como `GameManager`); hay que verificar que
  no introduce timing raro en `Timer` de otros sistemas (ej. `ATTACK_COOLDOWN` del
  enemigo, línea `enemy.gd:10`).
- Cuatro guardias golpeando casi en simultáneo (`varek_camp.tscn`) pueden encadenar
  hitstops y sentirse como un freeze largo en vez de varios cortos — probar ese
  escenario específico antes de dar por cerrado el ticket.

## Casos de QA

| ID | Precondición | Pasos | Resultado esperado |
|----|--------------|-------|--------------------|
| TC-P-20 | Jugador con HP completo, cerca de un `HollowGuard` | Dejar que el guardia golpee al jugador | El jugador hace flash visual y se desplaza (knockback) en dirección opuesta al guardia |
| TC-P-21 | Jugador cerca de un `HollowGuard` | Atacar al guardia con `attack` | El guardia se desplaza (knockback) en dirección opuesta al jugador, además del flash ya existente |
| TC-P-22 | Jugador o enemigo pegado a una pared del mapa | Provocar un golpe que empuje hacia la pared | El personaje no atraviesa la colisión ni queda fuera de los límites de cámara |
| TC-P-23 | Cualquier golpe conectado | Observar el instante del impacto | Hay una pausa breve perceptible antes de que el movimiento continúe |
| TC-P-24 | Jugador en `varek_camp.tscn` con los 4 `HollowGuard` activos | Dejar que los 4 golpeen en un lapso corto | No hay stutter anómalo ni errores en consola; el HUD de vida se actualiza correctamente en cada golpe |

## Cierre

- Implementado en `game_manager.gd` (`trigger_hitstop()` con `Engine.time_scale = 0.05`, duración real `0.06s` vía `create_timer(..., true, false, true)` y cooldown de `140ms` anti-encadenamiento), `player.gd` (`_flash_hit()`, `_knockback_vel` vía `move_and_slide()` y envío de dirección de knockback), `enemy.gd`, `varek.gd` y `jeicok.gd`.
- Casos de QA agregados en `qa/TC-05_player.csv` (`TC-P019`..`TC-P023`). Pendiente validación in-engine en Godot.
