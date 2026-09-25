extends Area2D

# Trampa de pinchos: si el jugador la toca, pierde. Colócala con la base sobre
# el suelo (mide 16 px de alto y está centrada). El área de daño es un poco
# más pequeña que el dibujo para que rozar el borde no sea injusto.
#
# En el Inspector: ancho_tiles = cuántos bloques de 16 px mide.

@export var ancho_tiles: int = 2

@onready var sprite: Sprite2D = $Sprite2D
@onready var forma: CollisionShape2D = $CollisionShape2D


func _ready() -> void:
	var ancho := 16.0 * maxi(ancho_tiles, 1)
	sprite.region_rect = Rect2(0, 0, ancho, 16)
	var shape := forma.shape.duplicate() as RectangleShape2D
	shape.size = Vector2(ancho - 4.0, 8.0)
	forma.shape = shape


func _on_body_entered(body: Node2D) -> void:
	if not (body is CharacterBody2D):
		return
	var main := get_tree().current_scene
	if main != null and main.has_method("perder"):
		main.perder("¡Pinchos!")
	else:
		get_tree().reload_current_scene()
