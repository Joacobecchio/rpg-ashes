#!/usr/bin/env python3
"""
sync_qa_notion.py — Sincroniza los casos de prueba QA con Notion.

Primera vez (sin qa/.notion_db_id):
  - Crea la base de datos "QA — Legacy of Ashes" en la página indicada por
    NOTION_QA_PARENT_PAGE_ID
  - Guarda el database ID en qa/.notion_db_id  (gitignored)
  - Sube todos los casos con Estado = SIN TESTEAR

Siguientes veces:
  - Lee el database ID desde qa/.notion_db_id
  - Solo inserta los casos cuyo ID aún no existe en Notion
  - NUNCA modifica filas existentes — Resultado Actual, Estado, Fecha y Notas
    son propiedad del QA tester

Uso:
  cd legacy-of-ashes
  python3 scripts/tools/sync_qa_notion.py

Requiere en .env:
  NOTION_TOKEN=...
  NOTION_QA_PARENT_PAGE_ID=xxxxxxxx-xxxx-xxxx-xxxx-xxxxxxxxxxxx
"""

import csv
import json
import os
import sys
import time
import urllib.request
import urllib.error
from pathlib import Path

# ── Configuración ─────────────────────────────────────────────────────────────

def _load_env():
    env_path = Path(__file__).parent.parent.parent / ".env"
    if env_path.exists():
        for line in env_path.read_text().splitlines():
            line = line.strip()
            if line and not line.startswith("#") and "=" in line:
                k, v = line.split("=", 1)
                os.environ.setdefault(k.strip(), v.strip())

_load_env()

TOKEN = os.environ.get("NOTION_TOKEN")
PARENT_PAGE_ID = os.environ.get("NOTION_QA_PARENT_PAGE_ID")

if not TOKEN:
    sys.exit("❌  NOTION_TOKEN no está seteado en .env")
if not PARENT_PAGE_ID:
    sys.exit(
        "❌  NOTION_QA_PARENT_PAGE_ID no está seteado.\n"
        "    Creá una página en Notion, copiá el ID de la URL y agregalo al .env:\n"
        "    NOTION_QA_PARENT_PAGE_ID=xxxxxxxx-xxxx-xxxx-xxxx-xxxxxxxxxxxx"
    )

QA_DIR     = Path(__file__).parent.parent.parent / "qa"
DB_ID_FILE = QA_DIR / ".notion_db_id"
CSV_FILES  = sorted(QA_DIR.glob("TC-*.csv"))

HEADERS = {
    "Authorization": f"Bearer {TOKEN}",
    "Notion-Version": "2022-06-28",
    "Content-Type": "application/json",
}

# ── HTTP helper ───────────────────────────────────────────────────────────────

def req(method, path, body=None):
    url  = f"https://api.notion.com/v1{path}"
    data = json.dumps(body).encode() if body else None
    r    = urllib.request.Request(url, data=data, headers=HEADERS, method=method)
    try:
        with urllib.request.urlopen(r) as res:
            return json.loads(res.read())
    except urllib.error.HTTPError as e:
        print(f"  ⚠️  HTTP {e.code}: {e.read().decode()[:300]}")
        return None

# ── Notion property builders ──────────────────────────────────────────────────

def rt(value):
    """rich_text property value (max 2000 chars)."""
    if not value:
        return []
    return [{"type": "text", "text": {"content": str(value)[:2000]}}]

def sel(name):
    """select property value."""
    return {"name": name} if name else None

# ── Base de datos ─────────────────────────────────────────────────────────────

def create_database():
    print("📦  Creando base de datos QA en Notion...")
    body = {
        "parent": {"type": "page_id", "page_id": PARENT_PAGE_ID},
        "title": [{"type": "text", "text": {"content": "QA — Legacy of Ashes"}}],
        "properties": {
            "Nombre del Caso": {"title": {}},
            "ID":              {"rich_text": {}},
            "Sección":         {"select": {}},
            "Módulo":          {"rich_text": {}},
            "Precondiciones":  {"rich_text": {}},
            "Pasos":           {"rich_text": {}},
            "Resultado Esperado": {"rich_text": {}},
            "Resultado Actual":   {"rich_text": {}},
            "Estado": {
                "select": {
                    "options": [
                        {"name": "SIN TESTEAR", "color": "default"},
                        {"name": "PASS",        "color": "green"},
                        {"name": "FAIL",        "color": "red"},
                        {"name": "BLOQUEADO",   "color": "orange"},
                    ]
                }
            },
            "Severidad": {
                "select": {
                    "options": [
                        {"name": "Crítico", "color": "red"},
                        {"name": "Alto",    "color": "orange"},
                        {"name": "Medio",   "color": "yellow"},
                        {"name": "Bajo",    "color": "blue"},
                    ]
                }
            },
            "Prioridad": {
                "select": {
                    "options": [
                        {"name": "P1", "color": "red"},
                        {"name": "P2", "color": "yellow"},
                        {"name": "P3", "color": "blue"},
                    ]
                }
            },
            "Build": {"rich_text": {}},
            "Fecha": {"date": {}},
            "Notas": {"rich_text": {}},
        },
    }
    result = req("POST", "/databases", body)
    if not result:
        sys.exit("❌  No se pudo crear la base de datos. Verificar token y page ID.")
    db_id = result["id"]
    DB_ID_FILE.write_text(db_id)
    print(f"  ✅  Base de datos creada: {db_id}")
    print(f"  ✅  ID guardado en {DB_ID_FILE.name}")
    return db_id

def get_existing_ids(db_id):
    """Retorna un set con todos los IDs de casos ya en Notion (ej. TC-D001)."""
    existing = set()
    cursor   = None
    while True:
        body = {"page_size": 100}
        if cursor:
            body["start_cursor"] = cursor
        result = req("POST", f"/databases/{db_id}/query", body)
        if not result:
            break
        for page in result.get("results", []):
            id_rt = page.get("properties", {}).get("ID", {}).get("rich_text", [])
            if id_rt:
                existing.add(id_rt[0]["plain_text"])
        if not result.get("has_more"):
            break
        cursor = result.get("next_cursor")
        time.sleep(0.35)
    return existing

# ── Inserción de casos ────────────────────────────────────────────────────────

def section_name(csv_path):
    """TC-03_quest_cenizas → Quest Cenizas"""
    stem   = csv_path.stem          # "TC-03_quest_cenizas"
    parts  = stem.split("_", 1)     # ["TC-03", "quest_cenizas"]
    label  = parts[1] if len(parts) > 1 else stem
    return label.replace("_", " ").title()

def insert_case(db_id, row, section):
    body = {
        "parent": {"database_id": db_id},
        "properties": {
            "Nombre del Caso":    {"title":       rt(row.get("Nombre del Caso", ""))},
            "ID":                 {"rich_text":   rt(row.get("ID", ""))},
            "Sección":            {"select":      sel(section)},
            "Módulo":             {"rich_text":   rt(row.get("Módulo", ""))},
            "Precondiciones":     {"rich_text":   rt(row.get("Precondiciones", ""))},
            "Pasos":              {"rich_text":   rt(row.get("Pasos", ""))},
            "Resultado Esperado": {"rich_text":   rt(row.get("Resultado Esperado", ""))},
            "Resultado Actual":   {"rich_text":   []},
            "Estado":             {"select":      sel("SIN TESTEAR")},
            "Severidad":          {"select":      sel(row.get("Severidad", "Medio"))},
            "Prioridad":          {"select":      sel(row.get("Prioridad", "P2"))},
            "Build":              {"rich_text":   []},
            "Fecha":              {"date":        None},
            "Notas":              {"rich_text":   []},
        },
    }
    return req("POST", "/pages", body)

# ── CSV loader ────────────────────────────────────────────────────────────────

def load_csv(path):
    rows = []
    with open(path, encoding="utf-8") as f:
        for row in csv.DictReader(f, delimiter=";"):
            rows.append(dict(row))
    return rows

# ── Main ──────────────────────────────────────────────────────────────────────

def main():
    print("🔍  QA Notion Sync — Legacy of Ashes\n")

    # Obtener o crear base de datos
    if DB_ID_FILE.exists():
        db_id = DB_ID_FILE.read_text().strip()
        print(f"📋  Base de datos existente: {db_id}")
    else:
        db_id = create_database()

    # IDs ya en Notion
    print("\n🔎  Consultando casos existentes en Notion...")
    existing = get_existing_ids(db_id)
    print(f"    {len(existing)} casos ya sincronizados\n")

    # Procesar CSVs
    added   = 0
    skipped = 0
    errors  = 0

    for csv_path in CSV_FILES:
        section = section_name(csv_path)
        rows    = load_csv(csv_path)
        new_in_file = [r for r in rows if r.get("ID", "").strip() and r["ID"].strip() not in existing]

        if not new_in_file:
            print(f"  ⏭   {csv_path.name} — sin casos nuevos")
            continue

        print(f"  📄  {csv_path.name} — {len(new_in_file)} casos nuevos")
        for row in new_in_file:
            tc_id = row["ID"].strip()
            result = insert_case(db_id, row, section)
            if result:
                added += 1
                print(f"       ✅  {tc_id}: {row.get('Nombre del Caso', '')[:70]}")
            else:
                errors += 1
                print(f"       ❌  {tc_id}: falló el insert")
            time.sleep(0.35)   # Notion rate limit: ~3 req/s

    # Resumen
    print(f"\n{'─'*55}")
    print(f"  Agregados:       {added}")
    print(f"  Ya existían:     {skipped + (len(existing))}")
    print(f"  Errores:         {errors}")
    db_url = f"https://notion.so/{db_id.replace('-', '')}"
    print(f"\n  🔗  {db_url}")

if __name__ == "__main__":
    main()
