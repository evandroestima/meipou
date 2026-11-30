class_name PhysicsLayers
extends RefCounted
## Bits das camadas de colisão 2D (nomes em Project Settings > Layer Names > 2D Physics).

const WORLD := 1      # camada 1: plataformas, chão, paredes
const PLAYER := 2     # camada 2: corpo do jogador
const MONSTERS := 4   # camada 3: corpos dos monstros
const PLATFORMS := 8  # camada 4: plataformas one-way de tiles (drop-through desliga este bit)
const INTERACT := 16  # camada 5: áreas clicáveis (NPCs); ninguém colide com ela
## O que fica em pé no cenário: chão/paredes + plataformas de tiles.
const STANDABLE := WORLD | PLATFORMS
