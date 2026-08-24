#!/usr/bin/env python3
"""
populate_notion.py — Crea y popula el Hub completo de Legacy of Ashes en Notion.

Estructura: 19 sub-páginas bajo NOTION_HUB_PAGE_ID
  00 Master Context  · 01 Roadmap         · 02 Game Design (GDD)
  03 Systems Design  · 04 Narrative & Lore · 05 Level & World
  06 UX/UI Design    · 07 Art Direction    · 08 Tech Stack
  09 Audio Design    · 10 Monetización     · 11 Multiplayer
  12 Equipo IA       · 13 QA Test Cases    · 14 Bug Tracker
  15 Marketing       · 16 Analytics & KPIs · 17 Decision Log
  18 Changelog

Comportamiento:
  - Primera vez: crea todas las páginas y las popula
  - Siguientes veces: skip páginas ya existentes (IDs en .notion_pages.json)
  - NUNCA sobreescribe contenido editado por el usuario

Uso:
  cd legacy-of-ashes
  python3 scripts/tools/populate_notion.py
"""

import json
import os
import sys
import time
import urllib.request
import urllib.error
from pathlib import Path

# ── Config ─────────────────────────────────────────────────────────────────────

def _load_env():
    env_path = Path(__file__).parent.parent.parent / ".env"
    if env_path.exists():
        for line in env_path.read_text().splitlines():
            line = line.strip()
            if line and not line.startswith("#") and "=" in line:
                k, v = line.split("=", 1)
                os.environ.setdefault(k.strip(), v.strip())

_load_env()

TOKEN  = os.environ.get("NOTION_TOKEN")
HUB_ID = os.environ.get("NOTION_HUB_PAGE_ID")

if not TOKEN:
    sys.exit("❌  NOTION_TOKEN no está seteado en .env")
if not HUB_ID:
    sys.exit("❌  NOTION_HUB_PAGE_ID no está seteado en .env")

PAGES_FILE = Path(__file__).parent.parent.parent / ".notion_pages.json"

HEADERS = {
    "Authorization": f"Bearer {TOKEN}",
    "Notion-Version": "2022-06-28",
    "Content-Type": "application/json",
}

# ── HTTP ───────────────────────────────────────────────────────────────────────

def req(method, path, body=None):
    url  = f"https://api.notion.com/v1{path}"
    data = json.dumps(body).encode() if body else None
    r    = urllib.request.Request(url, data=data, headers=HEADERS, method=method)
    try:
        with urllib.request.urlopen(r) as res:
            return json.loads(res.read())
    except urllib.error.HTTPError as e:
        print(f"    ⚠️  HTTP {e.code}: {e.read().decode()[:200]}")
        return None

def append_blocks(page_id, children):
    for i in range(0, len(children), 100):
        chunk = children[i:i+100]
        result = req("PATCH", f"/blocks/{page_id}/children", {"children": chunk})
        if result is None:
            print(f"    ⚠️  Falló chunk {i//100 + 1}")
        time.sleep(0.35)

# ── Block builders ─────────────────────────────────────────────────────────────

def h1(text):
    return {"object":"block","type":"heading_1","heading_1":{"rich_text":[{"type":"text","text":{"content":text}}]}}

def h2(text):
    return {"object":"block","type":"heading_2","heading_2":{"rich_text":[{"type":"text","text":{"content":text}}]}}

def h3(text):
    return {"object":"block","type":"heading_3","heading_3":{"rich_text":[{"type":"text","text":{"content":text}}]}}

def p(text):
    return {"object":"block","type":"paragraph","paragraph":{"rich_text":[{"type":"text","text":{"content":str(text)}}]}}

def p_empty():
    return {"object":"block","type":"paragraph","paragraph":{"rich_text":[]}}

def code_block(text, lang="plain text"):
    return {"object":"block","type":"code","code":{
        "rich_text":[{"type":"text","text":{"content":str(text)[:2000]}}],
        "language": lang
    }}

def bullet(text, bold=False):
    style = {"bold": True} if bold else {}
    return {"object":"block","type":"bulleted_list_item","bulleted_list_item":{
        "rich_text":[{"type":"text","text":{"content":str(text)},"annotations":style}]
    }}

def numbered(text):
    return {"object":"block","type":"numbered_list_item","numbered_list_item":{
        "rich_text":[{"type":"text","text":{"content":str(text)}}]
    }}

def todo(text, checked=False):
    return {"object":"block","type":"to_do","to_do":{
        "rich_text":[{"type":"text","text":{"content":str(text)}}], "checked": checked
    }}

def divider():
    return {"object":"block","type":"divider","divider":{}}

def callout(text, emoji="💡"):
    return {"object":"block","type":"callout","callout":{
        "rich_text":[{"type":"text","text":{"content":str(text)}}],
        "icon":{"type":"emoji","emoji":emoji}
    }}

def table(headers, rows):
    col_count    = len(headers)
    header_cells = [[{"type":"text","text":{"content":h},"annotations":{"bold":True}}] for h in headers]
    data_rows    = [[[{"type":"text","text":{"content":str(cell)}}] for cell in row] for row in rows]
    return {
        "object":"block","type":"table",
        "table":{
            "table_width": col_count,
            "has_column_header": True,
            "has_row_header":    False,
            "children":[
                {"object":"block","type":"table_row","table_row":{"cells":header_cells}},
                *[{"object":"block","type":"table_row","table_row":{"cells":r}} for r in data_rows],
            ]
        }
    }

# ── Page management ────────────────────────────────────────────────────────────

def load_pages():
    if PAGES_FILE.exists():
        return json.loads(PAGES_FILE.read_text())
    return {}

def save_pages(pages):
    PAGES_FILE.write_text(json.dumps(pages, indent=2))

def get_or_create(key, title, emoji, pages):
    if key in pages:
        print(f"  ⏭   {title}")
        return pages[key], False
    body = {
        "parent": {"type":"page_id","page_id": HUB_ID},
        "icon":   {"type":"emoji","emoji": emoji},
        "properties": {"title":{"title":[{"type":"text","text":{"content": title}}]}}
    }
    result = req("POST", "/pages", body)
    if not result:
        print(f"  ❌  {title} — falló la creación")
        return None, False
    pid = result["id"]
    pages[key] = pid
    save_pages(pages)
    print(f"  ✅  {title}")
    time.sleep(0.5)
    return pid, True

# ── Section 00: Master Context ─────────────────────────────────────────────────

def s00_master(pid):
    append_blocks(pid, [
        h1("00 — Master Context"),
        callout("Punto de entrada de cada sesión. Resume el estado actual, links clave y contexto para el equipo IA.", "🎯"),
        divider(),

        h2("📌 Proyecto"),
        table(["Campo","Valor"],[
            ["Nombre","Legacy of Ashes — Eryndor"],
            ["Motor","Godot 4 / GDScript"],
            ["Género","Dark Fantasy Action RPG — narrativo, co-op futuro"],
            ["Referencias","Sea of Stars (pixel art, colores) + Diablo 3 (iluminación dinámica, oscuridad)"],
            ["Plataforma","Desktop PC — Windows priority, Mac/Linux opcional"],
            ["Distribución","Steam o itch.io (a definir)"],
            ["Estado","Single-player en desarrollo activo"],
            ["Última actualización","2026-05-25"],
        ]),
        p_empty(), divider(),

        h2("👤 Director del Proyecto"),
        table(["Rol","Responsabilidad"],[
            ["Game Director","Visión creativa y narrativa"],
            ["CEO / Product Owner","Prioridades, roadmap, decisiones de negocio"],
            ["Narrative Owner","Canon del lore, aprobación de diálogos y quests"],
            ["QA Lead","Testeo manual, validación de features"],
        ]),
        p_empty(), divider(),

        h2("🗂️ Estado Actual de Sistemas"),
        table(["Sistema","Estado"],[
            ["DialogueManager (flags, show_sequence, i18n)","✅ Completo"],
            ["InventorySystem (bag, equipped, items, bonuses)","✅ Completo"],
            ["SaveSystem (posición, escena, stats, inventory, flags)","✅ Completo"],
            ["I18nManager (EN/ES)","✅ Completo"],
            ["Jeicok NPC — quest 'Las Cenizas que Quedan' (paths A/B/C/D/E/F1/F2)","✅ Completo"],
            ["Varek NPC — todos los paths","✅ Completo"],
            ["Player básico (movimiento + stats stub)","⚠️ Básico — sin skills ni level-up UI"],
            ["Hollow Guard enemy","✅ Básico funcional"],
            ["HUD","✅ Parcial"],
            ["Menú principal, Pausa, Character Creation, Settings","✅ Presentes"],
            ["Audio","❌ Ausente"],
            ["Dungeons procedurales","📋 Pendiente"],
            ["Co-op multiplayer","📋 Pendiente"],
        ]),
        p_empty(), divider(),

        h2("🔗 Links Clave"),
        bullet("Repo local: /Users/joaquinbecchio/legacy-of-ashes/"),
        bullet("QA Notion DB: https://notion.so/36bfe52d3d05819c8529ebc6aca40fe9"),
        bullet("CLAUDE.md: legacy-of-ashes/CLAUDE.md (auto-cargado por Claude Code)"),
        bullet("QA CSVs: legacy-of-ashes/qa/"),
        bullet("Sync QA: python3 scripts/tools/sync_qa_notion.py"),
        bullet("Populate Hub: python3 scripts/tools/populate_notion.py"),
        p_empty(), divider(),

        h2("📝 Notas de Sesión"),
        callout("Agregar una fila por sesión de trabajo.", "📝"),
        table(["Fecha","Qué se hizo","Decisiones"],[
            ["2026-05-25",
             "Quest 'Las Cenizas que Quedan' completa (paths A/B/C/D/E/F1/F2). QA 168 casos. Notion Hub.",
             "Protocolo AI team 9 roles. CLAUDE.md. Blocking rule 'Spec antes de código'."],
        ]),
    ])

# ── Section 01: Roadmap ────────────────────────────────────────────────────────

def s01_roadmap(pid):
    append_blocks(pid, [
        h1("01 — Roadmap & Sprints"),
        p("Estado del desarrollo por milestones. Actualizar al completar cada sistema."),
        divider(),

        h2("✅ Milestone 0 — Fundación"),
        todo("Migración de Phaser 3 a Godot 4", True),
        todo("Configuración del proyecto (renderer, input map, resolución)", True),
        todo("Autoloads: GameManager, StatsSystem, I18nManager, DialogueManager, InventorySystem, SaveSystem", True),
        p_empty(),

        h2("✅ Milestone 1 — Jugador, HUD & Diálogos"),
        todo("Player con movimiento WASD", True),
        todo("HUD con barras HP / MP / XP", True),
        todo("I18n EN/ES funcional", True),
        todo("DialogueManager — show_sequence, choices, gold widget, flags", True),
        todo("InventorySystem — bag, equipped, items, bonuses", True),
        todo("SaveSystem — guarda/carga posición, escena, stats, inventory, flags", True),
        p_empty(),

        h2("✅ Milestone 2 — Primera Quest Completa"),
        todo("Jeicok NPC — quest 'Las Cenizas que Quedan' (paths A/B/C/D/E/F1/F2)", True),
        todo("Varek NPC — state machine NPC/PASSIVE/COMBAT/DEAD", True),
        todo("Hollow Guard enemy básico", True),
        todo("Items de quest: quince_armor, quince_armor_blessed, quince_armor_tainted, insignia_xv", True),
        todo("QA plan completo — 168 casos en 8 secciones, sincronizado a Notion", True),
        p_empty(),

        h2("🔄 Milestone 3 — Combate & Enemigo Real"),
        todo("Player attack con hitbox y damage", False),
        todo("Enemy IA base: Idle → Patrol → Chase → Attack", False),
        todo("Daño bidireccional — player daña enemy, enemy daña player", False),
        todo("XP drop al matar enemy → level up", False),
        todo("HP bar visible en enemy + damage numbers flotantes", False),
        p_empty(),

        h2("📋 Milestone 4 — UI Completa"),
        todo("Pantalla de character creation terminada", False),
        todo("Pantalla de load save desde menú principal", False),
        todo("Death/game over screen", False),
        todo("Inventory UI completa (bag + equipped + stats)", False),
        todo("Settings: volumen, idioma, controles", False),
        p_empty(),

        h2("📋 Milestone 5 — Arte & Audio"),
        todo("Asset pack sprites para personaje/enemigos", False),
        todo("Tilesets: Valdrek (ciudad medieval oscura)", False),
        todo("Música ambiental por zona", False),
        todo("SFX: combate, pasos, UI", False),
        todo("Iluminación dinámica 2D (PointLight2D)", False),
        p_empty(),

        h2("📋 Milestone 6 — Dungeon Procedural"),
        todo("Generador de dungeons (BSP o Cellular Automata)", False),
        todo("Loot system con rareza (common/epic)", False),
        todo("Enemigos procedurales por nivel", False),
        p_empty(),

        h2("📋 Milestone 7 — Zone Pass System"),
        todo("Puertas de región físicas en el mapa", False),
        todo("Guard dialogue contextual (sin pass / con pass / con host)", False),
        todo("UI de expiración de pass + gifting", False),
        p_empty(),

        h2("📋 Milestone 8 — Multiplayer Co-op"),
        todo("Godot MultiplayerAPI + ENet transport", False),
        todo("Sincronización posición y stats", False),
        todo("Co-op Guest mode — entra, combate, no inicia quests", False),
        todo("Sistema de invitaciones", False),
        p_empty(),
    ])

# ── Section 02: GDD ────────────────────────────────────────────────────────────

def s02_gdd(pid):
    append_blocks(pid, [
        h1("02 — Game Design Document (GDD)"),
        p("Documento de diseño central. Visión, mundo y sistemas del juego."),
        divider(),

        h2("🎯 Visión"),
        table(["Campo","Descripción"],[
            ["Género","Dark Fantasy Action RPG — narrativo, co-op futuro"],
            ["Referencias","Sea of Stars + Diablo 3"],
            ["Core loop","Explorar → Combatir → Dialogar → Decidir → Progresar"],
            ["Tono","Post-apocalíptico oscuro. Esperanza en ruinas. Redención posible."],
            ["Modelo de negocio","F2P + $5 base game + Zone Passes por región"],
        ]),
        p_empty(), divider(),

        h2("🌍 Eryndor"),
        p("Antes del Ashfall, Eryndor era un continente unificado bajo el Imperio Argente. The Ashfall — una lluvia de cenizas mágicas — lo fracturó en 7 regiones aisladas. Cada región desarrolló su propia facción dominante."),
        p_empty(),

        h2("🗺️ Regiones & Facciones"),
        table(["Región","Facción","Clases home","Tono"],[
            ["Valdrek","Ashen Order","Warrior, Paladin, Ranger","Fortaleza militar. Orden y disciplina."],
            ["Tharos","Black Choir","Inquisitor, Paladin","Teocracia oscura. Fe como arma."],
            ["Velthorne","Hollow Pact","Necromancer, Warlock","Magia prohibida. Pactos con lo muerto."],
            ["Drak'Mor","Iron Wolves","Berserker, Warrior, Assassin","Tribu guerrera. Fuerza sobre todo."],
            ["Ashkhar","Emberborn","Pyromancer, Berserker, Ranger","Supervivientes del fuego."],
            ["Elmyr","Ashen Veil","Warlock, Assassin, Ranger","Espías y sombras. Información es poder."],
            ["Nyrvald","Frostborn Clans","Berserker, Warrior, Ranger","Clanes del frío. Honor en combate."],
        ]),
        callout("Nombres de facciones son identidad propia — NUNCA se traducen al español.", "⚠️"),
        p_empty(), divider(),

        h2("⚔️ Sistema de Personajes"),
        h3("Razas (6)"),
        table(["Raza","HP base","MP base","Fortaleza"],[
            ["Human","800","300","Balanceado"],
            ["Elf","600","500","Magia / Destreza"],
            ["Dwarf","1000","200","VIT / ATK"],
            ["Orc","1100","150","ATK bruto"],
            ["Draconic","850","400","Balanceado+"],
            ["Gnome","550","600","Magia pura"],
        ]),
        p_empty(),
        h3("Clases (9 iniciales — 17 total planificadas)"),
        table(["Clase","Tipo","Rol"],[
            ["Warrior","Melee","Tank DPS"],
            ["Paladin","Melee","Tank/Support sagrado"],
            ["Berserker","Melee","DPS puro, alto riesgo"],
            ["Ranger","Ranged","DPS a distancia"],
            ["Assassin","Melee","Burst DPS, sigilo"],
            ["Pyromancer","Magic","DPS AoE fuego"],
            ["Necromancer","Magic","Invocador, control"],
            ["Inquisitor","Melee","Hybrid melee/sagrado"],
            ["Warlock","Magic","DPS oscuro, pactos"],
        ]),
        p_empty(), divider(),

        h2("📖 Quests Activas"),
        table(["Quest","Zona","NPCs","Estado"],[
            ["Las Cenizas que Quedan","Valdrek / Norte","Jeicok, Varek","✅ Completa — 7 paths"],
        ]),
    ])

# ── Section 03: Systems Design ─────────────────────────────────────────────────

def s03_systems(pid):
    append_blocks(pid, [
        h1("03 — Systems Design"),
        p("Especificaciones de mecánicas y sistemas de juego."),
        divider(),

        h2("⚔️ Combate"),
        table(["Parámetro","Valor"],[
            ["Ataque básico","Tecla Espacio — genera hitbox temporal"],
            ["Daño","ATK del atacante vs ARMOR del defensor"],
            ["Crítico","DEX determina probabilidad"],
            ["XP por kill","Definido en stats de cada enemy"],
            ["Level up","XP acumulada supera threshold por nivel"],
        ]),
        p_empty(),

        h2("📦 Inventario"),
        bullet("bag: lista de item IDs en bolsa (máx 12)"),
        bullet("equipped: dict slot → item ID  (weapon / chest / accessory)"),
        bullet("add_item(id): agrega al bag"),
        bullet("equip(bag_idx): mueve a equipped, aplica bonuses a stats del player"),
        bullet("unequip(slot): remueve de equipped, revierte bonuses"),
        p_empty(),

        h2("💾 Save System"),
        bullet("Archivo: savegame.json"),
        bullet("Guarda: posición del jugador, escena actual, stats, inventory, DialogueManager flags"),
        bullet("has_save() → bool  |  load_data() → {} si no hay  |  delete_save() elimina el archivo"),
        p_empty(),

        h2("💬 Dialogue System"),
        bullet("Secuencia: Array de dicts  {speaker, text_es, text_en, gold?, choices?}"),
        bullet("show_sequence(seq, callback?) — muestra la secuencia y llama callback al terminar"),
        bullet("set_flag(key, value) / get_flag(key) / increment_flag(key)"),
        bullet("Flags persistidos en savegame.json"),
        bullet("Gold widget: aparece si el dict tiene campo 'gold'"),
        bullet("Choices: lista de dicts  {label, on_select: Callable}"),
        p_empty(),

        h2("🎯 Quest Flags — 'Las Cenizas que Quedan'"),
        code_block(
            "jeicok_quest_state              # 0=no started / 1=active / 2=complete / 3=path_e\n"
            "jeicok_quest_rejected           # true si rechazó la quest\n"
            "varek_deal_taken                # aceptó trato de Varek\n"
            "varek_dead                      # Varek fue eliminado\n"
            "jeicok_dead                     # Jeicok fue eliminado\n"
            "varek_alliance                  # true en PATH E (mató a los dos)\n"
            "jeicok_told_offer               # le contó a Jeicok sobre el trato\n"
            "jeicok_varek_discussion_done    # conversación principal ya ocurrió\n"
            "varek_death_revealed_to_jeicok  # Jeicok ya sabe que Varek murió\n"
            "jeicok_armor_recognized         # Jeicok reconoció la armadura\n"
            "bring_quince_armor_to_jeicok    # flag para traer armadura tarde\n"
            "quince_armor_unavailable        # Jeicok no puede dar la armadura\n"
            "blessing_locked                 # bendición bloqueada\n"
            "varek_status_uncertain          # seguimiento de estado incierto\n"
            "armor_blessed                   # armadura ya fue bendecida",
            "javascript"
        ),
        p_empty(),

        h2("🛡️ Items de Quest"),
        table(["Item ID","Descripción","Bonus"],[
            ["quince_armor","Armadura base (roja) — de Varek","armor+8, vit+3, atk+2"],
            ["quince_armor_blessed","Armadura bendecida (blanca) — Jeicok la consagra","armor+12, vit+5, atk+3"],
            ["quince_armor_tainted","Armadura maldita — reward PATH B","armor+5, vit+1, atk+10"],
            ["insignia_xv","Insignia de la Casa del XV","vit+2, armor+2"],
        ]),
    ])

# ── Section 04: Narrative & Lore ───────────────────────────────────────────────

def s04_narrative(pid):
    append_blocks(pid, [
        h1("04 — Narrative & Lore"),
        p("Canon de Eryndor, perfiles de personajes y estructura de quests."),
        divider(),

        h2("🌍 The Ashfall"),
        p("Evento central del lore. Una lluvia de cenizas mágicas que devastó Eryndor hace décadas. Corrompió la tierra, destruyó el Imperio Argente y fracturó el continente en 7 regiones aisladas. Nadie sabe su origen con certeza — cada facción tiene su versión."),
        p_empty(),

        h2("🏛️ Valdrek & Casa del Quince"),
        p("Ciudad-estado hub. La más estable de las 7 regiones. La Casa del XV (C.A.U.) es una casa de acogida para veteranos fundada en la quincena del mes en que murió su fundador. Jeicok es su referente actual."),
        callout("Lore: 'Casa del XV', 'Bastion XV', 'Mark of the XV'. Siempre números romanos.", "⚠️"),
        p_empty(), divider(),

        h2("👤 JEICOK"),
        table(["Campo","Valor"],[
            ["Rol","Anciano del Quince. Figura moral de Valdrek."],
            ["Tono","Cálido, sereno, humano, firme cuando hace falta."],
            ["Nunca","Místico exagerado. Sabio gaga. Acertijos baratos."],
            ["Habla","Frases cortas. Lenguaje simple. Tono reflexivo."],
        ]),
        h3("Frases signature:"),
        bullet("'La lealtad no se grita. Se nota cuando las cosas se ponen feas.'"),
        bullet("'Hay casas que no están hechas de piedra, sino de gente que decide quedarse.'"),
        bullet("PATH A blessing: 'Las casas no sobreviven por sus muros. Sobreviven por la gente que decide cargar con ellas.'"),
        bullet("PATH C blessing: 'La mayoría cree que la lealtad nace limpia. Pero casi siempre nace después de una duda.'"),
        bullet("PATH D blessing: 'La lealtad no significa no dudar. Significa decidir quién querés ser… después de hacerlo.'"),
        bullet("PATH F1 blessing: 'Quizá llegaste tarde a nuestra historia. O quizá llegaste justo cuando hacía falta.'"),
        p_empty(),

        h2("👤 VAREK MOURNE"),
        table(["Campo","Valor"],[
            ["Rol","Veterano exiliado. Enemigo posible, aliado posible, hombre roto."],
            ["Tono","Seco, peligroso, cansado, resentido — no caricaturesco."],
            ["Nunca","Villano de bigote. Asesino random. Malo porque sí."],
            ["Habla","Directo. Resentimiento contenido. Ofrece dinero sin dramatizar."],
        ]),
        h3("Frases signature:"),
        bullet("'Jeicok habla de lealtad porque otros pagaron el precio.'"),
        bullet("'Quinientas monedas. Sin canciones, sin juramentos.'"),
        bullet("PATH B reward: 'Porque algunas victorias llegan demasiado tarde.'"),
        bullet("PATH E death: 'Al final… El Quince tenía razón sobre algo.'"),
        p_empty(), divider(),

        h2("📖 Quest — Las Cenizas que Quedan"),
        callout("REGLA DE ORO: La misión no debe decirle al jugador quién tiene razón. El jugador debe terminar preguntándose: '¿Fui leal, fui usado, o simplemente elegí la mentira que podía soportar?'", "⚖️"),
        p_empty(),
        table(["Path","Descripción","Resultado","Blessing"],[
            ["A","Leal — mata a Varek, vuelve con Jeicok","Varek dead. Jeicok vivo.","quince_armor_blessed + insignia_xv"],
            ["B","Traición — acepta trato, mata a Jeicok","Jeicok dead. Varek reward.","quince_armor_tainted"],
            ["C","Doble traición — acepta trato, mata a Varek","Ambos muertos. Jeicok agradece.","quince_armor_blessed + insignia_xv"],
            ["D","Transparencia — acepta + le cuenta a Jeicok","Ambos involucrados.","quince_armor_blessed + insignia_xv"],
            ["E","Caos — mata a los dos","Sin aliados.","Sin blessing / sin armor"],
            ["F1","Ve armadura sin quest previa","Jeicok la reconoce.","quince_armor_blessed + insignia_xv"],
            ["F2","Varek muerto sin armadura visible","Jeicok pregunta.","Traer armadura tarde"],
        ]),
        p_empty(), divider(),

        h2("📝 Idioma & Tono"),
        callout("Español neutro oscuro/fantasy. SIN voseo rioplatense (no 'tenés', 'viniste'). SIN regionalismos. SIN 'vosotros'. Frases cortas y de peso.", "🌍"),
        table(["Tono jugador","Ejemplos"],[
            ["Noble","'No mataré a un anciano por monedas.'"],
            ["Pragmático","'Quiero saber qué gano.'"],
            ["Frío/cruel","'Quinientas monedas suenan bien.'"],
            ["Silencioso","'...'"],
            ["Desconfiado","'Todos tienen una versión conveniente.'"],
        ]),
    ])

# ── Section 05: Level & World ──────────────────────────────────────────────────

def s05_level(pid):
    append_blocks(pid, [
        h1("05 — Level & World Design"),
        p("Diseño de zonas, distribución del mundo y puntos de interés."),
        divider(),

        h2("🗺️ Estado Actual del Mapa"),
        table(["Zona","Archivo","Estado"],[
            ["Valdrek (ciudad)","scenes/world/valdrek/","🔄 En desarrollo"],
            ["Norte de Valdrek — Campamento Varek","scenes/world/varek_camp/","✅ Básico"],
            ["Puerta norte","scenes/world/valdrek/north_gate.gd","✅ Transición funcional"],
        ]),
        p_empty(),

        h2("🌍 Las 7 Regiones"),
        table(["Región","Facción","Bioma","Estado"],[
            ["Valdrek","Ashen Order","Ciudad medieval oscura","🔄 En desarrollo"],
            ["Tharos","Black Choir","Catedral y catacombs","📋 Pendiente"],
            ["Velthorne","Hollow Pact","Pantanos y ruinas mágicas","📋 Pendiente"],
            ["Drak'Mor","Iron Wolves","Montañas y fortalezas tribales","📋 Pendiente"],
            ["Ashkhar","Emberborn","Desierto de ceniza y volcanes","📋 Pendiente"],
            ["Elmyr","Ashen Veil","Ciudad subterránea, sombras","📋 Pendiente"],
            ["Nyrvald","Frostborn Clans","Tundra y fiordos helados","📋 Pendiente"],
        ]),
        p_empty(),

        h2("🚪 Puertas de Región"),
        p("Cada región tiene una entrada monumental física con guardias. Comportamiento según Zone Pass:"),
        table(["Condición","Comportamiento"],[
            ["Tiene Zone Pass","La puerta se abre directamente."],
            ["Viene con host que tiene pass","'¿Viene contigo?' → [Sí] / [No]"],
            ["Sin pass ni host","Guardia explica costo y opciones de compra."],
        ]),
        p_empty(),

        h2("📐 Principios de Diseño de Zonas"),
        bullet("Cada zona tiene al menos un NPC memorable con quest propia"),
        bullet("Cada zona tiene al menos un dungeon procedural opcional"),
        bullet("Cámara: top-down estilo Diablo — sigue al jugador, sin rotación"),
        bullet("Iluminación dinámica: oscuridad real, puntos de luz (antorchas, magia, PointLight2D)"),
        bullet("Ceniza omnipresente — partículas GPUParticles2D en todas las zonas outdoor"),
    ])

# ── Section 06: UX/UI ──────────────────────────────────────────────────────────

def s06_ux(pid):
    append_blocks(pid, [
        h1("06 — UX/UI Design"),
        p("Flujos de usuario, pantallas y diseño de interfaces."),
        divider(),

        h2("📱 Pantallas del Juego"),
        table(["Pantalla","Archivo","Estado"],[
            ["Main Menu","scenes/ui/main_menu/","✅ Presente"],
            ["Character Creation","scenes/ui/character_creation/","✅ Presente"],
            ["Intro / Cutscene","scenes/ui/intro/","✅ Presente"],
            ["HUD","scenes/ui/hud/hud.gd","✅ Parcial"],
            ["Dialogue Box","scenes/ui/dialogue/dialogue_box.gd","✅ Completo"],
            ["Inventory UI","scenes/ui/inventory/","✅ Parcial"],
            ["Pause Menu","scenes/ui/pause/","✅ Presente"],
            ["Settings","scenes/ui/settings/","✅ Presente"],
            ["Death / Game Over","—","📋 Pendiente"],
            ["Load Game","—","📋 Pendiente"],
        ]),
        p_empty(),

        h2("🎮 HUD"),
        bullet("HP bar roja — arriba izquierda"),
        bullet("MP bar azul — debajo de HP"),
        bullet("XP bar dorada — debajo de MP"),
        bullet("HP se actualiza via señal player_stats_changed"),
        bullet("HUD se oculta durante diálogos activos"),
        bullet("ESC → Pause Menu — bloqueado durante diálogo"),
        p_empty(),

        h2("💬 Dialogue Box"),
        bullet("Speaker name en el header"),
        bullet("Texto principal en el centro"),
        bullet("Gold widget: moneda animada + cantidad si el dict tiene campo 'gold'"),
        bullet("Choices: lista de botones con callback on_select"),
        bullet("Soporta i18n: muestra text_es o text_en según idioma activo"),
        p_empty(),

        h2("📋 Flujo Principal"),
        numbered("Menú principal → Nueva partida"),
        numbered("Character creation → elegir raza, clase, facción"),
        numbered("Intro / cutscene (opcional)"),
        numbered("Spawn en zona home de la facción elegida"),
        numbered("Gameplay: explorar, combatir, dialogar"),
        numbered("ESC → Pausa → Reanudar / Inventario / Settings / Salir"),
    ])

# ── Section 07: Art Direction ──────────────────────────────────────────────────

def s07_art(pid):
    append_blocks(pid, [
        h1("07 — Art Direction"),
        p("Dirección visual — estética, referencias, paletas y assets."),
        divider(),

        callout("REFERENCIAS: Sea of Stars (pixel art limpio, colores vibrantes, parallax) + Diablo 3 (iluminación dinámica oscura, partículas, grit). El punto medio es lo que buscamos.", "🎨"),
        p_empty(),

        h2("🎨 Principios Visuales"),
        bullet("Pixel art — resolución base 1280x720, assets en múltiplos de 16px"),
        bullet("Oscuridad real — PointLight2D con sombras largas, no iluminación plana"),
        bullet("Paleta contenida: grises fríos base + accent naranja/dorado para magia y fuego"),
        bullet("Ceniza omnipresente — partículas en zonas outdoor"),
        bullet("Contrastes marcados — NPCs importantes tienen silueta reconocible"),
        p_empty(),

        h2("🗂️ Assets Pendientes"),
        table(["Tipo","Estado","Prioridad"],[
            ["Sprites jugador","📋 Pendiente","Alta — M5"],
            ["Sprites enemigos","📋 Pendiente","Alta — M5"],
            ["Tilesets Valdrek (medieval dark)","📋 Pendiente","Alta — M5"],
            ["UI sprites / iconos","📋 Pendiente","Media"],
            ["Partículas de ceniza (GPUParticles2D)","📋 Pendiente","Media — M5"],
            ["Efectos de combate","📋 Pendiente","Media"],
        ]),
        p_empty(),

        h2("📐 Especificaciones Técnicas"),
        table(["Campo","Valor"],[
            ["Resolución base","1280x720"],
            ["Tile size","16x16 o 32x32 (a confirmar con el tileset elegido)"],
            ["Renderer","Forward+ (Vulkan) — necesario para PointLight2D"],
            ["FPS target","60 fps"],
        ]),
        p_empty(),

        callout("Para cámara top-down estilo Diablo: buscar tilesets con perspectiva top-down o isométrica ligera. Isométrico da más profundidad visual pero requiere más trabajo.", "📐"),
    ])

# ── Section 08: Tech Stack ─────────────────────────────────────────────────────

def s08_tech(pid):
    append_blocks(pid, [
        h1("08 — Tech Stack & Architecture"),
        p("Documento técnico completo. Actualizar al completar cada milestone."),
        divider(),

        h2("🖥️ Engine & Plataforma"),
        table(["Campo","Valor"],[
            ["Engine","Godot 4 / GDScript"],
            ["Plataforma","Desktop PC — Windows / Mac / Linux"],
            ["Distribución","Steam o itch.io (a definir)"],
            ["Multiplayer futuro","Godot MultiplayerAPI + ENet transport"],
            ["Resolución","1280x720 (canvas_items stretch)"],
        ]),
        p_empty(), divider(),

        h2("📁 Estructura de Carpetas"),
        code_block(
            "legacy-of-ashes/\n"
            "├── project.godot\n"
            "├── .env                         ← secrets (gitignored)\n"
            "├── .gitignore\n"
            "├── CLAUDE.md                    ← auto-cargado por Claude Code\n"
            "├── qa/                          ← Plan QA (CSVs + .notion_db_id)\n"
            "├── scripts/\n"
            "│   ├── autoloads/               ← Singletons globales\n"
            "│   │   ├── dialogue_manager.gd\n"
            "│   │   ├── inventory_system.gd\n"
            "│   │   ├── save_system.gd\n"
            "│   │   ├── i18n_manager.gd\n"
            "│   │   ├── stats_system.gd\n"
            "│   │   ├── game_manager.gd\n"
            "│   │   ├── pause_system.gd\n"
            "│   │   └── transition.gd\n"
            "│   └── tools/\n"
            "│       ├── populate_notion.py   ← este script\n"
            "│       └── sync_qa_notion.py    ← sync QA a Notion\n"
            "├── scenes/\n"
            "│   ├── entities/\n"
            "│   │   ├── player/\n"
            "│   │   ├── npc/ (jeicok/, varek/)\n"
            "│   │   └── enemy/ (hollow_guard/)\n"
            "│   ├── ui/ (dialogue/, hud/, inventory/, ...)\n"
            "│   └── world/ (valdrek/, varek_camp/)\n"
            "└── assets/ (data/i18n/, sprites/, audio/, fonts/)",
            "shell"
        ),
        p_empty(), divider(),

        h2("⚙️ Autoloads"),
        table(["Singleton","Responsabilidad"],[
            ["DialogueManager","Flags de quest, show_sequence, i18n de diálogos"],
            ["InventorySystem","Bag, equipped, add_item, equip, unequip, bonuses"],
            ["SaveSystem","Guardar/cargar savegame.json"],
            ["I18nManager","EN/ES — método t(key)"],
            ["StatsSystem","Razas, clases, facciones, daño, XP, level up"],
            ["GameManager","Estado global MENU/PLAYING/PAUSED/CUTSCENE"],
            ["PauseSystem","Manejo de pausa"],
            ["Transition","Fade in/out entre escenas"],
        ]),
        p_empty(), divider(),

        h2("⚠️ Convenciones Críticas"),
        bullet("stat key: atk (no 'str' — reservada en GDScript)"),
        bullet("stat key: mag (no 'int' — reservada en GDScript)"),
        bullet("parámetro clase: char_class (no 'class_name' — reservada en GDScript)"),
        bullet("i18n: usar t() (no tr() — built-in de Object en Godot)"),
        bullet("Renderer Forward+ requerido para PointLight2D"),
        bullet("Multiplayer-ready: no hardcodear 'el jugador' como singleton global"),
    ])

# ── Section 09: Audio ──────────────────────────────────────────────────────────

def s09_audio(pid):
    append_blocks(pid, [
        h1("09 — Audio Design"),
        p("Dirección de audio — música ambiental, SFX e implementación."),
        divider(),

        callout("Estado actual: Audio ausente. Planificado para Milestone 5.", "⚠️"),
        p_empty(),

        h2("🎵 Dirección Musical"),
        bullet("Tono: oscuro, épico, melancólico. Nada genérico de fantasy medieval."),
        bullet("Referencia: Hollow Knight (introspectivo, minimalista) + Diablo 2 (riffs pesados, peligro inminente)"),
        bullet("Sin melodías 'alegres' en zonas de combate"),
        bullet("Transición gradual de música al cambiar de zona"),
        p_empty(),

        h2("🎧 Música por Zona"),
        table(["Zona","Tipo","Notas"],[
            ["Valdrek — Ciudad","Ambiental oscuro","Viento, pasos, murmullos lejanos. Poca música activa."],
            ["Valdrek — Combate","Activo tenso","Percusión pesada, guitarra distorsionada."],
            ["Zona Norte / Varek","Tenso, peligroso","Drones, cuerdas tensas, silencio estratégico."],
            ["Casa del Quince","Cálido pero oscuro","Piano suave, presencia sin alegría forzada."],
            ["Dungeon","Intenso, claustrofóbico","Oscuro, sin melodía clara, pulso constante."],
        ]),
        p_empty(),

        h2("🔊 SFX Lista Pendiente"),
        bullet("Combate: impacto espada, crítico, miss, muerte enemy, muerte jugador"),
        bullet("Movimiento: pasos en piedra, tierra, madera"),
        bullet("Diálogo: click avance texto, apertura dialogue box"),
        bullet("UI: hover, click, error, confirmación"),
        bullet("Ambiente: viento, fuego, crujidos"),
        bullet("Magia: lanzamiento, impacto"),
        p_empty(),

        h2("🛠️ Implementación Godot 4"),
        bullet("AudioStreamPlayer2D → SFX posicional en el mundo"),
        bullet("AudioStreamPlayer → Música (no posicional)"),
        bullet("AudioBus: Master → Music (volumen separado) + SFX (volumen separado)"),
        bullet("Settings: sliders Music Volume y SFX Volume independientes"),
    ])

# ── Section 10: Monetización ───────────────────────────────────────────────────

def s10_monetization(pid):
    append_blocks(pid, [
        h1("10 — Monetización & Economía"),
        p("Sistema de Zone Passes, dual currency y modelo de negocio."),
        divider(),

        h2("💰 Modelo Base"),
        table(["Componente","Descripción"],[
            ["Juego base","$5 USD — región home + Valdrek (tutorial hub)"],
            ["Zone Pass","Acceso temporal a regiones no-home — por personaje, no por cuenta"],
            ["Moneda real","Premium — para passes y cosméticos"],
            ["Oro","In-game farmeable — para items, servicios, crafting"],
            ["Gifting","Regalar Zone Pass a un amigo para co-op"],
        ]),
        p_empty(), divider(),

        h2("🚪 Zone Pass — Sistema"),
        bullet("Un pass por región, por personaje (no global a la cuenta)"),
        bullet("Fecha de expiración visible en HUD top-right"),
        bullet("Al expirar: el jugador puede seguir en zona activa hasta que salga"),
        bullet("Al intentar entrar sin pass: guardia lo detiene"),
        bullet("Renovar: desde la puerta, desde el menú, o desde tienda en Valdrek"),
        p_empty(),

        h2("👫 Co-op Guest Mode"),
        table(["Estado del guest","Qué puede hacer"],[
            ["Tiene su propio pass","Todo — igual que el host"],
            ["Invitado por el host","Entrar, moverse, combatir, hablar con NPCs"],
            ["Invitado por el host","NO puede iniciar quests propias en esa región"],
            ["Invitado por el host","NO puede acceder a tiendas regionales exclusivas"],
        ]),
        p_empty(),

        h2("🎁 Gifting Viral"),
        p("Podés enviarle un Zone Pass temporal a un amigo. El amigo puede entrar y hacer co-op durante la duración del gift."),
        bullet("Límite X gifts gratuitos por mes"),
        bullet("Gift adicional: se compra con moneda premium"),
        bullet("Objetivo viral: el amigo que recibe el gift ve el juego y compra su propio pass"),
        p_empty(),

        h2("📊 UX de Expiración"),
        bullet("Pass activo: icono en HUD top-right con tiempo restante"),
        bullet("72h antes de expirar: alerta amarilla"),
        bullet("24h antes: alerta naranja + notificación"),
        bullet("Expirado: icono rojo tachado hasta que salga de la región"),
    ])

# ── Section 11: Multiplayer ────────────────────────────────────────────────────

def s11_multiplayer(pid):
    append_blocks(pid, [
        h1("11 — Multiplayer Design"),
        p("Diseño del modo co-op online. Planificado para Milestone 8."),
        divider(),

        callout("REGLA: No hardcodear 'el jugador' como singleton. Siempre diseñar sistemas para N jugadores.", "⚠️"),
        p_empty(),

        h2("🎮 Modo Co-op"),
        table(["Parámetro","Valor"],[
            ["Jugadores","2-4 por sesión"],
            ["Estilo","Co-op online estilo Diablo 3"],
            ["Transport","Godot MultiplayerAPI + ENet"],
            ["Autoridad","Host = server. Otros = peers."],
        ]),
        p_empty(),

        h2("🔗 Sincronización"),
        bullet("Posición: MultiplayerSynchronizer en cada jugador"),
        bullet("Stats: authority del servidor — ningún cliente puede manipular HP/daño"),
        bullet("Flags de quest: solo el dueño del personaje controla sus flags"),
        bullet("Inventario: server-authoritative"),
        p_empty(),

        h2("👤 Guest Mode"),
        bullet("Guest puede: moverse, combatir, hablar con NPCs"),
        bullet("Guest NO puede: iniciar quests propias, acceder a tiendas de región"),
        bullet("Si host sale de la zona: guest es teletransportado al hub"),
        p_empty(),

        h2("🏗️ Arquitectura Multiplayer-Ready"),
        bullet("PlayerController separado de PlayerData — fácil de replicar"),
        bullet("Daño calculado en servidor — nunca en el cliente"),
        bullet("InputEvents locales → RPC → servidor → confirmación → actualización"),
        bullet("Entity IDs únicos para todos los objetos del mundo"),
    ])

# ── Section 12: Equipo IA ──────────────────────────────────────────────────────

def s12_ai_team(pid):
    append_blocks(pid, [
        h1("12 — Equipo IA — Roles & Protocolos"),
        p("Protocolo del equipo de agentes IA. Cada rol tiene responsabilidades claras."),
        divider(),

        h2("🤖 Roles Disponibles"),
        table(["Símbolo","Rol","Activa cuando..."],[
            ["🎯","DIRECTOR","Coordinación global, decisiones trans-rol, roadmap"],
            ["🧱","DEV","Código, arquitectura GDScript, debugging, implementación"],
            ["📋","PM","Roadmap, scope, prioridades, sprint planning"],
            ["📖","NARRATIVE","Diálogos, lore, personajes, worldbuilding, tono"],
            ["🎨","ART","Dirección visual, art bible, assets, paletas"],
            ["⚙️","SYSTEMS","Mecánicas, balance, sistemas de reglas, economía"],
            ["🔍","QA","Casos de prueba, bug triage, regresiones, calidad"],
            ["🖥️","UX/UI","Interfaces, flujos, menús, feedback visual"],
            ["🗺️","LEVEL","Mapas, zonas, distribución del mundo"],
            ["📣","MKT","Marketing, comunidad — BACKLOG (activar en M5+)"],
        ]),
        p_empty(), divider(),

        h2("⚡ Activación de Roles"),
        bullet("Auto-detección: Claude identifica el rol según el contenido y lo anuncia al inicio"),
        bullet("Explícita: escribir [ROLE] para forzar un rol. Ej: [NARRATIVE] escribí el diálogo de apertura"),
        bullet("Multi-rol: [SYSTEMS → DEV] cuando diseño + implementación van juntos"),
        code_block("🧱 DEV\n────────────────────\n[contenido de la respuesta]"),
        p_empty(), divider(),

        h2("🚫 Regla de Bloqueo — Spec Antes de Código"),
        table(["Feature","Requiere spec de"],[
            ["Nueva mecánica de combate","⚙️ SYSTEMS"],
            ["Nueva quest o personaje","📖 NARRATIVE"],
            ["Nueva zona o mapa","🗺️ LEVEL"],
            ["Nueva pantalla o flujo UI","🖥️ UX/UI"],
            ["Cambio de balance/economía","⚙️ SYSTEMS"],
            ["Nuevo sistema de progresión","⚙️ SYSTEMS + 📋 PM"],
        ]),
        p_empty(), divider(),

        h2("📋 Prompts por Rol"),
        callout("Pegar aquí los prompts completos de cada rol para referencia del equipo.", "📝"),

        h3("🎯 DIRECTOR"),
        p("[Pegar prompt de DIRECTOR aquí]"),
        p_empty(),
        h3("🧱 DEV"),
        p("[Pegar prompt de DEV aquí]"),
        p_empty(),
        h3("📋 PM"),
        p("[Pegar prompt de PM aquí]"),
        p_empty(),
        h3("📖 NARRATIVE"),
        p("[Pegar prompt de NARRATIVE aquí]"),
        p_empty(),
        h3("🎨 ART"),
        p("[Pegar prompt de ART aquí]"),
        p_empty(),
        h3("⚙️ SYSTEMS"),
        p("[Pegar prompt de SYSTEMS aquí]"),
        p_empty(),
        h3("🔍 QA"),
        p("[Pegar prompt de QA aquí]"),
        p_empty(),
        h3("🖥️ UX/UI"),
        p("[Pegar prompt de UX/UI aquí]"),
        p_empty(),
        h3("🗺️ LEVEL/WORLD"),
        p("[Pegar prompt de LEVEL/WORLD aquí]"),
    ])

# ── Section 13: QA ─────────────────────────────────────────────────────────────

def s13_qa(pid):
    append_blocks(pid, [
        h1("13 — QA Test Cases"),
        p("Plan de pruebas. Los casos viven en CSVs en el repo y se sincronizan a Notion."),
        divider(),

        callout("Base de datos QA: https://notion.so/36bfe52d3d05819c8529ebc6aca40fe9", "🔗"),
        p_empty(),

        h2("📊 Estado Actual"),
        table(["Sección","Archivo","Casos"],[
            ["Diálogo (TC-D)","qa/TC-01_dialogo.csv","14"],
            ["Inventario (TC-I)","qa/TC-02_inventario.csv","13"],
            ["Quest Cenizas (TC-Q)","qa/TC-03_quest_cenizas.csv","61"],
            ["NPCs (TC-N)","qa/TC-04_npcs.csv","22"],
            ["Player (TC-P)","qa/TC-05_player.csv","15"],
            ["UI (TC-U)","qa/TC-06_ui.csv","16"],
            ["Save/Load (TC-S)","qa/TC-07_save_load.csv","14"],
            ["i18n (TC-L)","qa/TC-08_i18n.csv","13"],
            ["TOTAL","—","168"],
        ]),
        p_empty(),

        h2("🔄 Proceso QA"),
        numbered("Al implementar feature nueva → agregar casos al CSV correspondiente"),
        numbered("Correr sync: python3 scripts/tools/sync_qa_notion.py"),
        numbered("Script detecta IDs nuevos y solo inserta casos que no existen en Notion"),
        numbered("QA Tester completa Resultado Actual, Estado y Fecha en Notion"),
        numbered("Script NUNCA sobreescribe columnas del QA Tester"),
        p_empty(),

        h2("📋 Columnas del CSV"),
        table(["Columna","Quién la llena"],[
            ["ID, Módulo, Nombre del Caso, Precondiciones, Pasos, Resultado Esperado","Script / Dev"],
            ["Resultado Actual, Estado, Build, Fecha, Notas","QA Tester"],
            ["Severidad (Crítico/Alto/Medio/Bajo), Prioridad (P1/P2/P3)","Script / Dev"],
        ]),
        p_empty(),

        h2("⚠️ Convención"),
        bullet("TC-D → Diálogo | TC-I → Inventario | TC-Q → Quest"),
        bullet("TC-N → NPCs | TC-P → Player | TC-U → UI | TC-S → Save | TC-L → i18n"),
        bullet("Separador CSV: punto y coma (;) — compatible con Excel español"),
    ])

# ── Section 14: Bugs ───────────────────────────────────────────────────────────

def s14_bugs(pid):
    append_blocks(pid, [
        h1("14 — Bug Tracker"),
        p("Registro de bugs activos. Actualizar manualmente."),
        divider(),

        h2("🐛 Bugs Activos"),
        table(["ID","Descripción","Severidad","Módulo","Estado"],[
            ["BUG-001","Jeicok no reconoce la armadura al matar Varek sin quest previa","Alto","jeicok.gd / F1 path","ABIERTO"],
            ["BUG-002","No se puede abandonar la quest de Jeicok una vez aceptada","Medio","jeicok.gd / quest_state=1","ABIERTO"],
            ["BUG-003","Flags no se resetean al iniciar nueva partida","Crítico","DialogueManager / GameManager","ABIERTO"],
            ["BUG-004","Armadura desaparece al cambiar de escena","Crítico","InventorySystem / SaveSystem","ABIERTO"],
        ]),
        p_empty(),

        h2("📋 Estados"),
        bullet("ABIERTO / EN PROGRESO / RESUELTO / NO REPRODUCIBLE / WONTFIX"),
        bullet("Severidad: Crítico (crash/data loss) | Alto (feature rota) | Medio (degradado) | Bajo (cosmético)"),
    ])

# ── Section 15: Marketing ──────────────────────────────────────────────────────

def s15_marketing(pid):
    append_blocks(pid, [
        h1("15 — Marketing & Comunidad"),
        divider(),
        callout("BACKLOG — activar cuando el juego llegue a Milestone 5+ (arte, audio y primer build jugable).", "⏳"),
        p_empty(),
        h2("📌 Placeholder"),
        bullet("Nombre de marca: Legacy of Ashes — Eryndor"),
        bullet("Canales a definir: Twitter/X, TikTok, Discord, Steam page"),
        bullet("Comunidad objetivo: fans de Hollow Knight, Diablo, Sea of Stars"),
        bullet("Steam capsule art: pendiente (requiere arte del personaje terminado)"),
        p_empty(),
        h2("🎯 Key Selling Points (draft)"),
        bullet("Narrativa oscura con decisiones morales reales — no hay camino 'correcto'"),
        bullet("Co-op online 2-4 jugadores estilo Diablo"),
        bullet("7 regiones con historia propia, facción y mecánicas únicas"),
        bullet("Zone Pass System — jugabilidad asimétrica entre amigos"),
    ])

# ── Section 16: Analytics ──────────────────────────────────────────────────────

def s16_analytics(pid):
    append_blocks(pid, [
        h1("16 — Analytics & KPIs"),
        p("Métricas de éxito por milestone. Se actualiza cuando haya build jugable."),
        divider(),

        h2("📊 KPIs por Milestone"),
        table(["Milestone","KPI","Target"],[
            ["M3 — Combate","Session length promedio","> 10 min"],
            ["M3 — Combate","Deaths per run","< 3 en zona tutorial"],
            ["M4 — UI","Completion rate Character Creation","> 90%"],
            ["M5 — Arte","Screenshot shares (devlog)","> 50 por post"],
            ["M7 — Zone Pass","Pass purchase rate de usuarios activos","> 15%"],
            ["M8 — Co-op","Sessions co-op / total sessions","> 20%"],
            ["M8 — Co-op","Gift to purchase conversion rate","> 25%"],
        ]),
        p_empty(),

        h2("📈 Métricas de Retención"),
        bullet("D1 retention: % que vuelven al día siguiente"),
        bullet("D7 retention: % que sigue jugando a la semana"),
        bullet("Quest completion rate: % que termina 'Las Cenizas que Quedan'"),
        bullet("Path distribution: % que elige cada path A/B/C/D/E"),
        p_empty(),

        callout("Herramienta de analytics: a definir — evaluar PostHog, Amplitude o custom backend.", "🛠️"),
    ])

# ── Section 17: Decision Log ───────────────────────────────────────────────────

def s17_decisions(pid):
    append_blocks(pid, [
        h1("17 — Decision Log"),
        p("Decisiones técnicas y de diseño importantes, con su justificación."),
        divider(),

        table(["Fecha","Decisión","Razón","Alternativa descartada"],[
            ["2026-05-24","Migrar de Phaser 3 a Godot 4","Iluminación 2D nativa, multiplayer built-in, desktop nativo","Quedarse en Phaser 3"],
            ["2026-05-24","GDScript como lenguaje principal","Integración nativa con Godot, sin overhead de binding","C#"],
            ["2026-05-24","Co-op online estilo Diablo (planificado)","Visión del juego requiere multijugador","Solo single-player"],
            ["2026-05-24","Zone Pass por personaje, no por cuenta","Aumenta monetización sin bloquear la experiencia base","Pass por cuenta"],
            ["2026-05-25","DialogueManager custom en vez de Dialogic plugin","Mayor control sobre flags y i18n","Dialogic plugin"],
            ["2026-05-25","QA en CSVs + sync Notion","CSVs en repo = versionado; Notion = interfaz QA amigable","Solo Notion"],
            ["2026-05-25","Facciones en inglés — nunca traducir","Son identidad propia del mundo","Traducir al español"],
            ["2026-05-25","Números romanos en lore (Casa del XV)","Consistencia lore","Números arábigos"],
            ["2026-05-25","Protocolo AI team con 9 roles","Claridad de responsabilidades, blocking rules previenen scope creep","Sin protocolo formal"],
            ["2026-05-25","stat keys: atk/mag (no str/int)","str e int son reservadas en GDScript","str/int"],
        ]),
    ])

# ── Section 18: Changelog ──────────────────────────────────────────────────────

def s18_changelog(pid):
    append_blocks(pid, [
        h1("18 — Changelog"),
        p("Historial de cambios por sesión."),
        divider(),

        h2("📅 Formato"),
        code_block(
            "### YYYY-MM-DD — [Breve título]\n"
            "Implementado: ...\n"
            "Decisiones: ...\n"
            "Pendiente: ..."
        ),
        p_empty(), divider(),

        h2("📅 2026-05-25 — Quest Completa + QA + Notion Hub"),
        bullet("IMPLEMENTADO: Quest 'Las Cenizas que Quedan' — todos los paths (A/B/C/D/E/F1/F2)"),
        bullet("IMPLEMENTADO: jeicok.gd rewrite completo (~1400 líneas, 95+ funciones)"),
        bullet("IMPLEMENTADO: varek.gd — gaps cerrados (PATH B reward 4 choices, PATH E death line)"),
        bullet("IMPLEMENTADO: DialogueManager — 10+ nuevos flags de quest"),
        bullet("IMPLEMENTADO: QA plan — 168 casos en 8 CSVs, sincronizados a Notion"),
        bullet("IMPLEMENTADO: CLAUDE.md — auto-context para nuevas sesiones"),
        bullet("IMPLEMENTADO: Hub Notion — 19 secciones completas"),
        bullet("DECISIÓN: Protocolo AI team con 9 roles + blocking rule 'Spec antes de código'"),
        bullet("BUGS DETECTADOS: BUG-001 a BUG-004 en quest / save system (pendiente fix)"),
    ])

# ── Sections index ─────────────────────────────────────────────────────────────

SECTIONS = [
    ("00_master",       "00 — Master Context",    "🎯", s00_master),
    ("01_roadmap",      "01 — Roadmap & Sprints",  "📋", s01_roadmap),
    ("02_gdd",          "02 — Game Design (GDD)",  "🎮", s02_gdd),
    ("03_systems",      "03 — Systems Design",     "⚙️", s03_systems),
    ("04_narrative",    "04 — Narrative & Lore",   "📖", s04_narrative),
    ("05_level",        "05 — Level & World",      "🗺️", s05_level),
    ("06_ux",           "06 — UX/UI Design",       "🖥️", s06_ux),
    ("07_art",          "07 — Art Direction",      "🎨", s07_art),
    ("08_tech",         "08 — Tech Stack",         "🧱", s08_tech),
    ("09_audio",        "09 — Audio Design",       "🔊", s09_audio),
    ("10_monetization", "10 — Monetización",       "💰", s10_monetization),
    ("11_multiplayer",  "11 — Multiplayer",        "🌐", s11_multiplayer),
    ("12_ai_team",      "12 — Equipo IA",          "🤖", s12_ai_team),
    ("13_qa",           "13 — QA Test Cases",      "🔍", s13_qa),
    ("14_bugs",         "14 — Bug Tracker",        "🐛", s14_bugs),
    ("15_marketing",    "15 — Marketing",          "📣", s15_marketing),
    ("16_analytics",    "16 — Analytics & KPIs",  "📊", s16_analytics),
    ("17_decisions",    "17 — Decision Log",       "📝", s17_decisions),
    ("18_changelog",    "18 — Changelog",          "📅", s18_changelog),
]

# ── Main ───────────────────────────────────────────────────────────────────────

def main():
    print("🚀  Notion Hub — Legacy of Ashes\n")
    print(f"    Hub page: {HUB_ID[:8]}...\n")

    pages   = load_pages()
    created = 0
    skipped = 0

    for key, title, emoji, populate_fn in SECTIONS:
        pid, is_new = get_or_create(key, title, emoji, pages)
        if pid is None:
            continue
        if is_new:
            populate_fn(pid)
            created += 1
        else:
            skipped += 1

    print(f"\n{'─'*50}")
    print(f"  Creadas:  {created}")
    print(f"  Saltadas: {skipped} (ya existían)")
    hub_url = f"https://notion.so/{HUB_ID.replace('-','')}"
    print(f"\n  🔗  {hub_url}")

if __name__ == "__main__":
    main()
