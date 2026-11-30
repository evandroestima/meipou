"""Gera a arte PROVISÓRIA (original) de itens, NPCs, monstros, ícones de habilidade e decoração da vila
em assets/sprites/.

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


def hedgehog():
    """Ouriço rosnador 32x24 (pés na base), olhando para a ESQUERDA: corpo marrom, espinhos."""
    img = canvas(32, 24)
    body = (150, 105, 70, 255)
    spine = (95, 70, 55, 255)
    belly = (225, 195, 150, 255)
    for i in range(9):                                # espinhos em leque nas costas
        x = 9 + i * 2.2
        h = 6 + (3 if i % 2 == 0 else 0)
        for k in range(h):
            put(img, int(x + k * 0.35), 9 - k + 3, spine)
            put(img, int(x + k * 0.35) + 1, 9 - k + 3, spine)
    ellipse(img, 17, 15, 11, 6.5, body)               # corpo
    ellipse(img, 8, 17, 5, 4, belly)                  # focinho/barriga
    put(img, 3, 17, OUTLINE)                          # nariz
    put(img, 4, 17, OUTLINE)
    rect(img, 7, 14, 8, 15, (240, 60, 50, 255))       # olho bravo
    rect(img, 6, 13, 9, 13, OUTLINE)                  # sobrancelha
    rect(img, 10, 21, 12, 23, (90, 60, 40, 255))      # patas
    rect(img, 21, 21, 23, 23, (90, 60, 40, 255))
    return outline(img)


def golem():
    """Golem de musgo 64x72 (pés na base), olhando para a ESQUERDA: pedra cinza coberta de musgo."""
    img = canvas(64, 72)
    stone = (125, 125, 135, 255)
    dark = (90, 90, 100, 255)
    moss = (80, 150, 70, 255)
    moss_light = (120, 190, 90, 255)
    rect(img, 14, 58, 26, 71, dark)                   # pernas
    rect(img, 36, 58, 48, 71, dark)
    rect(img, 12, 68, 28, 71, stone)
    rect(img, 34, 68, 50, 71, stone)
    ellipse(img, 31, 40, 22, 20, stone)               # tronco
    ellipse(img, 31, 46, 16, 10, dark)
    ellipse(img, 27, 17, 13, 11, stone)               # cabeça
    rect(img, 2, 30, 11, 56, stone)                   # braço da frente (esquerda)
    rect(img, 0, 52, 12, 60, dark)                    # punho
    rect(img, 51, 30, 59, 52, dark)                   # braço de trás
    rect(img, 50, 50, 61, 57, stone)
    ellipse(img, 27, 9, 14, 5, moss)                  # musgo no topo
    ellipse(img, 31, 24, 20, 5, moss)                 # ombros
    ellipse(img, 22, 7, 5, 2, moss_light)
    ellipse(img, 6, 32, 6, 3, moss)
    ellipse(img, 44, 38, 4, 3, moss_light)
    ellipse(img, 20, 48, 3, 2, moss)
    rect(img, 17, 15, 21, 18, (255, 220, 90, 255))    # olhos brilhando
    rect(img, 27, 15, 31, 18, (255, 220, 90, 255))
    rect(img, 18, 16, 19, 17, (255, 255, 220, 255))
    rect(img, 28, 16, 29, 17, (255, 255, 220, 255))
    rect(img, 19, 22, 30, 23, dark)                   # boca
    for x, y in ((38, 32), (24, 40), (40, 50), (9, 44)):  # rachaduras
        put(img, x, y, dark); put(img, x + 1, y + 1, dark); put(img, x + 2, y + 1, dark)
    return outline(img)


def rock():
    """Pedra arremessada 16x16."""
    img = canvas(16, 16)
    ellipse(img, 7.5, 8, 6, 5.5, (130, 125, 120, 255))
    ellipse(img, 6, 6, 2.5, 2, (170, 165, 160, 255))
    ellipse(img, 10, 11, 2, 1.5, (80, 150, 70, 255))
    return outline(img)


def spine_item():
    """Espinho de ouriço 32x32 (item Etc)."""
    img = canvas(32, 32)
    for i in range(20):
        w = max(0.6, 2.6 * (1 - i / 20))
        ellipse(img, 7 + i * 0.9, 25 - i * 0.9, w, w, (110, 80, 60, 255))
    for i in range(14):
        put(img, int(8 + i * 0.9), int(23 - i * 0.9), (170, 130, 95, 255))
    rect(img, 22, 7, 23, 8, (235, 225, 210, 255))
    return outline(img)


def moss_core():
    """Núcleo de musgo 32x32 (item Etc do Golem): pedra verde brilhante."""
    img = canvas(32, 32)
    ellipse(img, 16, 17, 10, 10, (60, 120, 70, 255))
    ellipse(img, 16, 17, 7, 7, (110, 200, 110, 255))
    ellipse(img, 16, 17, 3.5, 3.5, (210, 255, 190, 255))
    ellipse(img, 12, 12, 2, 2, (240, 255, 235, 255))
    for x, y in ((6, 10), (26, 22), (24, 8), (8, 25)):
        put(img, x, y, (150, 230, 140, 255))
    return outline(img)


def house(wall, roof):
    """Casa 112x96 (base no chão): parede, telhado, porta, janelas, chaminé."""
    img = canvas(112, 96)
    rect(img, 82, 6, 91, 30, (120, 90, 80, 255))      # chaminé
    rect(img, 10, 44, 101, 95, wall)                  # parede
    for y in range(48, 95, 6):                        # tábuas
        rect(img, 10, y, 101, y, shade(wall, 0.9))
    for i in range(40):                               # telhado triangular
        x0, x1 = 56 - i * 1.45 - 2, 56 + i * 1.45 + 2
        rect(img, int(x0), 8 + i, int(x1), 8 + i, roof if i % 5 else shade(roof, 0.85))
    rect(img, 2, 46, 109, 48, shade(roof, 0.7))       # beiral
    rect(img, 46, 64, 65, 95, (110, 75, 50, 255))     # porta
    rect(img, 47, 65, 64, 66, (140, 100, 65, 255))
    put(img, 60, 80, (230, 200, 90, 255))             # maçaneta
    for wx in (20, 76):                               # janelas
        rect(img, wx, 58, wx + 15, 73, (90, 60, 45, 255))
        rect(img, wx + 2, 60, wx + 13, 71, (170, 215, 240, 255))
        rect(img, wx + 7, 60, wx + 8, 71, (90, 60, 45, 255))
        rect(img, wx + 2, 65, wx + 13, 66, (90, 60, 45, 255))
        rect(img, wx + 3, 61, wx + 5, 63, (235, 250, 255, 255))
    return outline(img)


def well():
    """Poço 48x48."""
    img = canvas(48, 48)
    stone = (140, 140, 150, 255)
    rect(img, 6, 30, 41, 47, stone)
    for y in (34, 40, 46):
        rect(img, 6, y, 41, y, shade(stone, 0.8))
    rect(img, 4, 28, 43, 31, shade(stone, 1.15))
    rect(img, 8, 8, 10, 29, (110, 80, 55, 255))       # colunas
    rect(img, 37, 8, 39, 29, (110, 80, 55, 255))
    for i in range(8):                                # telhadinho
        rect(img, 4 + i, 8 - i, 43 - i, 8 - i, (170, 70, 60, 255))
    rect(img, 22, 10, 25, 20, (140, 110, 70, 255))    # balde
    rect(img, 23, 9, 24, 9, OUTLINE)
    return outline(img)


def lamp():
    """Poste de luz 16x64."""
    img = canvas(16, 64)
    rect(img, 7, 14, 8, 63, (60, 60, 70, 255))
    rect(img, 4, 60, 11, 63, (60, 60, 70, 255))
    rect(img, 3, 4, 12, 14, (60, 60, 70, 255))
    rect(img, 5, 6, 10, 12, (255, 230, 140, 255))
    rect(img, 6, 7, 7, 9, (255, 250, 220, 255))
    rect(img, 5, 2, 10, 3, (60, 60, 70, 255))
    return outline(img)


def guard():
    """Guarda da vila 32x64: elmo, armadura, lança."""
    img = canvas(32, 64)
    skin = (235, 195, 160, 255)
    steel = (170, 175, 190, 255)
    cloth = (60, 90, 160, 255)
    rect(img, 26, 6, 27, 63, (120, 90, 60, 255))      # lança
    for i in range(4):
        rect(img, 25 - i // 2, 2 + i, 28 + i // 2, 2 + i, (210, 215, 225, 255))
    rect(img, 9, 26, 23, 50, steel)                   # armadura
    rect(img, 9, 40, 23, 56, cloth)                   # saia/tabardo
    rect(img, 14, 28, 18, 54, shade(cloth, 1.2))
    rect(img, 6, 27, 9, 42, steel)                    # braços
    rect(img, 23, 27, 26, 40, steel)
    rect(img, 6, 42, 9, 44, skin)
    rect(img, 24, 39, 26, 41, skin)
    rect(img, 10, 56, 14, 63, (70, 60, 60, 255))      # botas
    rect(img, 18, 56, 22, 63, (70, 60, 60, 255))
    ellipse(img, 16, 18, 6.5, 7, skin)                # rosto
    put(img, 13, 18, OUTLINE)
    put(img, 19, 18, OUTLINE)
    rect(img, 14, 22, 18, 22, (150, 90, 70, 255))     # bigode
    rect(img, 8, 8, 24, 14, steel)                    # elmo
    rect(img, 9, 6, 23, 8, shade(steel, 1.15))
    rect(img, 15, 2, 17, 6, (200, 60, 60, 255))       # pluma
    return outline(img)


def herbalist():
    """Herborista 32x64: vestido verde, avental, cesta de folhas, cabelo ruivo."""
    img = canvas(32, 64)
    skin = (240, 205, 170, 255)
    dress = (70, 140, 90, 255)
    hair = (190, 95, 55, 255)
    rect(img, 9, 26, 23, 63, dress)                   # vestido
    rect(img, 7, 46, 25, 63, dress)
    rect(img, 12, 34, 20, 58, (235, 230, 210, 255))   # avental
    rect(img, 6, 28, 9, 42, dress)                    # braços
    rect(img, 23, 28, 26, 40, dress)
    rect(img, 6, 42, 9, 44, skin)
    rect(img, 23, 40, 30, 48, (170, 120, 70, 255))    # cesta
    rect(img, 24, 38, 29, 40, (90, 170, 80, 255))
    put(img, 26, 37, (120, 200, 100, 255))
    rect(img, 8, 12, 24, 30, hair)                    # cabelo
    ellipse(img, 16, 19, 6.5, 7, skin)
    put(img, 13, 19, OUTLINE)
    put(img, 19, 19, OUTLINE)
    rect(img, 15, 23, 17, 23, (200, 110, 110, 255))
    rect(img, 9, 11, 23, 13, hair)
    rect(img, 20, 10, 22, 12, (240, 220, 90, 255))    # flor no cabelo
    return outline(img)


def icon_frame(inner, edge=(40, 25, 60, 255), bg=(60, 40, 90, 255)):
    """Moldura de ícone de habilidade 32x32 (fundo escuro: roxo arcano, vermelho fogo, azul gelo)."""
    img = canvas(32, 32)
    rect(img, 0, 0, 31, 31, edge)
    rect(img, 1, 1, 30, 30, bg)
    inner(img)
    return img


def icon_orb():
    def draw(img):
        ellipse(img, 16, 16, 10, 10, (130, 70, 200, 255))
        ellipse(img, 16, 16, 7, 7, (190, 130, 250, 255))
        ellipse(img, 13, 13, 3, 3, (245, 225, 255, 255))
        for x, y in ((5, 6), (26, 9), (24, 26), (6, 24)):
            put(img, x, y, (230, 200, 255, 255))
    return icon_frame(draw)


def icon_starfall():
    def draw(img):
        for sx, sy in ((10, 9), (21, 14), (14, 22)):
            for i in range(7):                        # rastro
                put(img, sx - 2 - i, sy - 2 - i * 2 // 2, (170, 120, 240, 255))
            rect(img, sx - 1, sy - 3, sx + 1, sy + 3, (255, 235, 140, 255))
            rect(img, sx - 3, sy - 1, sx + 3, sy + 1, (255, 235, 140, 255))
        rect(img, 3, 28, 28, 29, (150, 110, 220, 255))
    return icon_frame(draw)


def icon_focus():
    def draw(img):
        for r, c in ((12, (120, 80, 200, 255)), (9, (160, 110, 235, 255))):
            for k in range(64):
                import math
                a = k / 64 * 6.283
                put(img, int(16 + math.cos(a) * r), int(16 + math.sin(a) * r * 0.8), c)
        ellipse(img, 16, 16, 5, 3.5, (240, 230, 255, 255))
        ellipse(img, 16, 16, 2, 2.5, (90, 40, 150, 255))
    return icon_frame(draw)


def icon_mastery():
    def draw(img):
        rect(img, 7, 8, 24, 25, (120, 70, 50, 255))   # livro
        rect(img, 9, 9, 23, 24, (235, 225, 200, 255))
        rect(img, 15, 9, 16, 24, (120, 70, 50, 255))
        for y in (12, 15, 18, 21):
            rect(img, 10, y, 13, y, (150, 110, 220, 255))
            rect(img, 18, y, 21, y, (150, 110, 220, 255))
        rect(img, 22, 4, 24, 10, (255, 220, 110, 255))  # brilho
        rect(img, 20, 6, 26, 8, (255, 220, 110, 255))
    return icon_frame(draw)


def echo():
    """Eco Arcano 32x40 (base no chão): espírito roxo flutuando, olhos brilhando."""
    img = canvas(32, 40)
    body = (140, 90, 220, 255)
    ellipse(img, 16, 16, 11, 12, body)
    for i in range(5):                                # cauda ondulada
        ellipse(img, 10 + i * 3, 27 + (i % 2), 3, 4, body)
    ellipse(img, 16, 13, 7, 7, (180, 140, 245, 255))
    rect(img, 11, 13, 13, 16, (255, 250, 200, 255))   # olhos
    rect(img, 19, 13, 21, 16, (255, 250, 200, 255))
    ellipse(img, 16, 36, 9, 2, (90, 60, 140, 255))    # sombra
    for x, y in ((4, 6), (28, 10), (27, 24), (3, 22)):
        put(img, x, y, (230, 210, 255, 255))
    return outline(img)


def echo_fragment():
    """Fragmento de Eco 32x32 (item de missão): cristal roxo."""
    img = canvas(32, 32)
    for i in range(16):
        w = 7 - abs(i - 8) * 0.7
        rect(img, int(16 - w), 6 + i, int(16 + w), 6 + i, (150, 100, 230, 255))
    for i in range(10):
        rect(img, 14, 9 + i, 15, 9 + i, (215, 190, 255, 255))
    put(img, 13, 10, (255, 255, 255, 255))
    rect(img, 8, 24, 24, 25, (90, 60, 140, 255))
    return outline(img)


FIRE_BG = ((60, 20, 15, 255), (95, 35, 25, 255))
ICE_BG = ((15, 35, 60, 255), (30, 60, 95, 255))


def fire_icon(draw):
    return icon_frame(draw, *FIRE_BG)


def ice_icon(draw):
    return icon_frame(draw, *ICE_BG)


def flame(img, cx, base, h, w):
    """Chama: três camadas (vermelho, laranja, amarelo) afinando para cima."""
    for k, c in ((1.0, (210, 50, 30, 255)), (0.7, (250, 140, 40, 255)), (0.4, (255, 230, 120, 255))):
        hh, ww = h * k, w * k
        for i in range(int(hh)):
            half = ww * (1 - i / hh) ** 0.7
            rect(img, int(cx - half), base - i, int(cx + half), base - i, c)


def icon_eruption():
    def draw(img):
        rect(img, 3, 27, 28, 29, (120, 45, 30, 255))
        flame(img, 16, 27, 24, 7)
        flame(img, 8, 27, 13, 4)
        flame(img, 24, 27, 15, 4)
    return fire_icon(draw)


def icon_meteor():
    def draw(img):
        for i in range(12):                          # rastro
            ellipse(img, 8 + i, 6 + i, 4 - i * 0.25, 4 - i * 0.25, (250, 140, 40, 255))
        ellipse(img, 21, 19, 7, 7, (240, 110, 40, 255))
        ellipse(img, 21, 19, 5, 5, (110, 60, 45, 255))
        rect(img, 19, 17, 20, 18, (255, 230, 120, 255))
        rect(img, 4, 28, 27, 29, (120, 45, 30, 255))
    return fire_icon(draw)


def icon_fury():
    def draw(img):
        flame(img, 16, 29, 26, 11)
        rect(img, 11, 14, 13, 16, (60, 10, 10, 255))     # olhos bravos
        rect(img, 19, 14, 21, 16, (60, 10, 10, 255))
        rect(img, 10, 12, 13, 12, (60, 10, 10, 255))
        rect(img, 19, 12, 22, 12, (60, 10, 10, 255))
    return fire_icon(draw)


def book(img, page_mark):
    rect(img, 7, 8, 24, 25, (120, 70, 50, 255))
    rect(img, 9, 9, 23, 24, (235, 225, 200, 255))
    rect(img, 15, 9, 16, 24, (120, 70, 50, 255))
    for y in (12, 15, 18, 21):
        rect(img, 10, y, 13, y, page_mark)
        rect(img, 18, y, 21, y, page_mark)


def icon_fire_mastery():
    def draw(img):
        book(img, (220, 90, 40, 255))
        flame(img, 24, 11, 9, 3)
    return fire_icon(draw)


def shard(img, x0, y0, n, c, light):
    for i in range(n):
        rect(img, x0 + i, y0 - i // 2 - 1, x0 + i, y0 + 1 - i // 4, c)
    for i in range(n - 2):
        put(img, x0 + i, y0 - i // 2, light)


def icon_ice_shard():
    def draw(img):
        shard(img, 4, 22, 22, (130, 200, 245, 255), (235, 250, 255, 255))
        shard(img, 8, 28, 14, (90, 160, 225, 255), (220, 240, 255, 255))
        for x, y in ((26, 6), (24, 12), (28, 16)):
            put(img, x, y, (235, 250, 255, 255))
    return ice_icon(draw)


def snowflake(img, cx, cy, r, c):
    for i in range(-r, r + 1):
        put(img, cx + i, cy, c)
        put(img, cx, cy + i, c)
        put(img, cx + i, cy + i, c)
        put(img, cx + i, cy - i, c)


def icon_blizzard():
    def draw(img):
        snowflake(img, 10, 10, 4, (235, 250, 255, 255))
        snowflake(img, 22, 15, 5, (200, 235, 255, 255))
        snowflake(img, 12, 23, 3, (235, 250, 255, 255))
        for x, y in ((25, 5), (5, 18), (26, 26), (18, 7)):
            put(img, x, y, (235, 250, 255, 255))
        rect(img, 3, 28, 28, 29, (200, 230, 250, 255))
    return ice_icon(draw)


def icon_ice_armor():
    def draw(img):
        for y in range(5, 27):                        # escudo
            half = 10 if y < 16 else int(10 - (y - 16) * 0.9)
            rect(img, 16 - half, y, 16 + half, y, (110, 180, 235, 255))
        for y in range(8, 23):
            half = 7 if y < 16 else int(7 - (y - 16) * 0.9)
            rect(img, 16 - half, y, 16 + half, y, (175, 220, 250, 255))
        snowflake(img, 16, 14, 3, (255, 255, 255, 255))
    return ice_icon(draw)


def icon_ice_mastery():
    def draw(img):
        book(img, (90, 160, 225, 255))
        snowflake(img, 24, 7, 3, (235, 250, 255, 255))
    return ice_icon(draw)


def spirit(body, light, eyes, shadow, sparkle):
    """Espírito 32x40 (base no chão), como o Eco Arcano, em outras cores."""
    img = canvas(32, 40)
    ellipse(img, 16, 16, 11, 12, body)
    for i in range(5):
        ellipse(img, 10 + i * 3, 27 + (i % 2), 3, 4, body)
    ellipse(img, 16, 13, 7, 7, light)
    rect(img, 11, 13, 13, 16, eyes)
    rect(img, 19, 13, 21, 16, eyes)
    ellipse(img, 16, 36, 9, 2, shadow)
    for x, y in ((4, 6), (28, 10), (27, 24), (3, 22)):
        put(img, x, y, sparkle)
    return img


def ember_spirit():
    img = spirit((220, 80, 35, 255), (250, 160, 60, 255), (255, 245, 170, 255), (120, 40, 25, 255), (255, 220, 120, 255))
    flame(img, 16, 6, 6, 3)                           # chama no topo
    return outline(img)


def frost_spirit():
    img = spirit((90, 160, 225, 255), (170, 215, 250, 255), (240, 250, 255, 255), (50, 90, 140, 255), (235, 250, 255, 255))
    for x in (9, 16, 23):                             # cristais no topo
        rect(img, x, 2, x, 5, (225, 245, 255, 255))
    return outline(img)


def ember_item():
    """Brasa Eterna 32x32 (item de missão)."""
    img = canvas(32, 32)
    ellipse(img, 16, 21, 8, 5, (90, 45, 35, 255))
    ellipse(img, 16, 20, 6, 3, (220, 80, 35, 255))
    ellipse(img, 15, 19, 3, 2, (255, 200, 90, 255))
    flame(img, 16, 17, 11, 4)
    return outline(img)


def frost_crystal():
    """Cristal de Geada 32x32 (item de missão)."""
    img = canvas(32, 32)
    for i in range(16):
        w = 7 - abs(i - 8) * 0.7
        rect(img, int(16 - w), 6 + i, int(16 + w), 6 + i, (110, 180, 235, 255))
    for i in range(10):
        rect(img, 14, 9 + i, 15, 9 + i, (225, 245, 255, 255))
    put(img, 13, 10, (255, 255, 255, 255))
    rect(img, 8, 24, 24, 25, (60, 100, 150, 255))
    return outline(img)


if __name__ == '__main__':
    save_png(potion((215, 50, 55, 255)), 'assets/sprites/items/pocao_vermelha.png')
    save_png(potion((240, 140, 40, 255)), 'assets/sprites/items/pocao_laranja.png')
    save_png(potion((60, 110, 230, 255)), 'assets/sprites/items/pocao_azul.png')
    save_png(slime_goo(), 'assets/sprites/items/gosma_de_slime.png')
    save_png(moss_leaf(), 'assets/sprites/items/folha_de_musgo.png')
    save_png(merchant(), 'assets/sprites/npc/mercador.png')
    save_png(mentor(), 'assets/sprites/npc/mestra.png')
    save_png(hedgehog(), 'assets/sprites/monsters/ourico.png')
    save_png(golem(), 'assets/sprites/monsters/golem.png')
    save_png(rock(), 'assets/sprites/monsters/pedra.png')
    save_png(spine_item(), 'assets/sprites/items/espinho_de_ourico.png')
    save_png(moss_core(), 'assets/sprites/items/nucleo_de_musgo.png')
    save_png(house((225, 200, 160, 255), (60, 110, 170, 255)), 'assets/sprites/decor/casa_azul.png')
    save_png(house((235, 225, 200, 255), (180, 70, 60, 255)), 'assets/sprites/decor/casa_vermelha.png')
    save_png(well(), 'assets/sprites/decor/poco.png')
    save_png(lamp(), 'assets/sprites/decor/poste.png')
    save_png(guard(), 'assets/sprites/npc/guarda.png')
    save_png(herbalist(), 'assets/sprites/npc/herborista.png')
    save_png(icon_orb(), 'assets/sprites/skills/orbe_arcano.png')
    save_png(icon_starfall(), 'assets/sprites/skills/chuva_de_estrelas.png')
    save_png(icon_focus(), 'assets/sprites/skills/foco_arcano.png')
    save_png(icon_mastery(), 'assets/sprites/skills/maestria_arcana.png')
    save_png(echo(), 'assets/sprites/monsters/eco_arcano.png')
    save_png(echo_fragment(), 'assets/sprites/items/fragmento_de_eco.png')
    save_png(icon_eruption(), 'assets/sprites/skills/erupcao.png')
    save_png(icon_meteor(), 'assets/sprites/skills/meteoro.png')
    save_png(icon_fury(), 'assets/sprites/skills/furia_ignea.png')
    save_png(icon_fire_mastery(), 'assets/sprites/skills/maestria_do_fogo.png')
    save_png(icon_ice_shard(), 'assets/sprites/skills/estilhaco_glacial.png')
    save_png(icon_blizzard(), 'assets/sprites/skills/nevasca.png')
    save_png(icon_ice_armor(), 'assets/sprites/skills/armadura_de_gelo.png')
    save_png(icon_ice_mastery(), 'assets/sprites/skills/maestria_do_gelo.png')
    save_png(ember_spirit(), 'assets/sprites/monsters/espirito_de_brasa.png')
    save_png(frost_spirit(), 'assets/sprites/monsters/espirito_de_geada.png')
    save_png(ember_item(), 'assets/sprites/items/brasa_eterna.png')
    save_png(frost_crystal(), 'assets/sprites/items/cristal_de_geada.png')
