extends CanvasLayer

# Pantalla de título. Se muestra encima del nivel (que queda en pausa) hasta
# que el jugador pulsa "Jugar". Main la crea al arrancar una partida nueva.

const Controles := preload("res://escenas/controles.gd")
const Registros := preload("res://escenas/registros.gd")
const Sfx := preload("res://escenas/sfx.gd")

signal jugar
signal salir

@onready var raiz: Control = $Raiz
@onready var panel: PanelContainer = $Raiz/Panel
@onready var nivel_label: Label = $Raiz/Panel/Margen/Columna/Nivel
@onready var controles_label: Label = $Raiz/Panel/Margen/Columna/Controles
@onready var record_label: Label = $Raiz/Panel/Margen/Columna/Record
@onready var boton_jugar: Button = $Raiz/Panel/Margen/Columna/Botones/BotonJugar


func mostrar(nombre_nivel: String, record: Dictionary) -> void:
	nivel_label.text = nombre_nivel
	controles_label.text = Controles.descripcion()
	if record.is_empty():
		record_label.text = "Récord: todavía no hay. ¡Sé el primero!"
	else:
		record_label.text = "Récord: %d puntos · mejor tiempo %s" % [record.puntos, Registros.formatear_tiempo(record.tiempo)]
	boton_jugar.grab_focus()

	# Entrada con "pop" (el tween sigue aunque el árbol esté en pausa)
	raiz.modulate.a = 0.0
	await get_tree().process_frame
	panel.pivot_offset = panel.size / 2.0
	panel.scale = Vector2(0.7, 0.7)
	var tween := create_tween().set_parallel(true).set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tween.tween_property(raiz, "modulate:a", 1.0, 0.3)
	tween.tween_property(panel, "scale", Vector2.ONE, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


# Desvanece el título y lo elimina. Se puede esperar con await.
func ocultar() -> void:
	var tween := create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tween.tween_property(raiz, "modulate:a", 0.0, 0.25)
	await tween.finished
	queue_free()


func _on_boton_jugar_pressed() -> void:
	Sfx.tocar("click", -6.0)
	jugar.emit()


func _on_boton_salir_pressed() -> void:
	Sfx.tocar("click", -6.0)
	salir.emit()
