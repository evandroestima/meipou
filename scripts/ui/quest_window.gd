extends GameWindow
## Diário de missões (ação `quest_window`, padrão L): as missões em andamento com os
## objetivos e o progresso (verde = cumprido), "PRONTA" quando dá para entregar, e quantas já
## foram concluídas. Só leitura (aceitar e entregar é com os NPCs).
## Chame bind(player) uma vez.

const MARGIN := 8
const TOP := 20
const LINE_H := 8


func bind(_player: Player) -> void:
	Quests.quests_changed.connect(queue_redraw)


func _draw_extra() -> void:
	var y := TOP
	var active := Quests.active_quests()
	if active.is_empty():
		PixelFont.draw_text(self, Vector2(MARGIN, y), "NENHUMA MISSAO EM ANDAMENTO", DIM, 1, OUTLINE)
		y += LINE_H
		PixelFont.draw_text(self, Vector2(MARGIN, y), "FALE COM QUEM TEM ! NA CABECA", DIM, 1, OUTLINE)
	for quest in active:
		if y > window_size.y - 30:
			PixelFont.draw_text(self, Vector2(MARGIN, y), "...", DIM, 1, OUTLINE)
			break
		var ready := Quests.status(quest) == Quests.Status.READY
		PixelFont.draw_text(self, Vector2(MARGIN, y), quest.title.to_upper(), HEAL if ready else TITLE, 1, OUTLINE)
		if ready:
			_draw_right("PRONTA", Vector2(window_size.x - MARGIN, y), HEAL)
		y += LINE_H + 1
		for line: Array in Quests.objective_lines(quest):
			PixelFont.draw_text(self, Vector2(MARGIN + 6, y), line[0], HEAL if line[1] else TEXT, 1, OUTLINE)
			y += LINE_H
		y += 5
	PixelFont.draw_text(self, Vector2(MARGIN, window_size.y - 20), "CONCLUIDAS: %d" % Quests.done_count(), DIM, 1, OUTLINE)
