extends Node2D

const _V    := "res://assets/images/tilesets/epic-rpg/village/Epic RPG World - The Village V2.1/"
const _BLDG := _V + "buildings/Free_Premade_houses.png"

const _SMOKE_DARK  := _V + "buildings/Animated stuff/chimney-smoke-chiminey 1 - dark smoke.png"
const _SMOKE_WHITE := _V + "buildings/Animated stuff/chimney-smoke-chiminey 1 - white smoke.png"
const _NPC         := _V + "NPCs/"

# ── Edificios: [region Rect2, posición top-left] ────────────────────────────────
# Todos de Free_Premade_houses.png (2048×1536).
# Layout: calle oeste (x~380-850) | camino central (x~1040-1520) | calle este (x~1560-2050)
const _BUILDINGS := [
	# ── Norte central: Casa del Quince ──
	[Rect2(1040,  64, 302, 246), Vector2(1129, 5080)],   # 302×246 px
	# ── Distrito oeste ──
	[Rect2(  20,  36, 426, 333), Vector2( 370, 5240)],   # casa grande 2 plantas
	[Rect2(  66, 388, 380, 244), Vector2( 410, 5640)],   # casa mediana
	[Rect2(  20, 699, 388, 214), Vector2( 470, 5900)],   # herrería baja
	# ── Distrito este (casas con hiedra) ──
	[Rect2(1425, 269, 414, 362), Vector2(1600, 5230)],   # casa ivy grande
	[Rect2(1440,  13, 384, 243), Vector2(1630, 5650)],   # casa ivy
	[Rect2(1444, 685, 377, 275), Vector2(1640, 5930)],   # casa ivy pequeña
	# ── Sur central: Taberna ──
	[Rect2( 522, 603, 518, 187), Vector2( 980, 5950)],   # taberna ancha
]

# ── Humo (pos, tex, intermitente) ──────────────────────────────────────────────
const _SMOKE := [
	[Vector2(1280, 5120), "dark",  false],  # Casa del Quince
	[Vector2( 664, 5938), "dark",  false],  # Herrería
	[Vector2(1239, 5968), "white", true ],  # Taberna
]

# ── NPCs estáticos: [tex_path, pos, fw, fh, n_frames, row_y, fps, scale] ──────
# Posicionados en calles, no dentro de edificios
const _NPCS := [
	[_NPC + "blacksmith/blacksmith-anim-idle.png",
		Vector2( 900, 5940), 160, 160, 8, 0, 5.0, 1.5],   # calle sur oeste
	[_NPC + "Vendor/vendor-idle.png",
		Vector2(1880, 5440), 160, 160, 8, 0, 5.0, 1.5],   # calle norte este
	[_NPC + "fisherman/beard/fisherman-beard-idle.png",
		Vector2(1200, 6060), 192, 192, 10, 0, 5.0, 1.3],  # calle sur
	[_NPC + "skill master/skill_master-idle.png",
		Vector2(1280, 5400), 160, 160, 4, 0, 4.0, 1.5],   # plaza CdQ
	[_NPC + "villager/female/skin1/villager-cloth2-idle.png",
		Vector2( 880, 5560), 160, 160, 10, 0, 5.0, 1.5],  # calle oeste
	[_NPC + "villager/male/skin1/villager-cloth2-idle.png",
		Vector2( 820, 5630), 160, 160, 10, 0, 5.0, 1.5],  # calle oeste
]

func _ready() -> void:
	_add_buildings()
	for entry in _SMOKE:
		_add_smoke(entry[0], entry[1], entry[2])
	for entry in _NPCS:
		_add_npc(entry[0], entry[1], entry[2], entry[3], entry[4], entry[5], entry[6], entry[7])

# ── Edificios ─────────────────────────────────────────────────────────────────

func _add_buildings() -> void:
	var tex := load(_BLDG) as Texture2D
	if not tex:
		push_warning("ValdrekProps: no se cargó edificios %s" % _BLDG)
		return
	for entry in _BUILDINGS:
		var region: Rect2  = entry[0]
		var pos:    Vector2 = entry[1]

		var sprite             := Sprite2D.new()
		sprite.texture          = tex
		sprite.region_enabled   = true
		sprite.region_rect      = region
		sprite.centered         = false
		sprite.position         = pos
		sprite.z_index          = 0
		sprite.texture_filter   = CanvasItem.TEXTURE_FILTER_NEAREST
		add_child(sprite)

# ── Humo ───────────────────────────────────────────────────────────────────────

func _add_smoke(pos: Vector2, kind: String, intermittent: bool) -> void:
	var path := _SMOKE_DARK if kind == "dark" else _SMOKE_WHITE
	var tex  := load(path) as Texture2D
	if not tex:
		push_warning("ValdrekProps: no se cargó humo %s" % path)
		return

	var sprite          := AnimatedSprite2D.new()
	sprite.position      = pos
	sprite.z_index       = 4
	sprite.scale         = Vector2(1.2, 1.2)
	var frames           := SpriteFrames.new()
	frames.add_animation("smoke")
	frames.set_animation_loop("smoke", true)
	frames.set_animation_speed("smoke", 8.0)
	for i in 24:
		var a        := AtlasTexture.new()
		a.atlas       = tex
		a.region      = Rect2(i * 64, 0, 64, 64)
		frames.add_frame("smoke", a)
	sprite.sprite_frames = frames
	sprite.play("smoke")
	add_child(sprite)

	if intermittent:
		_setup_intermittent(sprite)

func _setup_intermittent(sprite: AnimatedSprite2D) -> void:
	var timer           := Timer.new()
	timer.wait_time      = randf_range(5.0, 9.0)
	timer.one_shot       = false
	add_child(timer)
	timer.timeout.connect(func():
		if sprite.is_playing():
			sprite.stop()
			timer.wait_time = randf_range(4.0, 8.0)
		else:
			sprite.play("smoke")
			timer.wait_time = randf_range(5.0, 9.0)
	)
	timer.start()

# ── NPCs estáticos ─────────────────────────────────────────────────────────────

func _add_npc(
		tex_path: String, pos: Vector2,
		fw: int, fh: int, n: int, row_y: int,
		fps: float, sc: float) -> void:
	var tex := load(tex_path) as Texture2D
	if not tex:
		push_warning("ValdrekProps: no se cargó NPC %s" % tex_path)
		return

	var sprite          := AnimatedSprite2D.new()
	sprite.position      = pos
	sprite.z_index       = 1
	sprite.scale         = Vector2(sc, sc)
	var frames           := SpriteFrames.new()
	frames.add_animation("idle")
	frames.set_animation_loop("idle", true)
	frames.set_animation_speed("idle", fps)
	for i in n:
		var a        := AtlasTexture.new()
		a.atlas       = tex
		a.region      = Rect2(i * fw, row_y, fw, fh)
		frames.add_frame("idle", a)
	sprite.sprite_frames = frames
	sprite.play("idle")
	add_child(sprite)
