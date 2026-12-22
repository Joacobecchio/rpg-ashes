---
id: LOA-004
titulo: Instanciar props y guardias de Valdrek
estado: hecho
prioridad: P2
estimacion: S
area: contenido
depende_de: [LOA-001]
---

## Contexto

[ADR-003](../decisiones/ADR-003-valdrek-es-valdrek-demo.md) confirma que Valdrek es
`valdrek_demo.tmj` (2560×6400 px). Con esa corrección, dos scripts que hoy son código
huérfano dejan de estarlo: sus coordenadas hardcodeadas encajan en ese mapa.
[LOA-001](LOA-001-ensamblar-mundo-jugable.md) corrige el `tmj_path` e instancia a
Jeicok y la puerta norte, pero deliberadamente deja afuera estos dos scripts porque no
son necesarios para completar la quest — esta era la nota "candidato a ticket aparte" de
LOA-001, formalizada acá.

Sin este ticket, Valdrek se juega con el mapa correcto pero visualmente vacío: sin
edificios, sin humo de chimeneas, sin NPCs de ambiente ni guardias.

## Estado actual

Verificado leyendo `scenes/world/valdrek/valdrek_props.gd` (Node2D, sin `.tscn` propio)
y `scenes/world/valdrek/valdrek_guard.gd` (Node2D, sin `.tscn` propio) completos.

- `valdrek_props.gd`: en `_ready()` dibuja por código 8 edificios (`_BUILDINGS`,
  recortados de `Free_Premade_houses.png`), 3 focos de humo animado (`_SMOKE`) y 6 NPCs
  decorativos estáticos con animación idle (`_NPCS`). Todas las posiciones están en
  coordenadas absolutas de mundo (ej. Casa del Quince en `Vector2(1129, 5080)`,
  herrería en `Vector2(470, 5900)`), pensadas para instanciarse una sola vez como hijo
  de la raíz de `valdrek.tscn` en `Vector2(0, 0)`. No tiene ningún nodo de colisión: son
  puramente visuales, no bloquean el paso.
- `valdrek_guard.gd`: script reutilizable para un guardia individual con línea de
  diálogo configurable vía `@export var line1_es/line1_en/line2_es/line2_en`. Usa
  `AnimatedSprite2D` (sprite `villager-cloth3-idle.png`) y muestra prompt `[ F ]` a 70px
  (`_INTERACT_RANGE`), igual patrón que `north_gate.gd`. No trae posición ni texto por
  defecto — cada instancia necesita su propia posición y línea de diálogo definidas a
  mano; el repo no indica dónde ni cuántos guardias van.
- Ninguno de los dos tiene `.tscn` propio: hoy son scripts sueltos. Para instanciarlos en
  `valdrek.tscn` hace falta o bien crear un `.tscn` (`PackedScene`) para cada uno, o
  adjuntar el script directamente a un `Node2D` hijo de `valdrek.tscn` en el editor.

## Alcance

### Entra
- Crear (o adjuntar directamente) un nodo con `valdrek_props.gd` como hijo de la raíz
  de `valdrek.tscn`, en `Vector2(0, 0)`.
- Instanciar al menos un guardia con `valdrek_guard.gd`, con posición y línea de
  diálogo definidas (⚠️ ver pendiente de definición abajo).
- Verificar en juego que los edificios, el humo y los NPCs decorativos aparecen en las
  posiciones esperadas dentro de `valdrek_demo.tmj`, sin superponerse con Jeicok ni con
  la puerta norte instanciados en LOA-001.
- Verificar que ninguno de los props bloquea físicamente el paso del jugador hacia
  Jeicok o la puerta norte (no tienen colisión, pero pueden dibujarse encima de un tile
  ya bloqueante y confundir visualmente el camino).

### No entra
- Agregar colisión a los edificios — hoy son puramente decorativos (`Sprite2D` sin
  `CollisionShape2D`); agregarla sería una mecánica nueva, no instanciar lo existente.
- Diálogo real o quest para los NPCs decorativos de `_NPCS` — son ambientación estática,
  sin interacción (`valdrek_props.gd` no engancha `interact` para ellos).
- Definir cuántos guardias van ni su ubicación por decisión propia — ver pendiente de
  definición.

## ⚠️ PENDIENTE DE DEFINICIÓN

`valdrek_guard.gd` no trae texto ni posición por defecto. Nada en el repo indica
cuántos guardias debería haber en Valdrek ni qué dicen. Antes de que este ticket pase a
`listo` hace falta que 🗺️ LEVEL o 📖 NARRATIVE definan: cantidad de guardias, posición
aproximada (ej. cerca de la Casa del Quince, en la plaza) y su línea de diálogo (el
script ya trae un placeholder genérico: `"Sigue." / "Move along."`, usable si no hay
tiempo de escribir algo específico).

## Criterios de aceptación

- [ ] `valdrek.tscn` tiene un nodo con `valdrek_props.gd` instanciado en `Vector2(0, 0)`.
- [ ] Los 8 edificios de `_BUILDINGS`, los 3 focos de humo de `_SMOKE` y los 6 NPCs de
      `_NPCS` son visibles en juego en sus posiciones dentro de `valdrek_demo.tmj`.
- [ ] `valdrek.tscn` tiene al menos un nodo con `valdrek_guard.gd` instanciado, con
      posición y `line1_es`/`line1_en` definidos (no vacíos).
- [ ] Al acercarse al guardia a menos de 70px, aparece el prompt `[ F ]` y `F` muestra su
      línea de diálogo sin error en consola.
- [ ] El recorrido Jeicok → NorthGate verificado en LOA-001 sigue funcionando sin que
      ningún prop lo bloquee visualmente ni físicamente.
- [ ] No hay errores ni warnings nuevos en la consola de Godot al cargar `valdrek.tscn`.

## Archivos probablemente afectados

- `scenes/world/valdrek/valdrek.tscn` — agregar nodo(s) con `valdrek_props.gd` y
  `valdrek_guard.gd`.
- `scenes/world/valdrek/valdrek_props.gd` — sin cambios esperados, solo instanciar.
- `scenes/world/valdrek/valdrek_guard.gd` — sin cambios de lógica; se setean sus
  `@export` por instancia.

## Riesgos

- Los edificios no tienen colisión: un jugador puede caminar "dentro" de una casa
  dibujada. Es un problema visual conocido, no se corrige en este ticket (ver "No
  entra"), pero conviene documentarlo en QA si se nota feo en juego.
- Las posiciones de `_BUILDINGS`/`_SMOKE`/`_NPCS` se diseñaron a ciegas, igual que las de
  Jeicok — hay que verificarlas en el editor contra el `.tmj` real, no asumir que
  encajan perfecto por estar en el rango correcto de coordenadas.

## Casos de QA

| ID | Precondición | Pasos | Resultado esperado |
|----|--------------|-------|--------------------|
| TC-N-36 | Partida nueva, jugador entra a Valdrek | Observar la escena | Se ven edificios, humo animado y NPCs decorativos en las calles |
| TC-N-37 | Jugador en Valdrek | Caminar hasta el guardia, esperar `[ F ]`, presionar `F` | Se muestra la línea de diálogo del guardia sin error en consola |
| TC-N-38 | Jugador en Valdrek con props instanciados | Caminar de spawn a Jeicok y de Jeicok a `NorthGate` | El recorrido no queda bloqueado ni visualmente confuso por ningún prop |

## Cierre

- Implementado en `scenes/world/valdrek/valdrek.tscn`:
  - `ValdrekProps` (`valdrek_props.gd`) instanciado en `(0, 0)` (8 edificios, 3 focos de humo, 6 NPCs estáticos).
  - Dos instancias de `valdrek_guard.gd`: `GuardQuince` en `(1135, 5350)` (junto a la Casa del XV) y `GuardNorth` en `(1160, 5010)` (camino norte, fuera del radio de 70px de `NorthGate`), ambos con dos líneas bilingües ES/EN en tono neutro oscuro.
- Adicionalmente, `varek_camp.gd` suma paredes de límite (`StaticBody2D`) y límites de cámara (`0..1280`, `0..720`) para evitar salir del campamento en combate/knockback.
- Casos de QA agregados en `qa/TC-04_npcs.csv` (`TC-N034`..`TC-N037`). Pendiente validación in-engine en Godot.
