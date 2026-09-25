extends Area2D

# Checkpoint: una antorcha apagada que se enciende al pasar. Si el jugador
# muere después, vuelve a aparecer aquí con los puntos y coleccionables que
# llevaba (de eso se encarga Main.activar_checkpoint).
# Colócalo con la base sobre el suelo (el sprite mide 16 px y está centrado).

const Sfx := preload("res://escenas/sfx.gd")
const TEXTURA_APAGADA := preload("res://kenney_tiny-dungeon/Tiles/tile_0125.png")
const TEXTURA_ENCENDIDA := preload("res://kenney_tiny-dungeon/Tiles/tile_0127.png")

@onready var sprite: Sprite2D = $Sprite2D

var activo := false
var luz: PointLight2D


func _on_body_entered(body: Node2D) -> void:
	if activo or not (body is CharacterBody2D):
		return
	activar(true)
	var main := get_tree().current_scene
	if main and main.has_method("activar_checkpoint"):
		main.activar_checkpoint(self)


# con_efecto = false cuando Main lo restaura al reaparecer (sin sonido ni salto)
func activar(con_efecto: bool) -> void:
	activo = true
	sprite.texture = TEXTURA_ENCENDIDA
	_encender_luz()
	if not con_efecto:
		return
	Sfx.tocar("checkpoint", -4.0)
	# Pop de la antorcha
	sprite.scale = Vector2(1.4, 1.4)
	create_tween().tween_property(sprite, "scale", Vector2.ONE, 0.35) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	# Chispas hacia arriba
	var chispas := CPUParticles2D.new()
	chispas.one_shot = true
	chispas.emitting = true
	chispas.explosiveness = 0.9
	chispas.amount = 14
	chispas.lifetime = 0.6
	chispas.direction = Vector2(0, -1)
	chispas.spread = 40.0
	chispas.gravity = Vector2(0, -40)
	chispas.initial_velocity_min = 30.0
	chispas.initial_velocity_max = 70.0
	chispas.scale_amount_min = 1.0
	chispas.scale_amount_max = 2.0
	chispas.color = Color(1.0, 0.6, 0.2)
	chispas.position = Vector2(0, -6)
	add_child(chispas)
	chispas.finished.connect(chispas.queue_free)


func _encender_luz() -> void:
	if luz:
		return
	# Un brillo suave alrededor de la antorcha (sin textura de luz, un círculo)
	luz = PointLight2D.new()
	luz.texture = _textura_luz()
	luz.color = Color(1.0, 0.7, 0.35)
	luz.energy = 0.0
	luz.texture_scale = 1.4
	luz.position = Vector2(0, -6)
	add_child(luz)
	var tween := create_tween().set_loops()
	tween.tween_property(luz, "energy", 0.9, 0.9).set_trans(Tween.TRANS_SINE)
	tween.tween_property(luz, "energy", 0.6, 0.9).set_trans(Tween.TRANS_SINE)


static var _textura_luz_cache: Texture2D

static func _textura_luz() -> Texture2D:
	if _textura_luz_cache == null:
		var gradiente := Gradient.new()
		gradiente.set_color(0, Color(1, 1, 1, 1))
		gradiente.set_color(1, Color(1, 1, 1, 0))
		var textura := GradientTexture2D.new()
		textura.gradient = gradiente
		textura.fill = GradientTexture2D.FILL_RADIAL
		textura.fill_from = Vector2(0.5, 0.5)
		textura.fill_to = Vector2(0.5, 0.0)
		textura.width = 64
		textura.height = 64
		_textura_luz_cache = textura
	return _textura_luz_cache
