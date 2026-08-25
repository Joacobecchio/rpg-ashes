---
id: LOA-003
titulo: Muerte del jugador y respawn
estado: backlog
prioridad: P1
estimacion: M
area: gameplay
depende_de: [LOA-002]
---

## ⚠️ PENDIENTE DE DEFINICIÓN

Hoy morir borra la partida guardada y expulsa al jugador al menú principal
(`player.gd:131-133`, ver "Estado actual"). Para una demo narrativa de 20-30 minutos
centrada en una quest de decisiones morales, eso significa que un jugador que muere una
vez pierde todo el progreso de la sesión y tiene que rehacer diálogos y decisiones desde
cero. No hay forma de saber leyendo el repo si eso es la intención (permadeath como
elección de diseño) o simplemente el estado más simple posible de implementar mientras
no había nada más urgente.

Esto no lo puede decidir el analista ni el dev por su cuenta — es una decisión de
⚙️ SYSTEMS (y probablemente 📖 NARRATIVE, porque afecta si el jugador puede "perder" una
decisión de la quest a mitad de camino). Preguntas concretas que hay que responder antes
de poder pasar este ticket a `listo`:

1. **¿Dónde reaparece el jugador al morir?** Opciones evidentes con lo que ya existe en
   el repo: en el spawn de la escena actual (`Vector2(512, 512)` en Valdrek,
   `Vector2(430, 500)` en Varek Camp), en el último punto de guardado
   (`SaveSystem.load_data()`), o en un punto de reaparición explícito por zona que no
   existe todavía.
2. **¿Se conserva el HP al reaparecer, o vuelve a full?** ¿Hay algún castigo (perder
   parte del oro/XP) o es solo una interrupción sin penalidad, acorde a "decente, no
   profundo"?
3. **¿Se sigue borrando el save al morir, o se conserva?** Borrar el save en cada muerte
   es agresivo para una demo de 20-30 minutos con combate "decente, no profundo" — un
   jugador que pierde por descuido contra un `HollowGuard` pierde la partida entera, no
   solo el combate.
4. **¿Puede el jugador morir durante un diálogo o una cinemática de la quest, o el
   combate está acotado a zonas específicas (ej. solo Varek Camp)?** Afecta si hace
   falta lógica para no interrumpir el diálogo de Jeicok/Varek con una muerte a mitad de
   frase.

Este ticket queda en `backlog` con las preguntas de arriba como bloqueo. No se proponen
respuestas porque son decisiones de diseño, no hallazgos de código.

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
_(a definir una vez cerradas las preguntas de diseño de arriba — no se puede fijar
alcance ni criterios de aceptación sin esa decisión)._

### No entra
- Feedback de golpe, knockback, hitstop en combate normal — LOA-002.
- Cualquier sistema de "vidas" o penalidad económica que no exista hoy en `StatsSystem`
  (ej. perder oro) — sería una mecánica nueva de balance y requiere spec de ⚙️ SYSTEMS
  igual que el punto de reaparición.
- Muerte de NPCs o enemigos — ya está cubierta en `enemy.gd:_on_death()` y no cambia.
- Pantallas de cierre de quest por camino completado — bloque B3 de M1, ticket aparte.

## Criterios de aceptación

_(pendientes — se redactan cuando SYSTEMS/NARRATIVE resuelvan dónde reaparece el
jugador, si se conserva el HP y el save, y si la muerte puede interrumpir un diálogo de
quest)._

## Archivos probablemente afectados

- `scenes/entities/player/player.gd` — `_on_death()` (línea 131) es el punto de entrada
  del cambio, independientemente de qué se decida.
- `scripts/autoloads/save_system.gd` — si se decide no borrar el save al morir, cambia
  el comportamiento de `delete_save()` en este flujo (sin tocar el resto de sus usos).
- `scripts/autoloads/game_manager.gd` — candidato para guardar un punto de reaparición
  si la decisión es "último checkpoint" en vez de "spawn de la escena actual".
- `scripts/autoloads/transition.gd` — si se decide que la muerte necesita un fade o
  mensaje distinto al de una transición de zona normal.

## Riesgos

- Si se decide conservar el save al morir, hay que revisar el bug ya detectado en
  LOA-001 (reseteo de stats al cambiar de escena vía `GameManager.save_applied`) porque
  un respawn que cambia de escena (ej. de Varek Camp de vuelta a Valdrek) puede pisar el
  HP recién restaurado con los valores por defecto de `StatsSystem.create_character()`
  en `player.gd:20-28`, exactamente igual que en una transición de zona normal.
- `SaveSystem` devuelve floats donde guardó ints en el round-trip por JSON (deuda ya
  detectada) — si el respawn depende de releer `stats.hp`/`stats.max_hp` desde el save,
  hay que verificar que no se rompe ninguna comparación por tipo.
- Morir en medio de una conversación de Jeicok o Varek (si el combate no está acotado a
  zonas sin diálogo activo) puede dejar `DialogueManager` en un estado inconsistente —
  a evaluar una vez que se sepa si la muerte puede ocurrir durante diálogo.

## Casos de QA

_(pendientes — dependen de los criterios de aceptación, que dependen de la decisión de
diseño de arriba)._
