extends CanvasLayer

# Fundido a negro entre escenas.
#   const Transicion := preload("res://escenas/transicion.gd")
#   Transicion.cambiar(get_tree().reload_current_scene)
#   Transicion.cambiar(func(): get_tree().change_scene_to_packed(escena))
#
# La capa vive bajo la raíz del árbol (no dentro del nivel), por eso sobrevive
# al cambio de escena y puede hacer el fundido de salida ya en la escena nueva.

const RUTA_SCRIPT := "res://escenas/transicion.gd"

static var _instancia: CanvasLayer

var _oscuro: ColorRect
var _ocupada := false


static func cambiar(accion: Callable, duracion: float = 0.35) -> void:
	var capa := _obtener()
	if capa == null:
		accion.call()
		return
	capa._ejecutar(accion, duracion)


static func _obtener() -> CanvasLayer:
	if _instancia != null and is_instance_valid(_instancia):
		return _instancia
	var arbol := Engine.get_main_loop() as SceneTree
	if arbol == null:
		return null
	_instancia = load(RUTA_SCRIPT).new()
	_instancia.name = "Transicion"
	arbol.root.add_child(_instancia)
	return _instancia


func _init() -> void:
	layer = 100
	process_mode = Node.PROCESS_MODE_ALWAYS
	_oscuro = ColorRect.new()
	_oscuro.color = Color.BLACK
	_oscuro.set_anchors_preset(Control.PRESET_FULL_RECT)
	_oscuro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_oscuro.modulate.a = 0.0
	add_child(_oscuro)


func _ejecutar(accion: Callable, duracion: float) -> void:
	if _ocupada:
		return
	_ocupada = true
	# Mientras dura el fundido no se puede hacer clic en nada de abajo
	_oscuro.mouse_filter = Control.MOUSE_FILTER_STOP
	var salida := create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	salida.tween_property(_oscuro, "modulate:a", 1.0, duracion)
	await salida.finished

	accion.call()
	# Dos frames para que la escena nueva ya esté montada y dibujada
	await get_tree().process_frame
	await get_tree().process_frame

	var entrada := create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	entrada.tween_property(_oscuro, "modulate:a", 0.0, duracion)
	await entrada.finished
	_oscuro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ocupada = false
