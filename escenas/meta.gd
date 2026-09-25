extends Area2D

# Meta del nivel (las puertas del castillo). Cuando el jugador la toca, la
# puerta se abre, el jugador entra caminando y desaparece. Avisa a Main con dos
# señales: al tocar la puerta (se para el reloj) y al terminar la animación
# (aparece el menú final con las estadísticas).
#
# Main la crea sola sobre las puertas del TileMapLayer, pero también puedes
# arrastrar meta.tscn a cualquier escena para poner una meta a mano.

const Sfx := preload("res://escenas/sfx.gd")

signal nivel_completado
signal animacion_terminada

@export var duracion_animacion: float = 1.2

# Puerta a abrir (opcional): capa de tiles, celdas cerradas y su versión abierta.
var tile_map: TileMapLayer
var celdas_puerta: Array[Vector2i] = []
var tiles_abiertos: Dictionary = {} # Vector2i cerrado -> Vector2i abierto

var terminado := false


func configurar_puerta(mapa: TileMapLayer, celdas: Array[Vector2i], abiertos: Dictionary) -> void:
	tile_map = mapa
	celdas_puerta = celdas
	tiles_abiertos = abiertos
	# El área cubre todo el ancho de la puerta (16 px por celda). Se duplica la
	# forma para no modificar la que comparten las demás metas.
	var shape := $CollisionShape2D.shape.duplicate() as RectangleShape2D
	shape.size.x = 16.0 * celdas.size()
	$CollisionShape2D.shape = shape


func _on_body_entered(body: Node2D) -> void:
	if terminado or not (body is CharacterBody2D):
		return
	terminado = true
	_abrir_puerta()
	nivel_completado.emit()
	await _animar_entrada(body)
	animacion_terminada.emit()


func _abrir_puerta() -> void:
	Sfx.tocar("puerta", -4.0)
	if tile_map == null:
		return
	for celda in celdas_puerta:
		var cerrado := tile_map.get_cell_atlas_coords(celda)
		if tiles_abiertos.has(cerrado):
			tile_map.set_cell(celda, tile_map.get_cell_source_id(celda), tiles_abiertos[cerrado])


func _animar_entrada(player: CharacterBody2D) -> void:
	# Congela el control del jugador mientras dura la animación
	player.set_physics_process(false)
	player.velocity = Vector2.ZERO
	var sprite := player.get_node_or_null("Sprite2D") as Sprite2D
	var camera := player.get_node_or_null("Camera2D") as Camera2D

	var tween := create_tween().set_parallel(true)
	# Camina hasta el centro de la puerta...
	if sprite:
		sprite.flip_h = global_position.x < player.global_position.x
	tween.tween_property(player, "global_position:x", global_position.x, duracion_animacion * 0.5) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	# ...y se encoge y desvanece como si entrara
	if sprite:
		tween.tween_property(sprite, "scale", sprite.scale * 0.2, duracion_animacion) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tween.tween_property(player, "modulate:a", 0.0, duracion_animacion * 0.7) \
		.set_delay(duracion_animacion * 0.3)
	# La cámara se acerca a la puerta
	if camera:
		tween.tween_property(camera, "zoom", camera.zoom * 1.5, duracion_animacion)
	await tween.finished
