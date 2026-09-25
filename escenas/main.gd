extends Node2D

# Orquesta el nivel: HUD, puntos y rangos (level up), metas (puertas del
# castillo), checkpoints, perder (caer, villanos, pinchos), pantalla de título,
# pausa, menú final, récords, transiciones y límites de cámara.
# Lo usan main.tscn (nivel 1) y nivel2.tscn (nivel 2): cada escena ajusta
# nivel_id, nombre_nivel y siguiente_nivel en el Inspector.

const Controles := preload("res://escenas/controles.gd")
const Sfx := preload("res://escenas/sfx.gd")
const Transicion := preload("res://escenas/transicion.gd")
const Registros := preload("res://escenas/registros.gd")

const HUD_SCENE := preload("res://escenas/hud.tscn")
const META_SCENE := preload("res://escenas/meta.tscn")
const MENU_FINAL_SCENE := preload("res://escenas/menu_final.tscn")
const TITULO_SCENE := preload("res://escenas/titulo.tscn")
const PAUSA_SCENE := preload("res://escenas/pausa.tscn")

# Identidad del nivel
@export var nivel_id: String = "nivel1"      # clave con la que se guardan los récords
@export var nombre_nivel: String = "Nivel 1" # se muestra en el título y al empezar
# Escena que carga el botón "Siguiente nivel" del menú final. Mientras esté
# vacía, el botón sale deshabilitado como "Siguiente nivel (incoming)".
@export var siguiente_nivel: PackedScene

# Level up: cada tantos puntos el jugador sube de rango. Rango 2 da doble
# salto, rango 3 un dash casi sin espera, y todos un poco de velocidad.
@export var puntos_por_rango: int = 100
@export var velocidad_extra_por_rango: float = 0.10 # 0.10 = 10% más rápido por rango
const RECOMPENSAS := {2: "Doble salto", 3: "Dash rápido"}

# Perder (caer al vacío, pinchos o que te atrape un villano): animación,
# pantalla oscura con el aviso y, tras la espera, vuelta al checkpoint o al inicio.
@export var margen_caida: float = 120.0 # px por debajo del tile más bajo del nivel
@export var espera_tras_perder: float = 1.6

# Tiles del tileset que funcionan como meta (puertas cerradas del castillo).
# Por defecto la puerta doble. Agrega Vector2i(9, 3) para que las puertas
# simples también cuenten.
@export var puertas_meta: Array[Vector2i] = [Vector2i(10, 3), Vector2i(11, 3)]
# Versión abierta de cada puerta, para animarla cuando llega el jugador
const PUERTAS_ABIERTAS := {
	Vector2i(9, 3): Vector2i(9, 1),
	Vector2i(10, 3): Vector2i(10, 1),
	Vector2i(11, 3): Vector2i(11, 1),
}

# ---- Estado que sobrevive a los reinicios del nivel ----
# Al ser static vive en el script, no en la escena, así que reload_current_scene()
# no lo borra. Se limpia al volver al inicio o al pasar de nivel.
static var partida_iniciada: bool = false
static var muertes: int = 0
static var tiempo_intentos_previos: float = 0.0
# {nombre, posicion, puntos, rango, recogidos, eliminados} o vacío si no hay
static var checkpoint: Dictionary = {}

# ---- Estado del intento actual ----
var score: int = 0
var rango: int = 1
var puntos_maximos: int = 0       # suma de todos los coleccionables del nivel
var coleccionables_total: int = 0
var recogidos: Array[String] = [] # nombres de los coleccionables ya tomados
var eliminados: Array[String] = [] # nombres de los villanos aplastados
var tiempo_intento: float = 0.0   # segundos jugados en este intento
var limite_caida_y: float = 0.0
var terminado := false # true al perder o al completar: se para el reloj y ya no se revisa nada más
var en_titulo := false
var pausado := false
var hud: CanvasLayer
var velocidad_base: float
var dash_cooldown_base: float

@onready var player: CharacterBody2D = $player
@onready var tile_map: TileMapLayer = $TileMapLayer


func _ready() -> void:
	Controles.registrar()
	velocidad_base = player.speed
	dash_cooldown_base = player.dash_cooldown

	hud = HUD_SCENE.instantiate()
	add_child(hud)
	_contar_coleccionables()
	_crear_metas()
	limite_caida_y = _calcular_limite_caida()
	player.fijar_limites_camara(_rect_mundo())
	_restaurar_checkpoint()
	_actualizar_hud()

	if partida_iniciada:
		Sfx.musica("musica")
		if checkpoint.is_empty():
			hud.mostrar_mensaje(nombre_nivel, 1.0)
		else:
			hud.mostrar_aviso("Desde el checkpoint", 1.2)
	else:
		_mostrar_titulo()


func _process(delta: float) -> void:
	if not terminado and not en_titulo:
		tiempo_intento += delta
		hud.actualizar_tiempo(tiempo_intentos_previos + tiempo_intento)


func _physics_process(_delta: float) -> void:
	if not terminado and not en_titulo and player.global_position.y > limite_caida_y:
		perder("¡Has caído!")


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pausa") and not terminado and not en_titulo and not pausado:
		get_viewport().set_input_as_handled()
		_pausar()


# ---------- Puntos y rangos ----------

func add_score(amount: int) -> void:
	score += amount
	while score >= rango * puntos_por_rango:
		_subir_rango()
	_actualizar_hud()


func recoger_coleccionable(moneda: Node) -> void:
	recogidos.append(moneda.name)
	add_score(moneda.coin_value)


func enemigo_eliminado(villano: Node) -> void:
	eliminados.append(villano.name)


func _subir_rango() -> void:
	rango += 1
	_aplicar_rango()
	var recompensa: String = RECOMPENSAS.get(rango, "+%d%% velocidad" % int(velocidad_extra_por_rango * 100))
	hud.mostrar_mensaje("¡LEVEL UP!\nRango %d: %s" % [rango, recompensa], 1.6)
	Sfx.tocar("level_up", -4.0)
	# Destello del jugador
	player.modulate = Color(3, 3, 1.5)
	create_tween().tween_property(player, "modulate", Color.WHITE, 0.6)


# Aplica al jugador las mejoras del rango actual (también al reaparecer)
func _aplicar_rango() -> void:
	player.speed = velocidad_base * pow(1.0 + velocidad_extra_por_rango, rango - 1)
	player.saltos_extra = 1 if rango >= 2 else 0
	player.dash_cooldown = dash_cooldown_base * (0.35 if rango >= 3 else 1.0)


func _actualizar_hud() -> void:
	hud.actualizar(score, rango, recogidos.size(), coleccionables_total)


# Cuenta los coleccionables de la escena y suma su valor
func _contar_coleccionables() -> void:
	puntos_maximos = 0
	coleccionables_total = 0
	for child in get_children():
		var valor = child.get("coin_value")
		if valor != null:
			puntos_maximos += valor
			coleccionables_total += 1


# ---------- Checkpoints ----------

func activar_checkpoint(punto: Node2D) -> void:
	checkpoint = {
		"nombre": String(punto.name),
		"posicion": punto.global_position,
		"puntos": score,
		"rango": rango,
		"recogidos": recogidos.duplicate(),
		"eliminados": eliminados.duplicate(),
	}
	hud.mostrar_aviso("Checkpoint")


# Al reaparecer: coloca al jugador en el checkpoint y devuelve puntos, rango,
# coleccionables ya recogidos y villanos ya eliminados.
func _restaurar_checkpoint() -> void:
	if checkpoint.is_empty():
		return
	score = checkpoint.puntos
	rango = checkpoint.rango
	_aplicar_rango()
	recogidos.assign(checkpoint.recogidos)
	eliminados.assign(checkpoint.eliminados)
	for nombre in recogidos + eliminados:
		var nodo := get_node_or_null(NodePath(nombre))
		if nodo:
			nodo.queue_free()
	var punto := get_node_or_null(NodePath(checkpoint.nombre))
	if punto and punto.has_method("activar"):
		punto.activar(false)
	# El centro del jugador queda justo encima de la base de la antorcha
	player.global_position = checkpoint.posicion + Vector2(0, -6)
	player.velocity = Vector2.ZERO
	player.camera.reset_smoothing()


# ---------- Perder ----------

# Lo llaman la caída al vacío (aquí), los villanos (villian.gd) y los pinchos (pinchos.gd)
func perder(titulo: String) -> void:
	if terminado or en_titulo:
		return
	terminado = true
	muertes += 1
	tiempo_intentos_previos += tiempo_intento
	var subtitulo := "Volviendo al inicio..." if checkpoint.is_empty() else "Volviendo al checkpoint..."
	await player.morir()
	hud.mostrar_pantalla(titulo, subtitulo)
	await get_tree().create_timer(espera_tras_perder).timeout
	Transicion.cambiar(get_tree().reload_current_scene)


# Borde inferior de la fila de tiles más baja del nivel, más el margen.
# Así el límite se ajusta solo si cambias el mapa.
func _calcular_limite_caida() -> float:
	return _rect_mundo().end.y + margen_caida


# Rectángulo del nivel en píxeles globales (lo que ocupan los tiles), con algo
# de aire por arriba. Sirve para los límites de la cámara y el límite de caída.
func _rect_mundo() -> Rect2:
	var usado := tile_map.get_used_rect()
	var tam := Vector2(tile_map.tile_set.tile_size)
	var inicio := tile_map.to_global(Vector2(usado.position) * tam)
	var fin := tile_map.to_global(Vector2(usado.end) * tam)
	inicio.y -= 240.0 # cielo: la cámara puede subir un poco más que el tile más alto
	return Rect2(inicio, fin - inicio)


# ---------- Metas (puertas del castillo) ----------

# Busca las puertas del castillo en el TileMapLayer y pone una Meta sobre cada
# una. Las celdas seguidas (la puerta doble) se juntan en una sola meta.
func _crear_metas() -> void:
	var celdas: Array[Vector2i] = []
	for celda in tile_map.get_used_cells():
		if tile_map.get_cell_atlas_coords(celda) in puertas_meta:
			celdas.append(celda)
	celdas.sort()

	var grupos: Array = []
	for celda in celdas:
		if not grupos.is_empty() and grupos[-1][-1] + Vector2i(1, 0) == celda:
			grupos[-1].append(celda)
		else:
			var grupo: Array[Vector2i] = [celda]
			grupos.append(grupo)

	for grupo in grupos:
		var meta := META_SCENE.instantiate()
		var centro := (tile_map.map_to_local(grupo[0]) + tile_map.map_to_local(grupo[-1])) / 2.0
		meta.position = to_local(tile_map.to_global(centro))
		meta.configurar_puerta(tile_map, grupo, PUERTAS_ABIERTAS)
		meta.nivel_completado.connect(_on_nivel_completado)
		meta.animacion_terminada.connect(_mostrar_menu_final)
		add_child(meta)


func _on_nivel_completado() -> void:
	terminado = true # se para el reloj; ya no cuentan caídas ni villanos
	Sfx.tocar("victoria", -3.0)


func _mostrar_menu_final() -> void:
	var tiempo_total := tiempo_intentos_previos + tiempo_intento
	var nuevos := Registros.guardar(nivel_id, score, tiempo_total)
	var record := Registros.obtener(nivel_id)
	var menu := MENU_FINAL_SCENE.instantiate()
	add_child(menu)
	menu.volver_al_inicio.connect(_volver_al_inicio)
	menu.ir_al_siguiente_nivel.connect(_ir_al_siguiente_nivel)
	menu.mostrar(score, puntos_maximos, tiempo_total, muertes, siguiente_nivel != null, record, nuevos)


# ---------- Título y pausa ----------

func _mostrar_titulo() -> void:
	en_titulo = true
	hud.visible = false
	var titulo := TITULO_SCENE.instantiate()
	add_child(titulo)
	titulo.jugar.connect(_empezar_partida.bind(titulo))
	titulo.salir.connect(_salir)
	titulo.mostrar(nombre_nivel, Registros.obtener(nivel_id))
	get_tree().paused = true


func _empezar_partida(titulo: Node) -> void:
	partida_iniciada = true
	Sfx.musica("musica")
	await titulo.ocultar()
	get_tree().paused = false
	en_titulo = false
	hud.visible = true
	hud.mostrar_mensaje(nombre_nivel, 1.0)


func _pausar() -> void:
	pausado = true
	get_tree().paused = true
	Sfx.tocar("pausa", -6.0)
	Sfx.volumen_musica(-24.0)
	var menu := PAUSA_SCENE.instantiate()
	add_child(menu)
	menu.continuar.connect(_reanudar.bind(menu))
	menu.reiniciar.connect(func() -> void:
		_reanudar(menu)
		_reiniciar_nivel())
	menu.volver_al_inicio.connect(func() -> void:
		_reanudar(menu)
		_volver_al_inicio())
	menu.salir.connect(_salir)


func _reanudar(menu: Node) -> void:
	get_tree().paused = false
	pausado = false
	Sfx.volumen_musica(-12.0)
	menu.queue_free()


# ---------- Cambios de escena ----------

# "Volver al inicio": partida nueva desde la pantalla de título
func _volver_al_inicio() -> void:
	_reiniciar_estadisticas()
	partida_iniciada = false
	Transicion.cambiar(get_tree().reload_current_scene)


# Desde la pausa: el nivel otra vez desde el principio, sin pasar por el título
func _reiniciar_nivel() -> void:
	_reiniciar_estadisticas()
	Transicion.cambiar(get_tree().reload_current_scene)


func _ir_al_siguiente_nivel() -> void:
	_reiniciar_estadisticas()
	var escena := siguiente_nivel
	Transicion.cambiar(func() -> void: get_tree().change_scene_to_packed(escena))


func _reiniciar_estadisticas() -> void:
	muertes = 0
	tiempo_intentos_previos = 0.0
	checkpoint = {}


func _salir() -> void:
	get_tree().quit()
