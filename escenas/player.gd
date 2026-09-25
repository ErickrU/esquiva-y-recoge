extends CharacterBody2D

# El fantasma que controla el jugador: correr, saltar (con coyote time, jump
# buffer y doble salto desbloqueable), dash, cámara que lo sigue, y todo el
# "feedback": estirarse al saltar, aplastarse al aterrizar, polvo, sonidos,
# sacudida de cámara y animación de muerte.

const Controles := preload("res://escenas/controles.gd")
const Sfx := preload("res://escenas/sfx.gd")

# Referencia al nodo hijo Sprite2D
@onready var sprite: Sprite2D = $Sprite2D

# Físicas y movimiento
var gravity: float = ProjectSettings.get_setting("physics/2d/default_gravity")
@export var speed: float = 150.0
@export var jump_velocity: float = -300.0
# Segundos en los que aún se puede saltar tras salir de un borde
@export var coyote_time: float = 0.1
# Segundos que se "recuerda" la tecla de salto pulsada antes de tocar el suelo
@export var jump_buffer: float = 0.1
# Saltos extra en el aire (0 = solo salto normal; el level up lo pone en 1)
@export var saltos_extra: int = 0

# Dash
@export var dash_speed: float = 400.0
@export var dash_duration: float = 0.2
@export var dash_cooldown: float = 1.0
var is_dashing: bool = false
var can_dash: bool = true
var dash_direction: Vector2 = Vector2.ZERO

# Cámara
@export var camera_zoom: float = 4.0
# Qué tan rápido alcanza la cámara al jugador (más alto = más pegada, menos suave).
@export var camera_smoothing_speed: float = 15.0
var camera: Camera2D

# Estado interno
var controlable := true
var saltos_restantes := 0
var tiempo_coyote := 0.0
var tiempo_buffer := 0.0
var estaba_en_suelo := false
var velocidad_caida := 0.0 # velocidad vertical justo antes de tocar el suelo
var escala_base := Vector2.ONE
var estiramiento_tween: Tween
var sacudida_restante := 0.0
var sacudida_duracion := 0.0
var sacudida_fuerza := 0.0


func _ready() -> void:
	Controles.registrar()
	add_to_group("jugador")
	escala_base = sprite.scale
	_setup_camera()


func _setup_camera() -> void:
	camera = Camera2D.new()
	camera.name = "Camera2D"
	# La cámara se centra en el sprite (por si el sprite no está en el origen)
	camera.position = sprite.position
	camera.zoom = Vector2(camera_zoom, camera_zoom)
	camera.position_smoothing_enabled = true
	camera.position_smoothing_speed = camera_smoothing_speed
	camera.limit_smoothed = true
	# Al ser hija del player, la cámara se mueve con él automáticamente.
	add_child(camera)
	camera.make_current()


# Límites del mundo (en píxeles globales) para que la cámara no enseñe el vacío
func fijar_limites_camara(rect: Rect2) -> void:
	camera.limit_left = int(rect.position.x)
	camera.limit_top = int(rect.position.y)
	camera.limit_right = int(rect.end.x)
	camera.limit_bottom = int(rect.end.y)


func _process(delta: float) -> void:
	if sacudida_restante > 0.0:
		sacudida_restante = maxf(sacudida_restante - delta, 0.0)
		var fuerza := sacudida_fuerza * (sacudida_restante / sacudida_duracion)
		camera.offset = Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * fuerza
		if sacudida_restante == 0.0:
			camera.offset = Vector2.ZERO


func _physics_process(delta: float) -> void:
	if is_dashing:
		velocity = dash_direction * dash_speed
		move_and_slide()
		return

	var en_suelo := is_on_floor()
	if en_suelo:
		tiempo_coyote = coyote_time
		saltos_restantes = saltos_extra
	else:
		tiempo_coyote -= delta
		velocity.y += gravity * delta

	# Salto (con buffer: si pulsas un poco antes de aterrizar, salta al llegar)
	if Input.is_action_just_pressed("saltar"):
		tiempo_buffer = jump_buffer
	else:
		tiempo_buffer -= delta
	if tiempo_buffer > 0.0:
		if tiempo_coyote > 0.0:
			_saltar(false)
		elif saltos_restantes > 0:
			saltos_restantes -= 1
			_saltar(true)

	var direction := Input.get_axis("mover_izquierda", "mover_derecha")
	if direction != 0:
		velocity.x = direction * speed
		# Orientación de la vista del sprite
		sprite.flip_h = direction < 0
	else:
		velocity.x = move_toward(velocity.x, 0, speed)

	if Input.is_action_just_pressed("dash") and can_dash:
		start_dash(direction)

	velocidad_caida = velocity.y
	move_and_slide()

	# Aterrizaje: solo cuenta si venía cayendo de verdad
	if is_on_floor() and not estaba_en_suelo and velocidad_caida > 120.0:
		_aterrizar(velocidad_caida)
	estaba_en_suelo = is_on_floor()


func _saltar(doble: bool) -> void:
	velocity.y = jump_velocity * (0.9 if doble else 1.0)
	tiempo_buffer = 0.0
	tiempo_coyote = 0.0
	# Se estira hacia arriba
	_estirar(Vector2(0.75, 1.3), 0.18)
	Sfx.tocar("saltar", -4.0, 1.25 if doble else 1.0)
	if doble:
		_crear_polvo(6, Color(0.85, 0.9, 1.0, 0.8))


func _aterrizar(velocidad: float) -> void:
	# Se aplasta según la fuerza del golpe
	var fuerza: float = clampf(velocidad / 500.0, 0.3, 1.0)
	_estirar(Vector2(1.0 + 0.35 * fuerza, 1.0 - 0.3 * fuerza), 0.16)
	_crear_polvo(int(5 + 6 * fuerza), Color(0.78, 0.58, 0.36, 0.9))
	Sfx.tocar("aterrizar", -10.0 + 6.0 * fuerza)


func start_dash(dir_x: float) -> void:
	is_dashing = true
	can_dash = false
	if dir_x != 0:
		dash_direction = Vector2(dir_x, 0)
	else:
		# Si está quieto, da el dash según hacia dónde mira el sprite
		dash_direction = Vector2(-1, 0) if sprite.flip_h else Vector2(1, 0)
	_estirar(Vector2(1.35, 0.75), dash_duration)
	Sfx.tocar("dash", -6.0)
	await get_tree().create_timer(dash_duration).timeout
	is_dashing = false
	await get_tree().create_timer(dash_cooldown).timeout
	can_dash = true


# Rebote al aplastar a un villano
func rebotar() -> void:
	velocity.y = jump_velocity * 0.8
	saltos_restantes = saltos_extra
	_estirar(Vector2(0.8, 1.25), 0.15)


# Deforma el sprite y lo devuelve a su escala normal
func _estirar(factor: Vector2, duracion: float) -> void:
	if estiramiento_tween:
		estiramiento_tween.kill()
	sprite.scale = escala_base * factor
	estiramiento_tween = create_tween()
	estiramiento_tween.tween_property(sprite, "scale", escala_base, duracion) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _crear_polvo(cantidad: int, color: Color) -> void:
	var polvo := CPUParticles2D.new()
	polvo.one_shot = true
	polvo.emitting = true
	polvo.explosiveness = 1.0
	polvo.amount = cantidad
	polvo.lifetime = 0.45
	polvo.direction = Vector2(0, -1)
	polvo.spread = 80.0
	polvo.gravity = Vector2(0, 220)
	polvo.initial_velocity_min = 25.0
	polvo.initial_velocity_max = 60.0
	polvo.scale_amount_min = 1.5
	polvo.scale_amount_max = 3.0
	polvo.color = color
	# En el nivel (no como hijo del jugador) para que el polvo se quede atrás
	polvo.global_position = global_position + Vector2(0, 12)
	get_parent().add_child(polvo)
	polvo.finished.connect(polvo.queue_free)


func sacudir_camara(fuerza: float = 5.0, duracion: float = 0.4) -> void:
	sacudida_fuerza = fuerza
	sacudida_duracion = duracion
	sacudida_restante = duracion


# Deja al jugador quieto y sin control (menús, animaciones)
func congelar() -> void:
	controlable = false
	set_physics_process(false)
	velocity = Vector2.ZERO


# Animación de muerte: salta hacia arriba girando, cae y se desvanece.
# Se puede esperar con: await player.morir()
func morir() -> void:
	congelar()
	sacudir_camara(6.0, 0.5)
	Sfx.tocar("muerte", -2.0)
	var tween := create_tween().set_parallel(true)
	tween.tween_property(sprite, "position:y", sprite.position.y - 36.0, 0.3) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(sprite, "position:y", sprite.position.y + 110.0, 0.55) \
		.set_delay(0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_property(sprite, "rotation", TAU * 1.5, 0.85)
	tween.tween_property(sprite, "modulate:a", 0.0, 0.4).set_delay(0.45)
	await tween.finished
