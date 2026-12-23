# Makes the game font, assets/fonts/YouTDSerif-Regular.ttf:
# Marcellus with the digits of Cinzel. Marcellus draws digits
# old style (0 like O, 1 like I), Cinzel's are normal height.
# Both fonts are under the SIL Open Font License. Marcellus
# reserves its name, so the modified font has its own name.
#
# Needs fontTools (pip install fonttools). Run from the project:
#   python tools/fonts/make_game_font.py <Marcellus-Regular.ttf> <Cinzel[wght].ttf>
#
# Sources: https://fonts.google.com/specimen/Marcellus and
# https://fonts.google.com/specimen/Cinzel

import sys

from fontTools.pens.recordingPen import DecomposingRecordingPen
from fontTools.pens.transformPen import TransformPen
from fontTools.pens.ttGlyphPen import TTGlyphPen
from fontTools.ttLib import TTFont
from fontTools.varLib.instancer import instantiateVariableFont

OUT_PATH = "assets/fonts/YouTDSerif-Regular.ttf"
FAMILY_NAME = "YouTD Serif"
DIGITS = "0123456789"


def main(marcellus_path, cinzel_path):
	base = TTFont(marcellus_path)
	donor = TTFont(cinzel_path)
	if "fvar" in donor:
		donor = instantiateVariableFont(donor, {"wght": 400})

	base_cmap = base.getBestCmap()
	donor_cmap = donor.getBestCmap()
	donor_glyphs = donor.getGlyphSet()

#	Cinzel's digits are as tall as its capitals: scale them to
#	Marcellus' capitals
	scale = base["OS/2"].sCapHeight / donor["OS/2"].sCapHeight
	for digit in DIGITS:
		code = ord(digit)
		base_name = base_cmap[code]
		donor_name = donor_cmap[code]

		recording = DecomposingRecordingPen(donor_glyphs)
		donor_glyphs[donor_name].draw(recording)
		pen = TTGlyphPen(None)
		recording.replay(TransformPen(pen, (scale, 0, 0, scale, 0, 0)))
		base["glyf"][base_name] = pen.glyph()

		advance, _ = donor["hmtx"][donor_name]
		glyph = base["glyf"][base_name]
		glyph.recalcBounds(base["glyf"])
		base["hmtx"][base_name] = (round(advance * scale), getattr(glyph, "xMin", 0))

	for record in base["name"].names:
		if record.nameID in (1, 16):
			record.string = FAMILY_NAME
		elif record.nameID == 4:
			record.string = FAMILY_NAME + " Regular"
		elif record.nameID == 6:
			record.string = FAMILY_NAME.replace(" ", "") + "-Regular"
		elif record.nameID == 3:
			record.string = FAMILY_NAME.replace(" ", "") + "-Regular;made from Marcellus and Cinzel"

	base.save(OUT_PATH)
	print("saved", OUT_PATH)


if __name__ == "__main__":
	main(sys.argv[1], sys.argv[2])
