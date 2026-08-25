---
id: ADR-003
titulo: Valdrek es valdrek_demo.tmj; el tmj_path actual es un bug
fecha: 2026-08-24
estado: aceptada
---

## Contexto

`scenes/world/valdrek/valdrek.tscn` carga `assets/data/maps/afueras.tmj` (50×50 tiles =
1600×1600 px). Existe además `assets/data/maps/valdrek_demo.tmj` (80×200 tiles =
2560×6400 px) sin usar en ninguna escena. LOA-001 quedó bloqueado porque las posiciones
de Jeicok y de la salida norte dependen de cuál mapa sea Valdrek.

## Opciones consideradas

1. **`afueras.tmj`** — es el que ya está cableado; no requiere tocar el `MapLoader`.
   Era la recomendación inicial del analista, por costo cero.
2. **`valdrek_demo.tmj`** — el nombre lo sugiere, pero exige corregir el `tmj_path`.

## Decisión

**Valdrek es `valdrek_demo.tmj`.** El `tmj_path` de `valdrek.tscn` está mal y se corrige.

## Por qué

No es preferencia: es evidencia dura en el contenido ya escrito.

Los waypoints de Jeicok (`jeicok.gd:5-11`), con comentarios de tile propios del autor:

    Vector2(1120, 5600),  # oeste plaza  (tile 35,175)
    Vector2(1280, 5408),  # norte-Quince (tile 40,169) — pausa larga

`y = 5600` es imposible en un mapa de 1600 px de alto. Encaja exactamente en uno de
6400 px. Lo mismo en `valdrek_props.gd`: Casa del Quince en `Vector2(1129, 5080)`,
herrería en `(470, 5900)`.

El contenido de Valdrek fue diseñado para un mapa de 2560×6400. La ruta actual a
`afueras.tmj` es casi seguro un residuo del experimento 3D, no una decisión.

**Lo que se sacrifica:** nada. Es la corrección de un bug.

## Consecuencias

- `valdrek.tscn` corrige `tmj_path` a `res://assets/data/maps/valdrek_demo.tmj`.
- El spawn del jugador en `Vector2(512, 512)` hay que recalibrar: pertenece al mapa viejo.
- `valdrek_props.gd` y `valdrek_guard.gd` dejan de ser código huérfano — sus coordenadas
  recién ahora tienen sentido. Instanciarlos es un ticket aparte, fuera de LOA-001.
- `scenes/world/afueras/afueras.tscn` queda como escena sin referencias entrantes.
  No se borra todavía: puede ser una zona legítima pendiente de conectar.
- **LOA-001 queda desbloqueado.**
