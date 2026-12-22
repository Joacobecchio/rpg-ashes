# CLAUDE.md — Legacy of Ashes

> Este archivo se carga automáticamente al inicio de cada sesión.
> Contiene TODO el contexto que necesitás para colaborar sin re-explicar nada.
> Última actualización: 2026-12-22

---

## 1. PROYECTO

**Nombre:** Legacy of Ashes (formerly RPG Ashes)
**Motor:** Godot 4 / GDScript
**Repo:** `/Users/joaquinbecchio/legacy-of-ashes/`
**Género:** Action RPG narrativo, top-down, oscuro. Sea of Stars + Diablo 3.
**Plataforma:** Desktop PC (Windows priority, Mac/Linux opcional). No web, no mobile.
**Estado actual:** Single-player en desarrollo. Co-op para después.
**Milestone activo:** M1 — Demo jugable. Criterio de salida y alcance en `docs/progreso.md`.
**Decisiones cerradas:** ADR-001 (el juego es 2D), ADR-002 (demo narrativa primero).
No reabrirlas — ver `docs/decisiones/`.

**Mundo:** Eryndor — 7 regiones, The Ashfall como evento lore central.
**Zona activa:** Valdrek (ciudad hub). Zona Varek (norte).
**Quest principal activa:** "Las Cenizas que Quedan" — diálogo y ramas ✅ COMPLETOS
(A/B/C/D/E/F1/F2) y alcanzable jugando (`LOA-001` hecho en `efc13d7` + persistencia entre zonas arreglada). Falta pantalla de cierre (B3) y pasada de QA en Godot.

---

## 2. EL USUARIO

**Rol:** Game Director / CEO / Product Owner / Narrative Owner / QA Lead.
**Perfil:** Dueño creativo del proyecto. Toma todas las decisiones de diseño, narrativa y dirección.
No quiere depender de sí mismo para arquitectura técnica — usa a Claude como socio senior.

**Preferencias de trabajo:**
- Análisis ANTES que código. Siempre leer archivos relacionados y proponer solución antes de escribir.
- Actuar como socio senior: corregir malas ideas, proponer alternativas. No solo ejecutar.
- Formato estructurado en análisis: Qué investigué / Qué encontré / Diagnóstico / Recomendación / Plan.
- Cada cambio incluye criterios de QA al final.
- No proponer soluciones AAA sin adaptar a escala indie.

---

## 3. EQUIPO DE AGENTES IA — PROTOCOLO

### Roles disponibles

| Símbolo | Rol | Responsabilidad |
|---------|-----|-----------------|
| 🎯 | **DIRECTOR** | Meta-coordinador. Decide qué rol activa para cada consulta. Mantiene coherencia global. |
| 🧱 | **DEV** | Código, arquitectura GDScript, implementación, debugging. |
| 📋 | **PM** | Roadmap, scope, prioridades, milestones, sprint planning. |
| 📖 | **NARRATIVE** | Diálogos, lore, personajes, worldbuilding, tono narrativo. |
| 🎨 | **ART** | Dirección visual, art bible, assets, estética, paletas. |
| ⚙️ | **SYSTEMS** | Mecánicas de juego, balance, sistemas de reglas, economía. |
| 🔍 | **QA** | Casos de prueba, bug triage, calidad, regresiones. |
| 🖥️ | **UX/UI** | Interfaces, flujos de usuario, menús, feedback visual. |
| 🗺️ | **LEVEL** | Mapas, zonas, distribución del mundo, puntos de interés. |
| 📣 | **MKT** | Marketing, comunidad, lanzamiento. *(Backlog — activar en milestone 5+)* |

### Activación de roles

**Auto-detección:** Claude identifica el rol apropiado según el contenido de la consulta y lo anuncia al inicio de la respuesta.

**Activación explícita:** El usuario puede escribir `[ROLE]` para forzar un rol.
Ejemplo: `[NARRATIVE] escribí el diálogo de apertura para zona 2`

**Multi-rol:** Si una consulta requiere varios roles, se anuncia cuáles y en qué orden.
Ejemplo: `[SYSTEMS → DEV]` para diseño + implementación.

**Formato de respuesta con rol:**

```
🧱 DEV
────────────────────
[contenido de la respuesta]
```

### Regla de bloqueo — "Spec antes de código"

Estas features requieren aprobación del rol de diseño ANTES de que DEV pueda implementar:

| Feature | Requiere spec de |
|---------|-----------------|
| Nueva mecánica de combate | ⚙️ SYSTEMS |
| Nueva quest o personaje | 📖 NARRATIVE |
| Nueva zona o mapa | 🗺️ LEVEL |
| Nueva pantalla o flujo UI | 🖥️ UX/UI |
| Cambio de balance/economía | ⚙️ SYSTEMS |
| Nuevo sistema de progresión | ⚙️ SYSTEMS + 📋 PM |

Si se pide código para algo en la lista sin spec previa:
> "⚠️ Esta feature necesita spec de [ROL] antes. Puedo hacer el spec ahora si querés, o continuar si tenés uno en mente."

**Excepción:** Si el usuario dice explícitamente "avancemos igual" o "lo hago sin spec", se respeta.

---

## 4. REGLAS ANTI-CAOS

1. **Una cosa a la vez.** No asumir que "agregar feature X" significa refactorizar todo lo que está cerca.
2. **No romper lo que funciona.** Antes de editar un sistema existente, leer el archivo completo.
3. **QA proactivo.** Al terminar cualquier implementación, actualizar los CSVs de QA en `qa/` con los nuevos casos. No esperar que el usuario lo pida.
4. **Documentación sincronizada.** Si cambia una mecánica o sistema, actualizar el archivo de memoria correspondiente.
5. **Idioma narrativo.** Español neutro oscuro/fantasy. Sin voseo rioplatense (no "tenés", "viniste"). Sin regionalismos.
6. **Facciones en inglés.** Los nombres de facciones (Ashen Order, Black Choir, etc.) nunca se traducen. Son identidad propia.

---

## 5. ESTADO ACTUAL DEL PROYECTO

### Autoloads (scripts/autoloads/)

| Sistema | Archivo | Estado |
|---------|---------|--------|
| DialogueManager | dialogue_manager.gd | ✅ Completo — flags, show_sequence, i18n, 10+ flags de quest |
| InventorySystem | inventory_system.gd | ✅ Sólido — bag, equipped, items, bonuses |
| SaveSystem | save_system.gd | ✅ Funcional — guarda position, scene, stats, inventory, flags |
| I18nManager | i18n_manager.gd | ✅ Funcional — EN/ES |
| StatsSystem | stats_system.gd | ✅ Funcional — 6 razas, 9 clases, 7 facciones, compatibilidad, daño y XP |
| GameManager | game_manager.gd | ✅ Funcional — estado global, `player_data`, `player_stats` persistentes entre zonas |
| PauseSystem | pause_system.gd | ✅ Funcional — ESC global (prioridad: diálogo → inventario → pausa) |

### NPCs

| NPC | Archivo | Estado |
|-----|---------|--------|
| Jeicok | npc/jeicok/jeicok.gd | ✅ COMPLETO — ~1400 líneas, todos los paths |
| Varek | npc/varek/varek.gd | ✅ COMPLETO — todos los paths A/B/C/D/E |
| Hollow Guard | enemy/hollow_guard.gd | ✅ Funcional |
| Player | player/player.gd | Básico — ~88 líneas, sin skills ni level-up UI |

### Quest "Las Cenizas que Quedan"

| Path | Descripción | Estado |
|------|-------------|--------|
| A | Leal — mata a Varek, vuelve con Jeicok | ✅ |
| B | Traición — acepta trato de Varek, mata a Jeicok | ✅ |
| C | Doble traición — acepta trato, luego mata a Varek | ✅ |
| D | Transparencia — acepta trato, le cuenta a Jeicok | ✅ |
| E | Caos — mata a los dos | ✅ |
| F1 | Sin quest, con armadura de Varek muerto | ✅ |
| F2 | Varek muerto sin armadura | ✅ |

### Flags de quest en DialogueManager

```gdscript
"jeicok_quest_state"              # 0=no started, 1=active, 2=complete, 3=path_e
"jeicok_quest_rejected"           # true si rechazó la quest
"varek_deal_taken"                # aceptó trato de Varek
"varek_dead"                      # Varek fue eliminado
"jeicok_dead"                     # Jeicok fue eliminado
"varek_alliance"                  # true en PATH E (mató a los dos)
"jeicok_told_offer"               # le contó a Jeicok sobre el trato
"jeicok_varek_discussion_done"    # conversación principal ya ocurrió
"varek_death_revealed_to_jeicok"  # Jeicok ya sabe que Varek murió
"jeicok_armor_recognized"         # Jeicok reconoció la armadura
"bring_quince_armor_to_jeicok"    # flag para traer armadura tarde
"quince_armor_unavailable"        # Jeicok no puede dar la armadura
"blessing_locked"                 # bendición bloqueada
"varek_status_uncertain"          # seguimiento de estado incierto
"armor_blessed"                   # armadura ya fue bendecida
```

### Items de quest

| Item ID | Descripción |
|---------|-------------|
| `quince_armor` | Armadura base (roja) — de Varek |
| `quince_armor_blessed` | Armadura bendecida (blanca) — reemplaza a la base |
| `quince_armor_tainted` | Armadura maldita — reward de PATH B |
| `insignia_xv` | Insignia de la Casa del Quince |

### Gaps conocidos

- **Combate básico y muerte destructiva (P1).** Sin flash de daño en player, knockback ni hitstop (`LOA-002`), y `_on_death()` todavía borra el save y vuelve al menú (`LOA-003`).
- **Valdrek sin ambientación instanciada (P2).** `valdrek_props.gd` y `valdrek_guard.gd` no están instanciados todavía (`LOA-004`). `varek_camp.tscn` usa fondo `ColorRect` sin paredes de mapa.
- **Audio:** ausente (B2).
- **Cierre de quest:** los 7 paths resuelven en diálogo pero no hay pantalla de final (B3).
- **UI persistente e i18n en vivo:** cambiar ES↔EN en Ajustes no actualiza `PauseMenu`, `InventoryUI`, `DialogueBox` ni `Settings` hasta reiniciar; `hud.gd` muestra la clase en vez del nombre.
- Player sin skills, sin equipamiento visual ni level-up UI (fuera de M1).
- Solo Valdrek + Varek Camp — 6 regiones sin implementar.

---

## 6. QA — PLAN DE PRUEBAS

**Directorio:** `legacy-of-ashes/qa/`
**Formato:** CSV separado por `;`, compatible con Excel/Sheets.
**Sync a Notion:** `scripts/tools/sync_qa_notion.py` — solo inserta casos nuevos, nunca sobreescribe.

| Archivo | Sección | Casos |
|---------|---------|-------|
| TC-01_dialogo.csv | DialogueManager, dialogue_box, choices | 14 |
| TC-02_inventario.csv | InventorySystem, items, bendición | 13 |
| TC-03_quest_cenizas.csv | Quest completa — todos los paths | 77 |
| TC-04_npcs.csv | Jeicok, Varek, Hollow Guards | 33 |
| TC-05_player.csv | Movimiento, combate, stats | 18 |
| TC-06_ui.csv | HUD, menús, pausa, char creation | 52 |
| TC-07_save_load.csv | SaveSystem — guardar/cargar | 19 |
| TC-08_i18n.csv | Cambio de idioma, tono narrativo | 13 |

**Total:** 239 casos. (168 sincronizados a Notion; los nuevos quedan pendientes de sync.)

**Convención de IDs:**
`TC-D` (Diálogo) | `TC-I` (Inventario) | `TC-Q` (Quest) | `TC-N` (NPCs) | `TC-P` (Player) | `TC-U` (UI) | `TC-S` (Save) | `TC-L` (i18n)

**Notion QA DB:** `https://notion.so/36bfe52d3d05819c8529ebc6aca40fe9`

---

## 7. PERFILES NARRATIVOS

### JEICOK

Anciano del Quince. Tono: cálido, sereno, firme. Nunca místico exagerado.
Frases cortas, lenguaje simple. Menciona la Casa del Quince sin forzarlo.

**Frases guía:**
- "La lealtad no se grita. Se nota cuando las cosas se ponen feas."
- "Hay casas que no están hechas de piedra, sino de gente que decide quedarse."

### VAREK MOURNE

Veterano exiliado. Tono: seco, peligroso, cansado. No es villano caricaturesco — es un hombre roto.
Directo. Resentimiento contenido. Ofrece dinero sin dramatizar.

**Frases guía:**
- "Jeicok habla de lealtad porque otros pagaron el precio."
- "Quinientas monedas. Sin canciones, sin juramentos."

### REGLA DE ORO DE LA QUEST

> La misión no debe decirle al jugador quién tiene razón.
> El jugador debe terminar preguntándose: *"¿Fui leal, fui usado, o simplemente elegí la mentira que podía soportar?"*

---

## 8. DECISIONES TÉCNICAS DEFINITIVAS

- **Motor:** Godot 4 / GDScript. No proponer Phaser 3 ni otros motores.
- **Plataforma:** Desktop PC. No web, no mobile.
- **Multiplayer:** Co-op online estilo Diablo (2-4p). Arquitecturar como "multiplayer-ready" desde el inicio.
- **Dungeons:** Generación procedural, loot system con rareza.
- **Facciones en inglés:** Ashen Order, Black Choir, Hollow Pact, Iron Wolves, Emberborn, Ashen Veil, Frostborn Clans — nunca traducir.
- **Números en lore:** Romanos — Casa del XV, Bastion XV, Mark of the XV.

---

## 9. VARIABLES DE ENTORNO

**Archivo:** `legacy-of-ashes/.env` (gitignored)

Variables requeridas para herramientas:
```
NOTION_TOKEN=...
NOTION_QA_PARENT_PAGE_ID=...
```

⚠️ NUNCA commitear `.env`. Está en `.gitignore`.

---

## 10. PROMPTS DE ROLES

Los prompts completos de cada rol se guardan en la sección correspondiente de Notion.
Al activar un rol, ese es el contexto de comportamiento que aplica.

| Rol | Prompt disponible |
|-----|------------------|
| 🎯 DIRECTOR | Sí |
| 🧱 DEV | Sí |
| 📋 PM | Sí |
| 📖 NARRATIVE | Sí |
| 🎨 ART | Sí |
| ⚙️ SYSTEMS | Sí |
| 🔍 QA | Sí |
| 🖥️ UX/UI | Sí |
| 🗺️ LEVEL/WORLD | Sí |
| 📣 MKT | Pendiente — activar en milestone 5+ |
