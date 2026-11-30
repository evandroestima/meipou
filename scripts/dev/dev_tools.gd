class_name DevTools
extends RefCounted
## Ferramentas de desenvolvimento (TEMPORÁRIAS — não existem na versão final).
##
## - Ao criar um personagem, a tela inicial mostra o toggle "MODO DEV" se available().
## - Num personagem dev (PlayerStats.dev_mode), a tecla `dev_panel` (F1) abre a janela de dev
##   (scripts/ui/dev_window.gd): nível, AP/SP, classe, moedas, itens, invencível...
##
## Para a versão final: pôr ENABLED = false (ou exportar em modo release, que já desliga,
## porque available() exige OS.is_debug_build()). Personagens dev criados antes continuam
## jogáveis, só sem a janela de dev.

const ENABLED := true


## As ferramentas de dev existem nesta build?
static func available() -> bool:
	return ENABLED and OS.is_debug_build()


## O personagem atual é dev e as ferramentas existem?
static func active() -> bool:
	return available() and PlayerStats.dev_mode
