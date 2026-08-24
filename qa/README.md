# QA — Legacy of Ashes

Cada archivo `.csv` es una sección (tab) del plan de pruebas.
Separador: `;` (punto y coma) — compatible con Excel en español y Google Sheets.

## Cómo importar a Google Sheets

1. Abrí Google Sheets → Archivo → Importar
2. Subí un CSV → elegí "separador personalizado → `;`"
3. Repetí por cada archivo CSV — cada uno queda en una hoja separada

## Cómo importar a Excel

Abrí el CSV → se detecta automáticamente el separador `;` en configuración regional español.

## Archivos

| Archivo | Contenido |
|---------|-----------|
| TC-01_dialogo.csv | DialogueManager, dialogue_box, choices, gold widget |
| TC-02_inventario.csv | InventorySystem, equip/unequip, items del Quince |
| TC-03_quest_cenizas.csv | Quest "Las Cenizas que Quedan" — todos los paths |
| TC-04_npcs.csv | Jeicok, Varek, Hollow Guards |
| TC-05_player.csv | Movimiento, combate, XP, stats |
| TC-06_ui.csv | HUD, menús, pausa, character creation |
| TC-07_save_load.csv | SaveSystem — persistencia de flags, inventario, posición |
| TC-08_i18n.csv | Cambio de idioma EN/ES en diálogos y UI |

## Columnas

| Columna | Descripción |
|---------|-------------|
| ID | Identificador único del caso (ej. TC-D001) |
| Módulo | Sistema o área que se prueba |
| Nombre del Caso | Descripción breve del test |
| Precondiciones | Estado del juego antes de ejecutar el test |
| Pasos | Pasos a seguir (separados por ` → `) |
| Resultado Esperado | Qué debería pasar |
| Resultado Actual | Lo que realmente pasó — **completar al testear** |
| Estado | SIN TESTEAR / PASS / FAIL / BLOQUEADO |
| Severidad | Crítico / Alto / Medio / Bajo |
| Prioridad | P1 / P2 / P3 |
| Build | Versión/commit testeado |
| Fecha | Fecha del test |
| Notas | Observaciones libres |

## Convención de IDs

- `TC-D` → Diálogo
- `TC-I` → Inventario
- `TC-Q` → Quest
- `TC-N` → NPCs
- `TC-P` → Player
- `TC-U` → UI
- `TC-S` → Save/Load
- `TC-L` → i18n (Language)

## Proceso de actualización

Cada vez que se implementa una feature nueva, se agregan los casos correspondientes
al CSV de la sección relevante antes de cerrar la sesión de desarrollo.
