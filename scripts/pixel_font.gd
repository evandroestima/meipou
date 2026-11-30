class_name PixelFont
extends RefCounted
## Fonte bitmap de 5 px de altura desenhada com retângulos, para textos nítidos em pixel art.
## A maioria dos glifos tem 3 px de largura; M, W e Z têm 5 e N tem 4 (largura = tamanho / 5).
## Suporta dígitos, A–Z (maiúsculas, sem acento) e os símbolos / % . , + - : ! ? e espaço.
## wrap() quebra um texto em linhas que cabem numa largura.
## Letras minúsculas são convertidas para maiúsculas.

## Largura padrão (glifos de 15 caracteres).
const GLYPH_W := 3
const GLYPH_H := 5
const GLYPHS := {
	"0": "111101101101111",
	"1": "010110010010111",
	"2": "111001111100111",
	"3": "111001111001111",
	"4": "101101111001001",
	"5": "111100111001111",
	"6": "111100111101111",
	"7": "111001001001001",
	"8": "111101111101111",
	"9": "111101111001111",
	"A": "010101111101101",
	"B": "110101110101110",
	"C": "011100100100011",
	"D": "110101101101110",
	"E": "111100111100111",
	"F": "111100110100100",
	"G": "011100101101011",
	"H": "101101111101101",
	"I": "111010010010111",
	"J": "001001001101010",
	"K": "101101110101101",
	"L": "100100100100111",
	"M": "1000111011101011000110001",
	"N": "10011101101110011001",
	"O": "010101101101010",
	"P": "111101111100100",
	"Q": "010101101110011",
	"R": "110101110101101",
	"S": "011100010001110",
	"T": "111010010010010",
	"U": "101101101101111",
	"V": "101101101101010",
	"W": "1000110001101011101110001",
	"X": "101101010101101",
	"Y": "101101010010010",
	"Z": "1111100010001000100011111",
	"/": "001001010100100",
	"%": "101001010100101",
	".": "000000000000010",
	"+": "000010111010000",
	"-": "000000111000000",
	":": "000010000010000",
	" ": "000000000000000",
	"!": "11101",
	"?": "111001011000010",
	",": "00011",
}


static func text_width(text: String, px: int = 1) -> int:
	if text.is_empty():
		return 0
	var w := 0
	for ch in text.to_upper():
		w += _glyph_width(_glyph(ch)) + 1
	return (w - 1) * px


## Quebra `text` em linhas de no máximo `max_width` px (quebra nos espaços; "\n" força linha).
static func wrap(text: String, max_width: int, px: int = 1) -> PackedStringArray:
	var lines: PackedStringArray = []
	for paragraph in text.split("\n"):
		var line := ""
		for word in paragraph.split(" ", false):
			var candidate := word if line == "" else line + " " + word
			if line != "" and text_width(candidate, px) > max_width:
				lines.append(line)
				line = word
			else:
				line = candidate
		lines.append(line)
	return lines


static func _glyph(ch: String) -> String:
	return GLYPHS.get(ch, GLYPHS[" "])


@warning_ignore("integer_division")
static func _glyph_width(glyph: String) -> int:
	return glyph.length() / GLYPH_H


## Desenha `text` com o canto superior esquerdo em `pos`. `px` é o tamanho de cada pixel.
## Se `outline.a > 0`, desenha um contorno de 1 px (em escala) por trás.
static func draw_text(canvas: CanvasItem, pos: Vector2, text: String, color: Color,
		px: int = 1, outline: Color = Color(0, 0, 0, 0)) -> void:
	if outline.a > 0.0:
		_draw_pixels(canvas, pos, text, outline, px, px)
	_draw_pixels(canvas, pos, text, color, px, 0)


static func _draw_pixels(canvas: CanvasItem, pos: Vector2, text: String, color: Color,
		px: int, grow: int) -> void:
	var x := pos.x
	for ch in text.to_upper():
		var glyph := _glyph(ch)
		var gw := _glyph_width(glyph)
		for i in glyph.length():
			if glyph[i] == "1":
				var gx := x + (i % gw) * px
				@warning_ignore("integer_division")
				var gy := pos.y + (i / gw) * px
				canvas.draw_rect(Rect2(gx - grow, gy - grow, px + grow * 2, px + grow * 2), color)
		x += (gw + 1) * px
