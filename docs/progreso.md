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
