---
id: LOA-006
titulo: Audio mínimo — pista ambiente y 8 SFX (B2)
estado: hecho
prioridad: P1
estimacion: S
area: audio / sistemas
depende_de: [LOA-002, LOA-003, LOA-005]
---

## Contexto

El bloque B2 de M1 define audio mínimo como *"una pista ambiente + ~8 SFX"* para dar
peso al mundo, al combate y al cierre de la demo. Todos los archivos viven en
`assets/audio/` como WAV PCM 16-bit estándar y pueden reemplazarse 1:1 por grabaciones
definitivas sin tocar código.

## Implementación

- **Generador determinístico (`scripts/tools/generate_audio_b2.py`):** genera 1 loop ambiente continuo (`ambient_ash.wav`, 10s crossfaded en Re menor / viento ceniciento) y 8 SFX (`sfx_swing`, `sfx_hit`, `sfx_crit`, `sfx_player_hurt`, `sfx_death`, `sfx_ui_click`, `sfx_item_pickup`, `sfx_ending`) — ~707 KB totales.
- **Autoload `AudioManager` (`scripts/autoloads/audio_manager.gd`, registrado en `project.godot`):**
  - `PROCESS_MODE_ALWAYS`, pool de 6 `AudioStreamPlayer` para SFX (evita cortes cuando 4 `HollowGuard` atacan juntos) con variación sutil de pitch (`pitch_jitter`), y 1 reproductor en loop para el ambiente con fade-in inicial.
  - Manejo defensivo si falta un archivo (`push_warning` una sola vez, sin crash).
  - API `play_sfx()`, `start_ambient()`, `stop_ambient()`, `set_muted()`, `toggle_mute()`, `is_muted()`.
- **Integración:**
  - Combate/muerte: `player.gd` (`swing`, `player_hurt`, `death`), `enemy.gd`, `varek.gd`, `jeicok.gd` (`hit` / `crit`).
  - Inventario: `inventory_system.gd` (`item_pickup`).
  - UI/Diálogo/Cierre: `main_menu.gd`, `settings.gd`, `pause_menu.gd`, `dialogue_box.gd` (`ui_click`), `ending_screen.gd` (`ending` + `ui_click`).
  - Toggle **SONIDO / AUDIO** (*Activado / Silenciado*) agregado en `settings.gd`.

## Casos de QA

- `qa/TC-06_ui.csv`: `TC-U059`..`TC-U062` (ambiente en loop sin cortes, SFX de combate/muerte/ítem/cierre, toggle de silencio en Ajustes, sin errores de consola).
