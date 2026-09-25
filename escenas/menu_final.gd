extends CanvasLayer

# Menú de fin de nivel: puntuación conseguida / máxima, tiempo, muertes, el
# récord guardado y los botones "Volver al inicio" y "Siguiente nivel"
# (deshabilitado hasta que exista). Main lo crea al terminar la animación de
# entrada al castillo.

const Registros := preload("res://escenas/registros.gd")
const Sfx := preload("res://escenas/sfx.gd")

signal volver_al_inicio
signal ir_al_siguiente_nivel

@onready var raiz: Control = $Raiz
@onready var panel: PanelContainer = $Raiz/Panel
@onready var subtitulo: Label = $Raiz/Panel/Margen/Columna/Subtitulo
@onready var puntos_valor: Label = $Raiz/Panel/Margen/Columna/Datos/PuntosValor
@onready var puntos_record: Label = $Raiz/Panel/Margen/Columna/Datos/PuntosRecord
@onready var tiempo_valor: Label = $Raiz/Panel/Margen/Columna/Datos/TiempoValor
@onready var tiempo_record: Label = $Raiz/Panel/Margen/Columna/Datos/TiempoRecord
@onready var muertes_valor: Label = $Raiz/Panel/Margen/Columna/Datos/MuertesValor
@onready var boton_volver: Button = $Raiz/Panel/Margen/Columna/Botones/BotonVolver
@onready var boton_siguiente: Button = $Raiz/Panel/Margen/Columna/Botones/BotonSiguiente


# record: {puntos, tiempo} ya actualizado; nuevos: {puntos: bool, tiempo: bool}
func mostrar(puntos: int, puntos_maximos: int, tiempo: float, muertes: int,
		hay_siguiente_nivel: bool, record: Dictionary = {}, nuevos: Dictionary = {}) -> void:
	puntos_valor.text = "%d / %d" % [puntos, puntos_maximos]
	if puntos_maximos > 0 and puntos >= puntos_maximos:
		puntos_valor.text += "  ¡Perfecto!"
	tiempo_valor.text = formatear_tiempo(tiempo)
	muertes_valor.text = str(muertes) if muertes > 0 else "0  ¡Sin morir!"

	if record.is_empty():
		puntos_record.text = "-"
		tiempo_record.text = "-"
	else:
		puntos_record.text = str(record.puntos) + ("  ¡Nuevo!" if nuevos.get("puntos", false) else "")
		tiempo_record.text = formatear_tiempo(record.tiempo) + ("  ¡Nuevo!" if nuevos.get("tiempo", false) else "")
	if nuevos.get("puntos", false) or nuevos.get("tiempo", false):
		subtitulo.text = "¡Nuevo récord!"

	boton_siguiente.disabled = not hay_siguiente_nivel
	boton_siguiente.text = "Siguiente nivel" if hay_siguiente_nivel else "Siguiente nivel (incoming)"
	# Con el foco puesto, Enter o Espacio también activan el botón
	if hay_siguiente_nivel:
		boton_siguiente.grab_focus()
	else:
		boton_volver.grab_focus()

	# Entrada: fundido de la pantalla y "pop" del panel
	raiz.modulate.a = 0.0
	await get_tree().process_frame # un frame para que el panel ya tenga su tamaño
	panel.pivot_offset = panel.size / 2.0
	panel.scale = Vector2(0.6, 0.6)
	var tween := create_tween().set_parallel(true)
	tween.tween_property(raiz, "modulate:a", 1.0, 0.35)
	tween.tween_property(panel, "scale", Vector2.ONE, 0.5) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


static func formatear_tiempo(segundos: float) -> String:
	return Registros.formatear_tiempo(segundos)


func _on_boton_volver_pressed() -> void:
	Sfx.tocar("click", -6.0)
	volver_al_inicio.emit()


func _on_boton_siguiente_pressed() -> void:
	Sfx.tocar("click", -6.0)
	ir_al_siguiente_nivel.emit()
