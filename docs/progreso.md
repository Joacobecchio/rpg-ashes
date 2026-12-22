# Progreso — Legacy of Ashes

Log cronológico de sesiones de trabajo. Más nuevo arriba.
Lo mantiene el agente `analista`.

---

## MILESTONE ACTIVO — M1: Demo jugable "Las Cenizas que Quedan"

**Definido:** 2026-08-24 · **Estimado:** 6-10 semanas part-time
**Decisiones que lo sustentan:** [ADR-001](decisiones/ADR-001-2d-como-base.md) · [ADR-002](decisiones/ADR-002-demo-narrativa-primero.md)

### Criterio de salida
> Una persona que nunca vio el juego lo abre, juega 20-30 minutos, completa uno de los
> siete caminos de la quest y ve una pantalla de cierre. Sin crashes.

Mientras eso no se cumpla, M1 no está terminado. Nada más define "listo".

### Bloques de trabajo

| # | Bloque | Por qué está |
|---|--------|--------------|
| B0 | Ensamblar el mundo jugable | `valdrek.tscn` solo tiene `MapLoader` + `Player` + `HUD`. Jeicok y la salida norte no están instanciados en ninguna escena — la quest es inalcanzable jugando. Bloquea todo lo demás. |
| B1 | Combate que se sienta | Feedback de golpe, knockback, hitstop, muerte del player y respawn. `player.gd` hoy son 197 líneas básicas. |
| B2 | Audio mínimo | Una pista ambiente + ~8 SFX. Es lo que más cambia la percepción por unidad de esfuerzo. |
| B3 | Cierre de quest | Pantalla de final por camino. Hoy la quest resuelve pero el juego no termina. |
| B4 | Cargar partida desde el menú | `SaveSystem` existe, no hay pantalla de carga. |
| B5 | Pasada de QA de los 7 caminos | Con los 168 casos de `qa/`. |
| B6 | Pulido | Transiciones, prompts, feedback de UI. |

### Explícitamente FUERA de M1
Skills · loot con rareza · level-up y UI de stats · dungeon procedural ·
refactor de diálogo a datos · 3D · i18n completo · co-op · zonas nuevas

Esta lista es tan importante como la de arriba. Si algo de acá aparece en un ticket
de M1, el ticket está mal.

---

## 2026-12-22 — Implementación de bloque B2: Audio mínimo (LOA-006)

**Tickets creados/cerrados:** `LOA-006` → `hecho`.

**Cambios implementados:**
- `scripts/tools/generate_audio_b2.py` + `assets/audio/`: 1 pista ambiente en loop (`ambient_ash.wav`) y 8 SFX (`swing`, `hit`, `crit`, `player_hurt`, `death`, `ui_click`, `item_pickup`, `ending`) en WAV PCM 16-bit (~707 KB totales, reemplazables 1:1).
- `scripts/autoloads/audio_manager.gd` (registrado en `project.godot`): autoload `PROCESS_MODE_ALWAYS` con pool de 6 `AudioStreamPlayer` para SFX, loop continuo de ambiente con fade-in, variación sutil de pitch y `toggle_mute()`.
- `settings.gd`: agregado botón de **SONIDO / AUDIO** (*Activado / Silenciado*, actualizado en vivo al cambiar idioma).
- Hooks de SFX integrados en `player.gd`, `enemy.gd`, `varek.gd`, `jeicok.gd`, `inventory_system.gd`, `dialogue_box.gd`, `main_menu.gd`, `pause_menu.gd` y `ending_screen.gd`.

**QA actualizado:**
- `TC-06_ui.csv`: agregados `TC-U059`..`TC-U062` (total del plan: **274 casos**).

**Estado de M1:** Todos los bloques funcionales (**B0, B1, B2, B3 y polish**) están implementados en código. Resta **B5 (pasada de QA in-engine en Godot de los 7 caminos)** y decidir merge a `master`.

---

## 2026-12-22 — Ambientación Valdrek (LOA-004), límites de Varek Camp y polish UI/i18n

**Tickets cerrados:** `LOA-004` → `hecho`.

**Cambios implementados:**
- **LOA-004 (`scenes/world/valdrek/valdrek.tscn`):** instanciados `ValdrekProps` en `(0, 0)` (8 edificios, 3 focos de humo, 6 NPCs estáticos) y dos guardias (`GuardQuince` en `(1135, 5350)` y `GuardNorth` en `(1160, 5010)`) con diálogos bilingües ES/EN fuera del radio de interacción de Jeicok y `NorthGate`.
- **Límites en `varek_camp.gd`:** agregadas paredes `StaticBody2D` perimetrales (`y >= 134`, `0..1280`, `0..720`) y límites de `Camera2D` para contener movimiento y knockback dentro del campamento.
- **Polish UI e i18n en vivo:**
  - `hud.gd`: muestra `stats["name"]` cuando está definido (fallback a la clase).
  - `intro.gd`: texto bilingüe según `I18nManager` y guarda `_transitioning` contra doble transición.
  - `settings.gd`, `pause_menu.gd`, `inventory_ui.gd`, `dialogue_box.gd`: actualización inmediata al cambiar de idioma (`I18nManager.language_changed`).

**QA actualizado:**
- `TC-04_npcs.csv`: agregados `TC-N034`..`TC-N037`.
- `TC-06_ui.csv`: agregados `TC-U057`..`TC-U058`.
- `TC-08_i18n.csv`: agregados `TC-L014`..`TC-L016` (total del plan: **270 casos**).

**Siguiente:** Bloque B2 (audio mínimo: pista ambiente + ~8 SFX) y pasada de QA en Godot de los 7 caminos (B5) para cerrar M1.

---

## 2026-12-22 — Implementación de bloque B3: Pantalla de cierre de quest (LOA-005)

**Tickets creados/cerrados:** `LOA-005` → `hecho`.

**Cambios implementados:**
- `scripts/systems/quest_endings.gd`: catálogo de los 7 epílogos (`A`, `B`, `C`, `D`, `E`, `F1`, `F2`) en ES neutro oscuro y EN, respetando la Regla de Oro narrativa, y lógica `should_show()` que evita repetición salvo la escalada `B → E`.
- `scenes/ui/ending/ending_screen.tscn` + `ending_screen.gd`: overlay `CanvasLayer` (layer 22, `PROCESS_MODE_ALWAYS`) con fade-in secuencial y botones *Seguir explorando* / *Volver al Menú* (ambos guardan partida antes de continuar o volver al menú).
- `game_manager.gd`, `dialogue_manager.gd`, `pause_system.gd`: flag persistente `demo_ending_shown`, `trigger_quest_ending(path_id, delay)` con respiro de 0.6s post-diálogo y bloqueo de pausa/inventario mientras el cierre está visible.
- `jeicok.gd` y `varek.gd`: conectados todos los cierres reales (`A`, `B`, `C`, `D`, `E`, `F1`, `F2` incluyendo variantes VDBM).

**QA actualizado:**
- `TC-03_quest_cenizas.csv`: agregados `TC-Q078`..`TC-Q085`.
- `TC-06_ui.csv`: agregados `TC-U053`..`TC-U056` (total del plan: **261 casos**).

**Siguiente:** Validar en Godot el recorrido completo hasta cierre de demo, luego `LOA-004` (props/guardias Valdrek) + polish (nombre en HUD, i18n en vivo, bordes `varek_camp`) y B2 (audio mínimo).

---

## 2026-12-22 — Implementación de bloque B1: LOA-002 (combate) y LOA-003 (muerte/respawn)

**Tickets movidos:** `LOA-002` → `hecho`, `LOA-003` → `hecho`.

**Cambios implementados:**
- **LOA-002 (Combate — feedback, knockback y hitstop):**
  - `game_manager.gd`: agregado `trigger_hitstop(0.06, 0.05)` con `SceneTree.create_timer(..., true, false, true)` (tiempo real independiente de `Engine.time_scale` y pausa) y cooldown de `140ms` para evitar encadenamientos cuando los 4 `HollowGuard` golpean en simultáneo.
  - `player.gd`: flash visual en las 3 capas de sprite (`_flash_hit()` con cancelación segura de tween previo), knockback resuelto vía `move_and_slide()` (respeta colisiones y bordes del mapa) y envío de `knockback_dir` al atacar.
  - `enemy.gd`, `varek.gd`, `jeicok.gd`: knockback bidireccional vía `move_and_slide()`, guardia `if hp <= 0: return` y disparo de `GameManager.trigger_hitstop()` en impactos.
- **LOA-003 (Muerte sin castigo y respawn — ADR-004):**
  - `player.gd`: captura `_spawn_position` al inicio de `_ready()` (antes de aplicar save); `_on_death()` deja de borrar `savegame.json` y de volver al menú principal; bloquea input/daño con `_dying`, restaura `hp = max_hp` (emitiendo `health_changed`) y reposiciona en `_spawn_position` conservando flags de quest e inventario.
  - `transition.gd`: agregado `flash_respawn(on_midpoint, on_finished)` para fundido breve carmesí/oscuro sin llamar a `DialogueManager.force_close()`.

**QA actualizado:**
- `TC-05_player.csv`: agregados `TC-P019`..`TC-P028` cubriendo todos los criterios de `LOA-002` y `LOA-003` (total del plan: **249 casos**).

**Siguiente:** Validar en Godot B0+B1 (`TC-P016..028`, `TC-N023..033`, `TC-S018..019`), y continuar con `LOA-004` (props/guardias de Valdrek) + bloques B2 (audio mínimo) y B3 (pantalla de cierre de quest).

---

## 2026-12-22 — Limpieza de repo, sincronización de docs y persistencia entre escenas (P0)

**Tickets actualizados:** `LOA-001` marcado como `hecho` (ya estaba implementado en `efc13d7`).

**Cambios implementados:**
- Eliminada carpeta huérfana `node_modules/` heredada de `phaser3-legacy`.
- **Persistencia de stats y equipo entre zonas:** `GameManager` mantiene `player_stats` en memoria (`set/get/has/clear_runtime_stats()`); `player.gd:_ready()` reutiliza esas stats al cambiar de escena en vez de reconstruirlas con `StatsSystem.create_character()`. Esto conserva HP/MP/XP/nivel y evita desincronizar bonos de ítems equipados en `InventorySystem`. `character_creation.gd:_start_new_run()` limpia `player_stats` al iniciar partida nueva.
- **Continuar respeta la escena guardada y tipos enteros:** `main_menu.gd:_on_continue()` lee `scene` desde `SaveSystem.load_data()` (con fallback seguro a `valdrek.tscn`) y limpia `player_stats` antes de recargar. `save_system.gd:load_data()` normaliza a `int` las claves numéricas de `stats` y `flags` (evita floats del round-trip JSON). `player.gd:_apply_save_if_exists()` resetea `DialogueManager` antes de aplicar `data["flags"]`.
- **Persistencia de NPCs y guardias al cambiar de zona o cargar partida:**
  - `jeicok.gd`: chequea `jeicok_dead` en `_on_ready_npc()` para no reaparecer; protege `take_damage()`/`_on_betrayal_death()` contra disparos múltiples durante el diálogo de muerte.
  - `varek.gd`: chequea `varek_dead` en `_ready()` para no reaparecer y restaura `State.PASSIVE` (grupo `enemy`) si `varek_deal_taken` es `true`, desbloqueando el retorno real de los Paths B, C, D y E.
  - `hollow_guard.gd`: chequea `varek_dead` en `_ready()` para no reaparecer una vez derrotado Varek.

**QA actualizado:**
- `TC-05_player.csv`: `TC-P016` reseteado a `SIN TESTEAR` tras el fix; agregado `TC-P018` (bonos de equipo al cruzar zonas).
- `TC-04_npcs.csv`: agregados `TC-N029`..`TC-N033` (persistencia de muerte de Jeicok/Varek/HollowGuard y retorno de `State.PASSIVE` en Paths B/C/D/E).
- `TC-07_save_load.csv`: agregados `TC-S018`..`TC-S019` (Continuar a escena real guardada + respeto por NPCs muertos).

**Siguiente:** Implementar bloque B1 (`LOA-002`: feedback de golpe/knockback/hitstop y `LOA-003`: muerte sin castigo y respawn) y validar en Godot los nuevos casos de QA.

---

## 2026-08-24 — Desbloqueo de LOA-001 y LOA-003 vía ADR-003 y ADR-004

**Tickets movidos:** LOA-001 → listo, LOA-003 → listo. Se creó LOA-004 (backlog, P2)
para instanciar `valdrek_props.gd` y `valdrek_guard.gd`, separado de LOA-001.

**Decisiones cerradas:**
- [ADR-003](decisiones/ADR-003-valdrek-es-valdrek-demo.md) — Valdrek es
  `valdrek_demo.tmj` (2560×6400 px), no `afueras.tmj`. El `tmj_path` actual de
  `valdrek.tscn` es un bug, no una decisión: los waypoints de Jeicok
  (`jeicok.gd:5-11`, ej. `y = 5600`) y las coordenadas de `valdrek_props.gd` solo tienen
  sentido en el mapa grande. La recomendación anterior del analista de usar
  `afueras.tmj` (por costo cero) queda desestimada por esta evidencia.
- [ADR-004](decisiones/ADR-004-muerte-sin-castigo.md) — al morir, el jugador reaparece
  en el punto de entrada de la escena activa con HP completo; la partida guardada no se
  borra y los flags de quest se conservan. La muerte es una interrupción, no un castigo
  — coherente con ADR-002 (combate "decente, no profundo" en M1).

**Cambios:** ninguno en el juego todavía — sesión de refinamiento de tickets, no de
implementación. LOA-001 y LOA-003 quedaron reescritos con Alcance, Criterios de
aceptación y Casos de QA completos, listos para que DEV los tome.

**Deuda nueva detectada:** ninguna nueva. Se reafirmó como riesgo documentado (no
bloqueante) que `enemy.gd` no chequea `DialogueManager.is_active()` antes de atacar —
relevante para LOA-003 porque en teoría un `HollowGuard` podría matar al jugador durante
un diálogo de Varek.

**Siguiente:** DEV puede tomar LOA-001 y/o LOA-003 en paralelo. LOA-004 queda en
`backlog` con una pregunta abierta para 🗺️ LEVEL / 📖 NARRATIVE (cantidad y ubicación de
guardias, línea de diálogo) antes de poder pasar a `listo`.

---

## 2026-08-24 — Refinamiento de los primeros tickets de M1

**Tickets creados:** LOA-001 (backlog, P0), LOA-002 (listo, P1), LOA-003 (backlog, P1).

**Hallazgo crítico:** `valdrek.tscn` (la escena real de "Nueva Partida" y "Continuar")
solo instancia `MapLoader`, `Player` y `HUD`. Ni Jeicok (`jeicok.tscn`) ni la salida
norte (`north_gate.tscn`) están instanciados en ninguna escena del repo, y
`map_loader.gd` no spawnea nada desde el `.tmj` (solo carga tiles). Consecuencia
directa: **la quest "Las Cenizas que Quedan" es inalcanzable jugando de punta a punta**
hoy — el jugador entra a un mapa vacío sin forma de llegar a Jeicok ni a Varek Camp. Se
agregó el bloque **B0** a M1, por encima de B1, porque sin esto ningún otro bloque es
verificable jugando. Se abrió LOA-001 para resolverlo. Queda en estado `backlog` (no
`listo`) porque además apareció una ambigüedad real que no se puede resolver desde el
repo: `valdrek.tscn` carga `afueras.tmj` (mapa que también usa la escena huérfana
`afueras.tscn`), mientras existe un `valdrek_demo.tmj` sin usar — no está claro cuál es
el mapa real de Valdrek. Queda marcado como ⚠️ PENDIENTE DE DEFINICIÓN para 🗺️ LEVEL.

**Cambios:** ninguno en el juego todavía — sesión de refinamiento, no de implementación.

**Decisiones:** ninguna cerrada. Dos quedaron explícitamente abiertas y documentadas en
los propios tickets: qué mapa usa Valdrek (LOA-001) y qué pasa cuando el jugador muere
—punto de reaparición, si se conserva el save, si hay penalidad— (LOA-003).

**Deuda nueva detectada:** ninguna nueva — se reafirmó y se referenció en riesgos la
deuda ya reportada por el agente dev (reseteo de stats al cambiar de zona vía
`GameManager.save_applied`, relevante para LOA-001 y LOA-003; floats en el round-trip de
`SaveSystem`; `get_nodes_in_group("player")[0]` cerrando la puerta al co-op; `hud.gd`
mostrando la clase en vez del nombre; CSVs de QA con filas de 12 columnas; conteo de QA
desactualizado en `CLAUDE.md` §6 — 168 vs. 194 casos reales). Ninguna de estas bloquea
LOA-001 o LOA-002, así que no se abrieron tickets propios todavía.

**Siguiente:** que 🗺️ LEVEL (o el Game Director) resuelva qué `.tmj` es Valdrek para
poder pasar LOA-001 a `listo`; que ⚙️ SYSTEMS defina el comportamiento de muerte/respawn
para poder pasar LOA-003 a `listo`. Mientras tanto, LOA-002 puede tomarse en paralelo —
no depende de ninguna de las dos decisiones.

---

## 2026-08-24 — Sesión de dirección: decisiones fundacionales

**Decisiones cerradas:**
- [ADR-001](decisiones/ADR-001-2d-como-base.md) — el juego se construye en 2D. El
  prototipo 3D sale del árbol activo, preservado en git. `assets/models/` queda parkeado
  como fuente candidata para pre-renderizar sprites estilo Diablo II.
- [ADR-002](decisiones/ADR-002-demo-narrativa-primero.md) — la primera versión jugable
  es una demo narrativa de 20-30 min, no un slice de action-RPG.

**Cambios:** definido el milestone M1 con criterio de salida y alcance cerrado.
**Deuda nueva detectada:** ninguna.
**Siguiente:** convertir los bloques B1-B6 en tickets refinados; sacar los scripts 3D
del árbol de trabajo.

---

## 2026-08-24 — Reactivación del proyecto

**Contexto:** El proyecto estuvo detenido desde el 2026-05-25 (último commit).
Se monta el equipo de agentes (`estratega`, `dev`, `analista`) y la estructura de
documentación para retomar el trabajo con proceso.

**Estado del repo al reactivar:**
- Último commit: `cd78c3c` — 2026-05-25.
- ~58 archivos sin trackear y ~3.700 líneas sin commitear → **respaldados** en la rama
  `wip/respaldo-2026-06`, en 5 commits temáticos (assets, prototipo 3D, contenido 2D,
  sistemas core, QA/tooling/docs). Falta push al remoto.
- Pivote 2D → 3D a medio hacer: conviven `player.gd`/`player_3d.gd`,
  `enemy.gd`/`enemy_3d.gd`, mapas 2D y `scenes/world/world_3d/`. Decisión abierta.
- Quest "Las Cenizas que Quedan" completa, 7 caminos (A–F2).
- `jeicok.gd` 2.239 líneas y `varek.gd` 2.021 líneas — diálogo hardcodeado, deuda #1.
- 168 casos de QA en `qa/`.

**Decisiones:** ninguna todavía.
**Siguiente:** push de `wip/respaldo-2026-06` al remoto, y decidir 2D vs 3D.
**Deuda nueva detectada:** el repo pesa ~207 MB en `.git` por assets binarios sin
git-lfs. Evaluar migración a LFS antes de que el historial crezca más.
