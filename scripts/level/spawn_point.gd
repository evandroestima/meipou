class_name SpawnPoint
extends Marker2D
## Ponto de chegada de viagem sem portal visível (ex.: voltar da Sala da Prova ao lado da
## Mestra). Fica no grupo "portals", então SaveGame.travel_to(cena, NOME_DO_NÓ) chega aqui.
## Origem no chão (pés).


func _ready() -> void:
	add_to_group(Portal.GROUP)
