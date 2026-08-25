---
id: ADR-001
titulo: El juego se construye en 2D; el 3D queda para un futuro lejano
fecha: 2026-08-24
estado: aceptada
---

## Contexto

En junio de 2026 se abrió un frente de exploración en 3D (`player_3d`, `enemy_3d`,
`world_3d`, `enemy_soldier`, `character_viewer`, ~35 MB de modelos `.glb`/`.fbx`)
mientras la versión 2D ya tenía el juego construido: cuatro mapas en Tiled, la quest
"Las Cenizas que Quedan" completa con 7 caminos, dos NPCs mayores, inventario, HUD,
minimapa, diálogo, save e i18n.

El frente nunca se cerró. Durante tres meses, cada intento de retomar el proyecto
empezaba por resolver cuál de los dos juegos se estaba haciendo. El proyecto quedó
detenido desde el 2026-05-25.

La motivación del 3D era estética: buscar la identidad visual de Diablo, y la sensación
de que el 2D "queda plano".

## Opciones consideradas

1. **Mantener ambos en paralelo** — costo cero hoy, pero es exactamente la condición que
   mantuvo el proyecto detenido tres meses. Descartada.
2. **Migrar todo a 3D** — obliga a rehacer los cuatro mapas, los visuales de todos los
   NPCs, el combate, la cámara y el layout de UI. Suma rigging, blending de animaciones,
   iluminación, materiales y colisiones al trabajo de un solo dev. Estimado: 3 a 5 meses
   part-time para volver al punto actual. Descartada.
3. **2D como base definitiva** — cuesta sacar ~750 líneas del árbol de trabajo.
   Conserva todo el contenido, la narrativa y los sistemas. Elegida.

## Decisión

**El juego se construye en 2D.** El prototipo 3D sale del árbol de trabajo y queda
preservado en la historia de git.

## Por qué

- La referencia estética declarada del proyecto (Sea of Stars) es 2D. El 3D alejaba del
  objetivo visual, no acercaba.
- El costo asimétrico es decisivo: elegir 2D cuesta ~750 líneas; elegir 3D cuesta el
  juego entero.
- El objetivo declarado del Game Director es **hacer el juego jugable**. El 3D es el
  camino más largo posible hacia ese objetivo.
- No se pierde nada: el prototipo 3D y los modelos están commiteados y pusheados en
  `wip/respaldo-2026-06`. Se recuperan cuando se quiera.

**Lo que se sacrifica:** la identidad visual tridimensional que motivó la exploración.
Se acepta conscientemente y se posterga a un futuro lejano, después de que el juego sea
jugable y esté terminado.

## Consecuencias

- `scenes/entities/player_3d/`, `scenes/entities/enemy_3d/`, `scenes/world/world_3d/`,
  `scenes/entities/enemy_soldier/` y `scenes/character_viewer/` salen del árbol activo.
- `assets/models/` queda parkeado, no borrado: es la fuente candidata para pre-renderizar
  sprites al estilo Diablo II si se decide atacar la identidad visual desde el 2D.
- Se destraba el agente `refactor`, que estaba bloqueado esperando esta decisión.
- La próxima decisión pendiente es qué significa exactamente "jugable" (alcance del
  vertical slice).
