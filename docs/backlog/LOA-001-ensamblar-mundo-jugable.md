---
id: LOA-001
titulo: Ensamblar el mundo jugable — instanciar Jeicok y la salida norte en Valdrek
estado: backlog
prioridad: P0
estimacion: S
area: sistemas
depende_de: []
---

## ⚠️ PENDIENTE DE DEFINICIÓN

`valdrek.tscn` (la escena de "Nueva Partida" y "Continuar") carga
`assets/data/maps/afueras.tmj` — un mapa genérico de 50×50 tiles que **también** usa
`scenes/world/afueras/afueras.tscn`, una escena sin ninguna referencia entrante en el
repo (ni desde menú, ni desde ninguna transición). Al mismo tiempo existe
`assets/data/maps/valdrek_demo.tmj` (80×200 tiles), sin usar en ninguna escena.

No hay forma de resolver desde el repo cuál mapa está pensado para ser "Valdrek":
- Si es `afueras.tmj` (lo que carga hoy `valdrek.tscn`), entonces `afueras.tscn` es una
  escena huérfana/de prueba que se puede ignorar o borrar.
- Si es `valdrek_demo.tmj` (por nombre, el candidato obvio), entonces `valdrek.tscn`
  está apuntando al mapa equivocado y hay que corregir el `tmj_path` del `MapLoader`
  antes de posicionar nada dentro.

Esta decisión la tiene que tomar 🗺️ LEVEL (o el Game Director). Mientras no se resuelva,
este ticket no puede pasar a `listo`: las posiciones de Jeicok y de la salida norte
dependen directamente de qué mapa se usa (1600×1600 px vs. 2560×6400 px).

**Recomendación del analista (no es decisión):** usar `afueras.tmj`, porque es el mapa
que ya está cableado en la escena real de juego (`valdrek.tscn`) y no requiere tocar el
`MapLoader`. Cambiar a `valdrek_demo.tmj` implica editar `tmj_path` y volver a calibrar
todas las posiciones, con cero beneficio verificado (nadie confirmó que ese mapa esté
más terminado o sea más apropiado).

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
[node name="MapLoader" type="Node2D" parent="."]   # tmj_path = afueras.tmj
[node name="Player" parent="." instance=...]
[node name="HUD" parent="." instance=...]
```

Solo hay tres nodos: `MapLoader`, `Player`, `HUD`. No hay ningún NPC ni ninguna salida
instanciada.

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
  fijas (ej. `Vector2(1129, 5080)` para la Casa del Quince) que asumen un mapa mucho más
  grande que `afueras.tmj` (50×50 tiles = 1600×1600 px) — otra señal a favor de que estos
  props fueron pensados para `valdrek_demo.tmj` (80×200 = 2560×6400 px). Quedan fuera de
  alcance de este ticket (ver "No entra").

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
- Instanciar `Jeicok` (`jeicok.tscn`) dentro de `valdrek.tscn`, en una posición dentro
  de los límites jugables del mapa que carga `MapLoader` (según se resuelva la
  ambigüedad de arriba).
- Instanciar `NorthGate` (`north_gate.tscn`) dentro de `valdrek.tscn`, en una posición
  alcanzable a pie desde el spawn del jugador y dentro de los límites del mapa.
- Verificar en juego el recorrido completo: Valdrek → interactuar con Jeicok → arranca
  la quest → caminar hasta `NorthGate` → interactuar → transición a `varek_camp.tscn` →
  interactuar con Varek → caminar hasta `EXIT_POS` → interactuar → transición de vuelta
  a `valdrek.tscn`.
- Confirmar que, tras la ida y vuelta, el jugador no queda atascado en el borde del mapa
  ni fuera de los límites de cámara (`_apply_camera_limits` en `map_loader.gd:232`).

### No entra
- Resolver la ambigüedad del mapa por decisión propia — eso es lo que bloquea el pase a
  `listo`.
- `valdrek_props.gd` (edificios, humo, NPCs decorativos) y `valdrek_guard.gd` (guardia
  con diálogo de relleno) — no son necesarios para completar la quest y sus coordenadas
  hardcodeadas ya asumen un mapa distinto al que usa hoy `valdrek.tscn`. Si se resuelve
  la ambigüedad a favor de `valdrek_demo.tmj`, instanciarlos es candidato a un ticket
  aparte.
- Corregir el reseteo de stats al cambiar de zona (ver Riesgos) — se documenta acá
  porque este ticket es la primera transición de zona real del juego, pero el fix es
  responsabilidad de un ticket propio sobre `player.gd`/`GameManager`.
- Cualquier cambio a `map_loader.gd` para que lea capas de objetos del `.tmj` — no hace
  falta si Jeicok y la puerta se instancian directamente en la `.tscn`.
- Combate, audio, cierre de quest — cubiertos por otros bloques de M1.

## Criterios de aceptación

- [ ] `valdrek.tscn` tiene un nodo `Jeicok` instanciado desde `jeicok.tscn`, ubicado
      dentro del área caminable del mapa activo.
- [ ] `valdrek.tscn` tiene un nodo `NorthGate` instanciado desde `north_gate.tscn`,
      ubicado dentro del área caminable del mapa activo y alcanzable a pie desde
      `Vector2(512, 512)` (spawn actual del jugador).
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

- `scenes/world/valdrek/valdrek.tscn` — agregar nodos `Jeicok` y `NorthGate` con
  posición.
- `scenes/world/valdrek/north_gate.tscn` / `north_gate.gd` — sin cambios esperados,
  solo instanciar.
- `scenes/entities/npc/jeicok/jeicok.tscn` / `jeicok.gd` — sin cambios esperados, solo
  instanciar.
- `scenes/world/map_loader.gd` — solo si se decide cambiar `tmj_path` por la ambigüedad
  del mapa (fuera del alcance mínimo de este ticket).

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
- **Posiciones a ciegas.** Sin resolver qué mapa usa Valdrek, cualquier posición que se
  fije para Jeicok o la puerta puede quedar dentro de un tile bloqueante o fuera del
  área caminable real. Hay que probar en el editor, no solo calcular coordenadas.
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
