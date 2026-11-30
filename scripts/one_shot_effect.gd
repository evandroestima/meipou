extends AnimatedSprite2D
## Efeito visual que toca a animação uma vez e se remove (impactos, explosões...).
## A animação usada é a do `autoplay` da cena e não deve ter loop.


func _ready() -> void:
	animation_finished.connect(queue_free)
	if not is_playing():
		play()
