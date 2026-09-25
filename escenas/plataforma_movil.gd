extends AnimatableBody2D

# Plataforma que va y viene entre su posición y posición + desplazamiento.
# El jugador se sube y viaja con ella (sync_to_physics está activado en la
# escena y el movimiento se hace en el paso de física).
#
# En el Inspector:
#   ancho_tiles     cuántos bloques de 16 px mide
#   desplazamiento  hasta dónde se mueve, relativo a donde la colocas
#                   (p. ej. (144, 0) = 9 bloques a la derecha; (0, -96) = 6 hacia arriba)
#   duracion        segundos de ida (la vuelta tarda lo mismo)
#   espera          segundos que se detiene en cada extremo

@export var ancho_tiles: int = 3
@export var desplazamiento: Vector2 = Vector2(144, 0)
@export var duracion: float = 2.0
@export var espera: float = 0.4

@onready var sprite: Sprite2D = $Sprite2D
@onready var forma: CollisionShape2D = $CollisionShape2D

var origen: Vector2


func _ready() -> void:
	origen = position
	var ancho := 16.0 * maxi(ancho_tiles, 1)
	sprite.region_rect = Rect2(0, 0, ancho, 16)
	var shape := forma.shape.duplicate() as RectangleShape2D
	shape.size = Vector2(ancho, 16)
	forma.shape = shape

	var tween := create_tween().set_loops().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tween.tween_property(self, "position", origen + desplazamiento, duracion) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_interval(espera)
	tween.tween_property(self, "position", origen, duracion) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_interval(espera)
