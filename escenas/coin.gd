extends Area2D

# Coleccionable. Al tocarlo: suma puntos, hace "pop", suelta chispas, muestra
# un "+10" flotante y suena. Avisa a Main (recoger_coleccionable) para que
# lleve la cuenta y lo recuerde en los checkpoints.

const Sfx := preload("res://escenas/sfx.gd")

@export var coin_value: int = 10

@onready var sprite: Sprite2D = $Sprite2D

var recogida := false


func _on_body_entered(body: Node2D) -> void:
	if recogida or not (body is CharacterBody2D):
		return
	recogida = true
	set_deferred("monitoring", false)

	var main := get_tree().current_scene
	if main and main.has_method("recoger_coleccionable"):
		main.recoger_coleccionable(self)
	elif main and main.has_method("add_score"):
		main.add_score(coin_value)

	Sfx.tocar("moneda", -6.0)
	_efecto()


func _efecto() -> void:
	var nivel := get_parent()
	# Texto "+10" que sube y se desvanece
	var etiqueta := Label.new()
	etiqueta.text = "+%d" % coin_value
	etiqueta.add_theme_font_size_override("font_size", 8)
	etiqueta.add_theme_color_override("font_color", Color(1.0, 0.92, 0.35))
	etiqueta.add_theme_color_override("font_outline_color", Color.BLACK)
	etiqueta.add_theme_constant_override("outline_size", 2)
	etiqueta.z_index = 10
	etiqueta.position = global_position + Vector2(-10, -18)
	nivel.add_child(etiqueta)
	var tween_texto := etiqueta.create_tween().set_parallel(true)
	tween_texto.tween_property(etiqueta, "position:y", etiqueta.position.y - 22.0, 0.7) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween_texto.tween_property(etiqueta, "modulate:a", 0.0, 0.3).set_delay(0.4)
	tween_texto.chain().tween_callback(etiqueta.queue_free)

	# Chispas
	var chispas := CPUParticles2D.new()
	chispas.one_shot = true
	chispas.emitting = true
	chispas.explosiveness = 1.0
	chispas.amount = 10
	chispas.lifetime = 0.5
	chispas.spread = 180.0
	chispas.gravity = Vector2(0, 120)
	chispas.initial_velocity_min = 40.0
	chispas.initial_velocity_max = 80.0
	chispas.scale_amount_min = 1.0
	chispas.scale_amount_max = 2.0
	chispas.color = Color(1.0, 0.85, 0.3)
	chispas.global_position = global_position
	nivel.add_child(chispas)
	chispas.finished.connect(chispas.queue_free)

	# La moneda crece y desaparece; al terminar se borra el nodo
	var tween := create_tween().set_parallel(true)
	tween.tween_property(sprite, "scale", sprite.scale * 1.8, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(sprite, "modulate:a", 0.0, 0.22)
	tween.chain().tween_callback(queue_free)
