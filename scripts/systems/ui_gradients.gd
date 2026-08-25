extends RefCounted

# Degradados generados por código para UI. Existen para no meter PNG nuevos por
# cada viñeta o resplandor: son dos colores y un radio.

const DEFAULT_STEPS: int = 64

# Radial: `inner` en el centro, `outer` en el borde del círculo inscripto.
# Más allá del radio la textura repite `outer` (las esquinas quedan al máximo).
# `core` es hasta dónde se mantiene `inner` antes de empezar a virar: sin él la
# viñeta empieza a oscurecer desde el píxel central y se come lo que enmarca.
static func radial(inner: Color, outer: Color, core: float = 0.0, steps: int = DEFAULT_STEPS) -> GradientTexture2D:
	var gradient := Gradient.new()
	gradient.set_offset(0, 0.0)
	gradient.set_color(0, inner)
	gradient.set_offset(1, 1.0)
	gradient.set_color(1, outer)
	if core > 0.0:
		gradient.add_point(clampf(core, 0.0, 1.0), inner)

	var tex := GradientTexture2D.new()
	tex.gradient  = gradient
	tex.fill      = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to   = Vector2(1.0, 0.5)
	tex.width     = steps
	tex.height    = steps
	return tex

# Radial que se desvanece: mismo color, alfa a cero en el borde.
static func radial_fade(color: Color, core: float = 0.0, steps: int = DEFAULT_STEPS) -> GradientTexture2D:
	return radial(color, Color(color.r, color.g, color.b, 0.0), core, steps)
