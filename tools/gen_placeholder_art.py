"""Gera a arte PROVISÓRIA (original) de itens e do NPC mercador em assets/sprites/.

Rodar da raiz do projeto:  python tools/gen_placeholder_art.py
Desenha formas simples num grid de pixels e aplica contorno escuro automático.
Quando a arte final chegar, basta trocar os PNGs (mesmo nome/tamanho) ou os caminhos nos .tres.
"""
import os
import struct
import zlib

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUTLINE = (34, 24, 40, 255)


def canvas(w, h):
    return [[None] * w for _ in range(h)]


def put(img, x, y, c):
    if 0 <= y < len(img) and 0 <= x < len(img[0]):
        img[y][x] = c


def rect(img, x0, y0, x1, y1, c):
    for y in range(y0, y1 + 1):
        for x in range(x0, x1 + 1):
            put(img, x, y, c)


def ellipse(img, cx, cy, rx, ry, c):
    for y in range(int(cy - ry), int(cy + ry) + 1):
        for x in range(int(cx - rx), int(cx + rx) + 1):
            if ((x - cx) / rx) ** 2 + ((y - cy) / ry) ** 2 <= 1.0:
                put(img, x, y, c)


def outline(img):
    h, w = len(img), len(img[0])
    out = [row[:] for row in img]
    for y in range(h):
        for x in range(w):
            if img[y][x] is None and any(
                    0 <= x + dx < w and 0 <= y + dy < h and img[y + dy][x + dx] not in (None, OUTLINE)
                    for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1))):
                out[y][x] = OUTLINE
    return out


def save_png(img, rel_path):
    h, w = len(img), len(img[0])
    raw = b''.join(b'\x00' + b''.join(bytes(c if c else (0, 0, 0, 0)) for c in row) for row in img)

    def chunk(t, d):
        return struct.pack('>I', len(d)) + t + d + struct.pack('>I', zlib.crc32(t + d) & 0xffffffff)

    png = (b'\x89PNG\r\n\x1a\n' + chunk(b'IHDR', struct.pack('>IIBBBBB', w, h, 8, 6, 0, 0, 0))
           + chunk(b'IDAT', zlib.compress(raw)) + chunk(b'IEND', b''))
    path = os.path.join(ROOT, rel_path)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, 'wb') as f:
        f.write(png)
    print(rel_path)


def shade(c, k):
    return tuple(max(0, min(255, int(v * k))) for v in c[:3]) + (255,)


def potion(liquid):
    """Frasco redondo com gargalo e rolha, 32x32."""
    img = canvas(32, 32)
    glass = (225, 235, 245, 255)
    ellipse(img, 15.5, 20, 9, 8.5, glass)            # bojo de vidro
    rect(img, 13, 7, 18, 12, glass)                  # gargalo
    ellipse(img, 15.5, 21, 7.5, 6.5, liquid)         # líquido
    rect(img, 14, 13, 17, 14, liquid)
    rect(img, 12, 4, 19, 7, (150, 100, 60, 255))     # rolha
    rect(img, 12, 4, 19, 4, (185, 135, 85, 255))
    ellipse(img, 19, 18, 2, 3, shade(liquid, 1.45))  # brilho
    put(img, 11, 17, (255, 255, 255, 255))
    put(img, 11, 18, (255, 255, 255, 255))
    rect(img, 9, 24, 22, 26, shade(liquid, 0.75))    # sombra do fundo
    return outline(img)


def slime_goo():
    img = canvas(32, 32)
    base = (110, 200, 95, 255)
    ellipse(img, 16, 21, 11, 7, base)
    ellipse(img, 16, 15, 6, 7, base)
    ellipse(img, 16, 9, 3, 4, base)
    ellipse(img, 12, 18, 3, 3, shade(base, 1.3))
    put(img, 11, 16, (240, 255, 235, 255))
    rect(img, 7, 25, 25, 26, shade(base, 0.75))
    return outline(img)


def moss_leaf():
    img = canvas(32, 32)
    base = (80, 170, 70, 255)
    for i in range(18):                               # folha inclinada (elipse girada à mão)
        cx, cy = 8 + i * 0.85, 24 - i * 0.95
        r = 5.5 * (1 - abs(i - 9) / 10.5)
        ellipse(img, cx, cy, max(r, 0.8), max(r, 0.8), base)
    for i in range(16):                               # nervura
        put(img, int(9 + i * 0.85), int(23 - i * 0.95), shade(base, 0.7))
    rect(img, 5, 26, 7, 28, (110, 80, 50, 255))       # cabinho
    return outline(img)


def merchant():
    """Mercador de 32x64 (pés na base): chapéu, avental, mochila grande."""
    img = canvas(32, 64)
    skin = (240, 200, 160, 255)
    robe = (70, 120, 90, 255)
    apron = (230, 220, 190, 255)
    hat = (150, 70, 50, 255)
    bag = (160, 110, 60, 255)
    rect(img, 1, 22, 9, 46, bag)                      # mochila atrás
    rect(img, 2, 23, 8, 24, shade(bag, 1.2))
    rect(img, 10, 26, 22, 56, robe)                   # túnica
    rect(img, 9, 40, 23, 56, robe)
    rect(img, 12, 34, 20, 55, apron)                  # avental
    rect(img, 12, 34, 20, 35, shade(apron, 0.85))
    rect(img, 15, 42, 18, 45, (200, 170, 60, 255))    # bolsinha de moedas
    rect(img, 7, 28, 9, 44, robe)                     # braço esquerdo
    rect(img, 23, 28, 25, 44, robe)                   # braço direito
    rect(img, 7, 44, 9, 46, skin)
    rect(img, 23, 44, 25, 46, skin)
    rect(img, 11, 57, 15, 63, (80, 55, 40, 255))      # botas
    rect(img, 17, 57, 21, 63, (80, 55, 40, 255))
    ellipse(img, 16, 18, 7, 7.5, skin)                # cabeça
    rect(img, 9, 20, 23, 25, (120, 85, 60, 255))      # barba
    rect(img, 13, 24, 19, 26, (120, 85, 60, 255))
    put(img, 13, 17, OUTLINE)                         # olhos
    put(img, 19, 17, OUTLINE)
    rect(img, 15, 19, 17, 20, shade(skin, 0.85))      # nariz
    rect(img, 5, 10, 27, 12, hat)                     # aba do chapéu
    rect(img, 9, 3, 23, 10, hat)
    rect(img, 9, 8, 23, 9, (220, 190, 80, 255))       # fita
    return outline(img)


def mentor():
    """Mestra de classe de 32x64 (pés na base): manto longo, chapéu pontudo, cajado com cristal."""
    img = canvas(32, 64)
    skin = (240, 205, 170, 255)
    robe = (80, 60, 150, 255)
    trim = (225, 190, 80, 255)
    hair = (220, 225, 235, 255)
    staff = (125, 85, 50, 255)
    rect(img, 26, 14, 27, 63, staff)                  # cajado
    ellipse(img, 26.5, 11, 3, 3.5, (120, 220, 255, 255))
    put(img, 25, 10, (235, 250, 255, 255))
    rect(img, 9, 26, 23, 63, robe)                    # manto
    rect(img, 7, 44, 25, 63, robe)
    rect(img, 15, 26, 17, 63, shade(robe, 1.25))      # faixa central
    rect(img, 7, 61, 25, 62, trim)                    # barra dourada
    rect(img, 9, 26, 23, 27, trim)                    # gola
    rect(img, 5, 29, 8, 42, robe)                     # manga esquerda
    rect(img, 23, 29, 26, 40, robe)                   # manga direita (segura o cajado)
    rect(img, 5, 42, 8, 44, skin)
    rect(img, 24, 40, 26, 42, skin)
    rect(img, 8, 15, 24, 32, hair)                    # cabelo longo
    ellipse(img, 16, 19, 6.5, 7, skin)                # rosto
    put(img, 13, 19, OUTLINE)                         # olhos
    put(img, 19, 19, OUTLINE)
    rect(img, 15, 23, 17, 23, shade(skin, 0.8))       # boca
    rect(img, 4, 12, 28, 13, robe)                    # aba do chapéu
    for i in range(11):                               # copa pontuda, inclinada
        rect(img, 10 + i // 2, 11 - i, 22 - i, 11 - i, robe)
    rect(img, 9, 10, 23, 11, trim)                    # fita
    return outline(img)


if __name__ == '__main__':
    save_png(potion((215, 50, 55, 255)), 'assets/sprites/items/pocao_vermelha.png')
    save_png(potion((240, 140, 40, 255)), 'assets/sprites/items/pocao_laranja.png')
    save_png(potion((60, 110, 230, 255)), 'assets/sprites/items/pocao_azul.png')
    save_png(slime_goo(), 'assets/sprites/items/gosma_de_slime.png')
    save_png(moss_leaf(), 'assets/sprites/items/folha_de_musgo.png')
    save_png(merchant(), 'assets/sprites/npc/mercador.png')
    save_png(mentor(), 'assets/sprites/npc/mestra.png')
