extends CanvasLayer

# Marcador (puntos, rango, coleccionables y tiempo), mensajes grandes
# ("¡LEVEL UP!"), avisos pequeños ("Checkpoint") y pantalla oscura de fin
# ("¡Has caído!", "¡Te atraparon!").

const Registros := preload("res://escenas/registros.gd")

@onready var puntos_label: Label = $Puntos
@onready var coleccionables_label: Label = $Coleccionables
@onready var tiempo_label: Label = $Tiempo
@onready var mensaje_label: Label = $Mensaje
@onready var aviso_label: Label = $Aviso
@onready var pantalla: Control = $Pantalla
@onready var pantalla_titulo: Label = $Pantalla/Textos/Titulo
@onready var pantalla_subtitulo: Label = $Pantalla/Textos/Subtitulo

var mensaje_tween: Tween
var aviso_tween: Tween


func actualizar(puntos: int, rango: int, recogidos: int, total: int) -> void:
	puntos_label.text = "Puntos: %d   Rango: %d" % [puntos, rango]
	coleccionables_label.text = "Coleccionables: %d / %d" % [recogidos, total]


func actualizar_tiempo(segundos: float) -> void:
	tiempo_label.text = Registros.formatear_tiempo(segundos)


# Muestra un mensaje centrado con un "pop". Si duracion es 0 se queda en pantalla.
func mostrar_mensaje(texto: String, duracion: float = 0.0) -> void:
	if mensaje_tween:
		mensaje_tween.kill()
	mensaje_label.text = texto
	mensaje_label.visible = true
	mensaje_label.modulate.a = 1.0
	mensaje_label.pivot_offset = mensaje_label.size / 2.0
	mensaje_label.scale = Vector2(0.3, 0.3)

	mensaje_tween = create_tween()
	mensaje_tween.tween_property(mensaje_label, "scale", Vector2.ONE, 0.4) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if duracion > 0.0:
		mensaje_tween.tween_property(mensaje_label, "modulate:a", 0.0, 0.4).set_delay(duracion)
		mensaje_tween.tween_callback(mensaje_label.hide)


# Aviso pequeño en la parte baja de la pantalla (p. ej. "Checkpoint")
func mostrar_aviso(texto: String, duracion: float = 1.4) -> void:
	if aviso_tween:
		aviso_tween.kill()
	aviso_label.text = texto
	aviso_label.visible = true
	aviso_label.modulate.a = 0.0
	aviso_tween = create_tween()
	aviso_tween.tween_property(aviso_label, "modulate:a", 1.0, 0.2)
	aviso_tween.tween_property(aviso_label, "modulate:a", 0.0, 0.4).set_delay(duracion)
	aviso_tween.tween_callback(aviso_label.hide)


# Oscurece toda la pantalla y muestra un título grande con un subtítulo.
# Se usa al perder (caer, pinchos, villanos).
func mostrar_pantalla(titulo: String, subtitulo: String = "") -> void:
	if mensaje_tween:
		mensaje_tween.kill()
	mensaje_label.hide()

	pantalla_titulo.text = titulo
	pantalla_subtitulo.text = subtitulo
	pantalla_subtitulo.visible = subtitulo != ""
	pantalla.modulate.a = 0.0
	pantalla.visible = true

	# Un frame para que el contenedor acomode los textos y el título escale desde su centro
	await get_tree().process_frame
	pantalla_titulo.pivot_offset = pantalla_titulo.size / 2.0
	pantalla_titulo.scale = Vector2(0.4, 0.4)

	var tween := create_tween().set_parallel(true)
	tween.tween_property(pantalla, "modulate:a", 1.0, 0.35)
	tween.tween_property(pantalla_titulo, "scale", Vector2.ONE, 0.5) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
