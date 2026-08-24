# Progreso — Legacy of Ashes

Log cronológico de sesiones de trabajo. Más nuevo arriba.
Lo mantiene el agente `analista`.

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
