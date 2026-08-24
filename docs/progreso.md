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
- ~58 archivos sin trackear, ~3.700 líneas sin commitear. Sin respaldo en git.
- Pivote 2D → 3D a medio hacer: conviven `player.gd`/`player_3d.gd`,
  `enemy.gd`/`enemy_3d.gd`, mapas 2D y `scenes/world/world_3d/`. Decisión abierta.
- Quest "Las Cenizas que Quedan" completa, 7 caminos (A–F2).
- `jeicok.gd` 2.239 líneas y `varek.gd` 2.021 líneas — diálogo hardcodeado, deuda #1.
- 168 casos de QA en `qa/`.

**Decisiones:** ninguna todavía.
**Siguiente:** decidir 2D vs 3D y asegurar el trabajo sin commitear.
