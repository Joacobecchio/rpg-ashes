---
id: LOA-001
titulo: Ensamblar el mundo jugable — instanciar Jeicok y la salida norte en Valdrek
estado: hecho
prioridad: P0
estimacion: S
area: sistemas
depende_de: []
---

## Decisión de mapa — ver ADR-003

[ADR-003](../decisiones/ADR-003-valdrek-es-valdrek-demo.md) cierra la ambigüedad que
tenía este ticket: **Valdrek es `assets/data/maps/valdrek_demo.tmj`** (80×200 tiles =
2560×6400 px). El `tmj_path` que hoy carga `valdrek.tscn`
(`assets/data/maps/afueras.tmj`, 50×50 tiles = 1600×1600 px) es un bug, no una decisión
de diseño — la evidencia son los waypoints de Jeicok (`jeicok.gd:5-11`) y las
coordenadas de `valdrek_props.gd`, que solo tienen sentido dentro de un mapa de
6400 px de alto.

La recomendación original del analista (usar `afueras.tmj` por costo cero, sin tocar el
`MapLoader`) queda **desestimada**: minimizaba el esfuerzo de este ticket puntual, pero
ignoraba que todo el contenido de Jeicok y los props de Valdrek ya estaba escrito para
el mapa grande. Corregir el `tmj_path` es más barato que reescribir ese contenido.

**Ticket desbloqueado. Pasa a `listo`.**

## Contexto

M1 define como criterio de salida que una persona pueda abrir el juego y completar uno
de los siete caminos de la quest "Las Cenizas que Quedan" en 20-30 minutos, sin crashes.
Ese recorrido requiere: llegar a Valdrek → encontrar a Jeicok → salir hacia el norte →
llegar al campamento de Varek → resolver la quest → volver.

Hoy ese recorrido es imposible de principio a fin. Este ticket es el bloqueante de todo
M1: sin él, ningún otro bloque (combate, audio, cierre de quest, QA) es verificable
jugando, porque el jugador nunca llega a interactuar con nadie.

## Estado actual

Verificado leyendo `scenes/world/valdrek/valdrek.tscn` completo:

```
[node name="Valdrek" type="Node2D"]
[node name="MapLoader" type="Node2D" parent="."]   # tmj_path = afueras.tmj (bug, ver ADR-003)
[node name="Player" parent="." instance=...]       # position = Vector2(512, 512) — del mapa viejo
[node name="HUD" parent="." instance=...]
```

Solo hay tres nodos: `MapLoader`, `Player`, `HUD`. No hay ningún NPC ni ninguna salida
instanciada. `tmj_path` es un `@export var` de `map_loader.gd:3` (default
`mapv1.tmj`), seteado por instancia en cada `.tscn` — corregirlo en `valdrek.tscn` es un
cambio de una línea, no toca `map_loader.gd`.

- `scenes/entities/npc/jeicok/jeicok.tscn` existe (script `jeicok.gd`, ~2.239 líneas,
  quest completa) pero no está instanciado en ninguna escena del repo (`grep` de
  `jeicok.tscn` en `*.gd`/`*.tscn` no devuelve resultados fuera del propio archivo).
- `scenes/world/valdrek/north_gate.tscn` existe (`north_gate.gd`, 57 líneas: dibuja un
  arco con `ColorRect`, muestra prompt `[ F ]` a 70px de rango, y en `_on_interact()`
  —línea 57— hace `Transition.to_scene("res://scenes/world/varek_camp/varek_camp.tscn")`)
  pero tampoco está instanciado en ninguna escena.
- `scenes/world/map_loader.gd` (258 líneas, leído completo) solo construye tileset,
  tilemap, colisión por bordes, paredes de límite y límites de cámara a partir del
  `.tmj`. No lee capas de objetos ni spawnea nada — y de hecho `afueras.tmj` no tiene
  ninguna capa `objectgroup` (solo 3 capas `tilelayer`), así que aunque `map_loader.gd`
  las leyera, no habría nada que spawnear desde el mapa actual.
- `scenes/world/valdrek/valdrek_props.gd` y `valdrek_guard.gd` existen como scripts
  sueltos (sin `.tscn` propio) y tampoco están referenciados en ninguna escena.
  `valdrek_props.gd` dibuja edificios/humo/NPCs decorativos por código a coordenadas
  fijas (ej. `Vector2(1129, 5080)` para la Casa del Quince, `Vector2(470, 5900)` para la
  herrería) que solo tienen sentido dentro de `valdrek_demo.tmj` (80×200 = 2560×6400 px)
  — confirmado por ADR-003. Dejan de ser código huérfano una vez corregido el
  `tmj_path`, pero instanciarlos sigue fuera de alcance de este ticket: ver
  [LOA-004](LOA-004-instanciar-props-guardias-valdrek.md).

Del otro lado, `varek_camp.tscn` **sí** está completo: `Player`, cuatro `HollowGuard`,
`Varek` (instanciado en `Vector2(430, 195)`) y `HUD`. `varek_camp.gd` (71 líneas, leído
completo) ya tiene salida sur funcional: `_check_south_exit()` detecta cercanía a
`EXIT_POS = Vector2(430, 620)` y en `_unhandled_input()` línea 71 hace
`Transition.to_scene("res://scenes/world/valdrek/valdrek.tscn")`. No hace falta tocar
`varek_camp.tscn` para este ticket — solo verificar que el ida y vuelta funciona una vez
que exista la puerta norte del lado de Valdrek.

Confirmado también: `valdrek.tscn` es la escena real de entrada al juego —
`character_creation.gd:33` (`NEW_GAME_SCENE`) y `main_menu.gd:6` (`CONTINUE_SCENE`)
apuntan los dos a `res://scenes/world/valdrek/valdrek.tscn`.

## Alcance

### Entra
- Corregir `tmj_path` de `MapLoader` en `valdrek.tscn`, de
  `res://assets/data/maps/afueras.tmj` a `res://assets/data/maps/valdrek_demo.tmj`.
- Recalibrar la posición del `Player` en `valdrek.tscn`: `Vector2(512, 512)` pertenece
  al mapa de 1600×1600 y no es válida en el mapa de 2560×6400. Fijar un spawn dentro del
  área caminable de `valdrek_demo.tmj`, probado en el editor (no calculado a ciegas).
- Instanciar `Jeicok` (`jeicok.tscn`) dentro de `valdrek.tscn`, en una posición dentro
  de los límites jugables de `valdrek_demo.tmj` — coherente con los waypoints que ya
  tiene `jeicok.gd:5-11` (ej. `Vector2(1120, 5600)`, `Vector2(1280, 5408)`).
- Instanciar `NorthGate` (`north_gate.tscn`) dentro de `valdrek.tscn`, en una posición
  alcanzable a pie desde el nuevo spawn del jugador y dentro de los límites del mapa.
- Verificar en juego el recorrido completo: Valdrek → interactuar con Jeicok → arranca
  la quest → caminar hasta `NorthGate` → interactuar → transición a `varek_camp.tscn` →
  interactuar con Varek → caminar hasta `EXIT_POS` → interactuar → transición de vuelta
  a `valdrek.tscn`.
- Confirmar que, tras la ida y vuelta, el jugador no queda atascado en el borde del mapa
  ni fuera de los límites de cámara (`_apply_camera_limits` en `map_loader.gd:232`).

### No entra
- `valdrek_props.gd` (edificios, humo, NPCs decorativos) y `valdrek_guard.gd` (guardia
  con diálogo de relleno) — no son necesarios para completar la quest. Instanciarlos es
  [LOA-004](LOA-004-instanciar-props-guardias-valdrek.md), que depende de este ticket.
- Corregir el reseteo de stats al cambiar de zona (ver Riesgos) — se documenta acá
  porque este ticket es la primera transición de zona real del juego, pero el fix es
  responsabilidad de un ticket propio sobre `player.gd`/`GameManager`.
- Cualquier cambio a `map_loader.gd` para que lea capas de objetos del `.tmj` — no hace
  falta si Jeicok y la puerta se instancian directamente en la `.tscn`.
- Borrar `afueras.tmj` / `afueras.tscn` — quedan sin referencias entrantes pero no se
  tocan (ver ADR-003, Consecuencias).
- Combate, audio, cierre de quest — cubiertos por otros bloques de M1.

## Criterios de aceptación

- [ ] `MapLoader.tmj_path` en `valdrek.tscn` es
      `res://assets/data/maps/valdrek_demo.tmj`.
- [ ] La posición del nodo `Player` en `valdrek.tscn` ya no es `Vector2(512, 512)`;
      queda dentro del área caminable de `valdrek_demo.tmj`, verificado abriendo el
      mapa en el editor (no en negro, no dentro de colisión).
- [ ] `valdrek.tscn` tiene un nodo `Jeicok` instanciado desde `jeicok.tscn`, ubicado
      dentro del área caminable del mapa activo.
- [ ] `valdrek.tscn` tiene un nodo `NorthGate` instanciado desde `north_gate.tscn`,
      ubicado dentro del área caminable del mapa activo y alcanzable a pie desde el
      nuevo spawn del jugador.
- [ ] Al acercarse a Jeicok a menos de la distancia de interacción de su script, aparece
      el prompt de interacción y `F` abre el diálogo de la quest.
- [ ] Al acercarse a `NorthGate` a menos de 70px (`INTERACT_RANGE`), aparece `[ F ]` y al
      presionar `F` la escena cambia a `varek_camp.tscn` sin error en consola.
- [ ] Desde `varek_camp.tscn`, acercarse a `EXIT_POS = Vector2(430, 620)` a menos de 70px
      muestra el prompt de retorno y `F` cambia la escena de vuelta a `valdrek.tscn` sin
      error en consola.
- [ ] Tras volver a `valdrek.tscn`, el jugador aparece dentro de los límites de cámara
      del mapa (no en negro, no fuera de bounds).
- [ ] Ningún paso del recorrido anterior genera error o warning nuevo en la consola de
      Godot (además de los ya conocidos y documentados en deuda).

## Archivos probablemente afectados

- `scenes/world/valdrek/valdrek.tscn` — corregir `tmj_path` del `MapLoader`,
  recalibrar `position` del `Player`, agregar nodos `Jeicok` y `NorthGate` con posición.
- `scenes/world/valdrek/north_gate.tscn` / `north_gate.gd` — sin cambios esperados,
  solo instanciar.
- `scenes/entities/npc/jeicok/jeicok.tscn` / `jeicok.gd` — sin cambios esperados, solo
  instanciar.
- `scenes/world/map_loader.gd` — sin cambios esperados; `tmj_path` se corrige por
  instancia en `valdrek.tscn`, no en el script.

## Riesgos

- **Reseteo de stats al cruzar de zona.** `player.gd:20-28` llama a
  `StatsSystem.create_character(...)` en cada `_ready()`, sin condicionarlo a si ya hay
  un personaje cargado. `_apply_save_if_exists()` (línea 30) solo reaplica los datos
  guardados si `GameManager.save_applied == false`; ese flag se pone en `true` la
  primera vez que se aplica (línea 46) y solo se resetea a `false` en
  `main_menu.gd:153` (al tocar "Continuar"). Resultado: la **primera** carga de
  `valdrek.tscn` en la sesión aplica el save correctamente, pero la transición de
  `valdrek.tscn` → `varek_camp.tscn` → `valdrek.tscn` que habilita este ticket vuelve a
  ejecutar `_ready()` sin volver a aplicar el save, así que HP/XP/nivel quedan
  pisados por los valores por defecto de `create_character("human", "warrior", ...)`
  en cada cambio de escena. Este ticket es la primera vez que ese bug se vuelve
  visible en juego (hasta ahora no había ninguna transición real). No se corrige acá,
  pero hay que jugarlo sabiendo que el jugador puede "perder" progreso de combate al
  cruzar la puerta norte — candidato a ticket P0/P1 aparte antes de cerrar M1.
- **Posiciones a ciegas.** `valdrek_demo.tmj` es 4x más grande que el mapa que se usaba
  hasta ahora (2560×6400 vs. 1600×1600). Cualquier posición que se fije para el spawn
  del jugador, Jeicok o la puerta a partir de los comentarios de tile de `jeicok.gd`
  puede igual quedar dentro de un tile bloqueante o fuera del área caminable real si no
  se prueba en el editor — los comentarios indican intención de diseño, no garantizan
  que el tile sea walkable hoy.
- **`get_nodes_in_group("player")[0]`** se usa en `map_loader.gd:236`, `north_gate.gd:49`
  y `varek_camp.gd:64` para encontrar al jugador. Con un solo jugador no rompe nada,
  pero es la misma deuda de "cierra la puerta al co-op" ya detectada — no se toca acá.

## Casos de QA

| ID | Precondición | Pasos | Resultado esperado |
|----|--------------|-------|--------------------|
| TC-N-30 | Partida nueva, jugador en spawn de Valdrek | Caminar hacia Jeicok e interactuar con `F` | Se abre el diálogo de Jeicok / arranca la quest |
| TC-N-31 | Jugador en Valdrek | Caminar hasta `NorthGate`, esperar a que aparezca `[ F ]`, presionar `F` | Cambia de escena a `varek_camp.tscn` sin errores en consola |
| TC-N-32 | Jugador recién llegado a `varek_camp.tscn` | Observar la escena | Varek está visible en `Vector2(430, 195)`, los 4 `HollowGuard` están presentes |
| TC-N-33 | Jugador en `varek_camp.tscn` | Caminar hasta cerca de `EXIT_POS`, presionar `F` | Cambia de escena a `valdrek.tscn` sin errores en consola |
| TC-N-34 | Jugador vuelve a Valdrek desde el campamento | Observar posición y cámara | El jugador está dentro de los límites del mapa, la cámara no muestra fuera de bounds |
| TC-N-35 | Jugador con HP/XP modificados en Valdrek antes de cruzar | Cruzar a `varek_camp.tscn` y volver | Documentar si HP/XP se resetean (bug conocido, no bloquea el ticket pero debe quedar registrado en la sesión de QA) |

## Cierre

- Implementado en commit `efc13d7` (`scenes/world/valdrek/valdrek.tscn`: `tmj_path = valdrek_demo.tmj`, spawn `Player` en `(1280, 5824)`, `Jeicok` en `(1280, 5600)` y `NorthGate` en `(1280, 4960)`).
- El riesgo de reseteo de stats al cruzar de zona (y la persistencia de estado de `Jeicok`, `Varek` y `HollowGuard` al volver de una transición o cargar partida) se resolvió en la sesión siguiente vía `GameManager.player_stats`, `SaveSystem._normalize_loaded_ints`, `main_menu._on_continue()` y los `_ready()` de NPCs.
