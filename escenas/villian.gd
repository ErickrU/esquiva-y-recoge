extends Area2D

# Villano. Tres tipos (elige en el Inspector):
#   PATRULLA    camina de un lado a otro sin salirse de su bloque.
#   PERSEGUIDOR igual, pero si el jugador está cerca y a su altura corre hacia él.
#   VOLADOR     flota en el aire subiendo y bajando; no le importan los bordes.
# Todos mueren si el jugador les cae encima (y el jugador rebota). Si el
# jugador los toca de lado, pierde.

const Sfx := preload("res://escenas/sfx.gd")

enum Tipo { PATRULLA, PERSEGUIDOR, VOLADOR }

# Sprites según el tipo (el de PATRULLA es el que trae la escena: el mago)
const TEXTURAS := {
	Tipo.PERSEGUIDOR: preload("res://kenney_tiny-dungeon/Tiles/tile_0110.png"),
	Tipo.VOLADOR: preload("res://kenney_tiny-dungeon/Tiles/tile_0108.png"),
}

@export var tipo: Tipo = Tipo.PATRULLA
@export var speed: float = 60.0
@export var move_distance: float = 80.0 # Distancia máxima en píxeles hacia cada lado
# Perseguidor: a qué distancia ve al jugador y cuánto acelera al perseguirlo
@export var rango_persecucion: float = 110.0
@export var factor_persecucion: float = 1.8
# Volador: cuánto sube y baja y a qué velocidad
@export var amplitud_vuelo: float = 12.0
@export var frecuencia_vuelo: float = 0.8

# Medidas del sprite (16x16 centrado) para colocar los rayos
const HALF_WIDTH := 8.0
const WALL_RAY_LENGTH := 12.0  # Un poco más que medio ancho: avisa antes de tocar la pared
const FLOOR_RAY_LENGTH := 14.0 # Desde el centro hasta un poco por debajo de los pies

@onready var sprite: Sprite2D = $Sprite2D

var start_x: float
var start_y: float
var direction: int = 1 # 1 = Derecha, -1 = Izquierda
var muerto := false
var persiguiendo := false
var tiempo := 0.0

# Rayos para no salirse del bloque: uno mira hacia adelante (paredes), otro
# hacia abajo (¿estoy pisando algo?) y otro hacia abajo pero delante de los
# pies (¿se acaba el piso?). Se crean en código, así la escena no cambia.
var wall_ray: RayCast2D
var floor_ray: RayCast2D
var edge_ray: RayCast2D


func _ready() -> void:
	# Guarda la posición inicial para calcular la ruta de patrulla
	start_x = global_position.x
	start_y = global_position.y
	if TEXTURAS.has(tipo):
		sprite.texture = TEXTURAS[tipo]
	wall_ray = _create_ray(Vector2.ZERO, Vector2(WALL_RAY_LENGTH, 0))
	floor_ray = _create_ray(Vector2.ZERO, Vector2(0, FLOOR_RAY_LENGTH))
	edge_ray = _create_ray(Vector2(HALF_WIDTH, 0), Vector2(0, FLOOR_RAY_LENGTH))


func _physics_process(delta: float) -> void:
	if muerto:
		return
	tiempo += delta

	var velocidad := speed
	var jugador := _jugador_a_la_vista() if tipo == Tipo.PERSEGUIDOR else null
	persiguiendo = jugador != null
	if persiguiendo:
		var hacia := signf(jugador.global_position.x - global_position.x)
		if hacia != 0.0:
			direction = int(hacia)
		velocidad *= factor_persecucion

	# Mueve al enemigo horizontalmente
	position.x += velocidad * direction * delta
	if tipo == Tipo.VOLADOR:
		position.y = start_y + sin(tiempo * frecuencia_vuelo * TAU) * amplitud_vuelo

	# Se da la vuelta al llegar al límite de la patrulla, si hay una pared
	# delante o si el piso se acaba (borde del bloque). Persiguiendo no hay
	# límite de patrulla, pero tampoco se tira por el borde: se queda esperando.
	var reached_limit := not persiguiendo and ( \
		(direction == 1 and position.x >= start_x + move_distance) \
		or (direction == -1 and position.x <= start_x - move_distance))
	var bloqueado := _wall_ahead() or (tipo != Tipo.VOLADOR and _edge_ahead())
	if bloqueado and persiguiendo:
		position.x -= velocidad * direction * delta
	elif reached_limit or bloqueado:
		_turn_around()

	sprite.flip_h = direction < 0 # Mira hacia donde camina
	sprite.modulate = Color(1.0, 0.75, 0.75) if persiguiendo else Color.WHITE


func _turn_around() -> void:
	direction *= -1


func _jugador_a_la_vista() -> Node2D:
	var jugador := get_tree().get_first_node_in_group("jugador") as Node2D
	if jugador == null or not jugador.is_physics_processing():
		return null
	var diferencia := jugador.global_position - global_position
	if absf(diferencia.x) > rango_persecucion or absf(diferencia.y) > 24.0:
		return null
	return jugador


func _wall_ahead() -> bool:
	wall_ray.target_position.x = direction * WALL_RAY_LENGTH
	wall_ray.force_raycast_update()
	# El jugador no cuenta como pared (si lo toca, reinicia igual)
	return wall_ray.is_colliding() and not (wall_ray.get_collider() is CharacterBody2D)


func _edge_ahead() -> bool:
	floor_ray.force_raycast_update()
	if not floor_ray.is_colliding():
		return false # Está en el aire: no hay borde que respetar
	edge_ray.position.x = direction * HALF_WIDTH
	edge_ray.force_raycast_update()
	return not edge_ray.is_colliding()


func _create_ray(from: Vector2, to: Vector2) -> RayCast2D:
	var ray := RayCast2D.new()
	ray.position = from
	ray.target_position = to
	add_child(ray)
	return ray


# Choque con el jugador: desde arriba muere el villano, de lado pierde el jugador
func _on_body_entered(body: Node2D) -> void:
	if muerto or not (body is CharacterBody2D):
		return
	var jugador := body as CharacterBody2D
	# Cayendo de verdad y con el centro claramente por encima del villano
	# (caminando a su lado los centros quedan casi a la misma altura)
	var desde_arriba := jugador.velocity.y > 30.0 and jugador.global_position.y < global_position.y - 6.0
	if desde_arriba:
		morir(jugador)
		return
	print("¡El enemigo atrapó al jugador! Reiniciando nivel...")
	var main := get_tree().current_scene
	if main != null and main.has_method("perder"):
		# Main cuenta la muerte, muestra la pantalla y reinicia el nivel
		main.perder("¡Te atraparon!")
	else:
		get_tree().reload_current_scene() # Reinicia la escena activa


func morir(jugador: CharacterBody2D) -> void:
	muerto = true
	set_deferred("monitoring", false)
	set_deferred("monitorable", false)
	if jugador.has_method("rebotar"):
		jugador.rebotar()
	Sfx.tocar("pisoton", -3.0)
	var main := get_tree().current_scene
	if main != null and main.has_method("enemigo_eliminado"):
		main.enemigo_eliminado(self)
	# Se aplasta y desaparece
	var tween := create_tween().set_parallel(true)
	tween.tween_property(sprite, "scale", Vector2(1.5, 0.25), 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(sprite, "position:y", sprite.position.y + 6.0, 0.25)
	tween.tween_property(sprite, "modulate:a", 0.0, 0.2).set_delay(0.15)
	tween.chain().tween_callback(queue_free)
