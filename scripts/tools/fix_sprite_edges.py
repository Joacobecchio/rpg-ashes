#!/usr/bin/env python3
"""Limpia el borde de los sprites de cabeza del paper-doll.

EL PROBLEMA
Los PNG de cabeza se recortaron de una ilustración con el cuerpo incluido, y en
el borde inferior quedó residuo del recorte: píxeles con alfa parcial cuyo RGB
es pálido (casi blanco). Un píxel transparente igual guarda color, y al
componer la cabeza sobre el cuerpo ese color se mezcla: aparece un halo
blanquecino cruzando la garganta, muy visible a 470 px de alto.

LA SOLUCIÓN
Tres pasadas:

  1. Alpha bleed — a cada píxel no totalmente opaco se le reescribe el RGB con
     el promedio de sus vecinos opacos. El píxel sigue igual de transparente,
     pero ahora "sangra" el color de la piel en vez del blanco del recorte.

  2. Barrido de polvo — el alfa por debajo de MIN_ALPHA se lleva a 0.

  3. Desvanecido del borde inferior — el halo peor es OPACO: forma parte del
     dibujo, es el filo con que se separó la cabeza del cuerpo. No se puede
     recolorear, hay que sacarlo. Se borra el CUT_FRAC inferior de la cabeza y
     se desvanece el FADE_FRAC siguiente, para que el cuello de la cabeza se
     funda con el del cuerpo en vez de terminar en un filo.

     Esto se apoya en un hecho del arte: los cuerpos YA traen el cuello completo
     dibujado (columna, garganta, clavículas); el hueco oscuro es solo el borde
     donde enchufa la cabeza. Acortar el cuello de la cabeza no deja ningún vacío.

No cambia la silueta ni el dibujo salvo en ese borde inferior.

⚠️ NO ES IDEMPOTENTE: la pasada 3 come cuello en cada corrida. Correr siempre
sobre los PNG originales — `git checkout -- assets/images/characters/heads/`
antes de volver a ejecutarlo.

USO
    git checkout -- assets/images/characters/heads/      # partir de los originales
    python3 scripts/tools/fix_sprite_edges.py            # aplica sobre assets
    python3 scripts/tools/fix_sprite_edges.py --dry-run  # solo informa

Si se ajusta CUT_FRAC o FADE_FRAC hay que revisar PLACE_CHIN_Y en
scripts/systems/character_appearance.gd: acortar el cuello mueve el calce.
"""

import sys
from pathlib import Path

try:
    from PIL import Image
except ImportError:
    sys.exit("Falta Pillow: pip3 install --user Pillow")

ROOT = Path(__file__).resolve().parents[2]
HEADS = ROOT / "assets/images/characters/heads"

MIN_ALPHA = 24      # por debajo de esto el píxel es polvo: se borra
OPAQUE = 250        # a partir de esto el píxel es fuente de color confiable
RADIUS = 3          # radio de búsqueda de vecinos opacos

# Fracciones del ALTO de la cabeza. Medidas comparando el empalme ampliado 4x
# sobre human_male_head-1_front: por debajo de 0.045 el filo blanco sigue
# asomando; por encima se empieza a comer mandíbula.
CUT_FRAC = 0.045    # se borra del todo
FADE_FRAC = 0.055   # se desvanece a continuación


def bleed(img: Image.Image) -> tuple[Image.Image, int, int]:
    """Devuelve (imagen corregida, píxeles recoloreados, píxeles borrados)."""
    img = img.convert("RGBA")
    w, h = img.size
    px = img.load()

    # Snapshot de los opacos: la corrección no debe alimentarse de sí misma.
    src = [[px[x, y] if px[x, y][3] >= OPAQUE else None for y in range(h)]
           for x in range(w)]

    recolored = 0
    erased = 0
    for y in range(h):
        for x in range(w):
            r, g, b, a = px[x, y]
            if a >= OPAQUE:
                continue
            if a < MIN_ALPHA:
                if a:
                    erased += 1
                px[x, y] = (r, g, b, 0)
                continue

            sr = sg = sb = n = 0
            for dy in range(-RADIUS, RADIUS + 1):
                yy = y + dy
                if not 0 <= yy < h:
                    continue
                for dx in range(-RADIUS, RADIUS + 1):
                    xx = x + dx
                    if not 0 <= xx < w:
                        continue
                    c = src[xx][yy]
                    if c is not None:
                        sr += c[0]; sg += c[1]; sb += c[2]; n += 1
            if n:
                px[x, y] = (sr // n, sg // n, sb // n, a)
                recolored += 1

    return img, recolored, erased


def fade_bottom(img: Image.Image) -> int:
    """Borra y desvanece el borde inferior. Devuelve las filas afectadas."""
    img = img.convert("RGBA")
    w, h = img.size
    px = img.load()
    box = img.getbbox()
    if box is None:
        return 0
    bottom = box[3]

    cut = max(1, int(h * CUT_FRAC))
    fade = max(1, int(h * FADE_FRAC))
    for y in range(h):
        depth = bottom - y
        if depth <= 0:
            continue
        if depth <= cut:
            k = 0.0
        elif depth <= cut + fade:
            k = (depth - cut) / fade
        else:
            continue
        for x in range(w):
            r, g, b, a = px[x, y]
            if a:
                px[x, y] = (r, g, b, int(a * k))
    return cut + fade


def main() -> None:
    dry = "--dry-run" in sys.argv
    if not HEADS.is_dir():
        sys.exit(f"No existe {HEADS}")

    files = sorted(HEADS.rglob("*.png"))
    if not files:
        sys.exit("No se encontraron PNG de cabeza")

    total_r = total_e = 0
    for f in files:
        img, r, e = bleed(Image.open(f))
        rows = fade_bottom(img)
        total_r += r
        total_e += e
        rel = f.relative_to(ROOT)
        print(f"{'[dry] ' if dry else ''}{rel}: {r} recoloreados, "
              f"{e} borrados, {rows} filas desvanecidas")
        if not dry:
            img.save(f)

    print(f"\n{len(files)} archivos · {total_r} píxeles recoloreados · "
          f"{total_e} borrados{' (dry-run, sin escribir)' if dry else ''}")


if __name__ == "__main__":
    main()
