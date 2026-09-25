extends CanvasLayer

# Menú de pausa (Esc o P). Main lo crea, pone el árbol en pausa y responde a
# las señales. Esc otra vez también continúa.

const Sfx := preload("res://escenas/sfx.gd")

signal continuar
signal reiniciar
signal volver_al_inicio
signal salir

@onready var raiz: Control = $Raiz
@onready var panel: PanelContainer = $Raiz/Panel
@onready var boton_continuar: Button = $Raiz/Panel/Margen/Columna/BotonContinuar


func _ready() -> void:
	boton_continuar.grab_focus()
	raiz.modulate.a = 0.0
	await get_tree().process_frame
	panel.pivot_offset = panel.size / 2.0
	panel.scale = Vector2(0.8, 0.8)
	var tween := create_tween().set_parallel(true).set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tween.tween_property(raiz, "modulate:a", 1.0, 0.2)
	tween.tween_property(panel, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pausa"):
		get_viewport().set_input_as_handled()
		_on_boton_continuar_pressed()


func _on_boton_continuar_pressed() -> void:
	Sfx.tocar("click", -6.0)
	continuar.emit()


func _on_boton_reiniciar_pressed() -> void:
	Sfx.tocar("click", -6.0)
	reiniciar.emit()


func _on_boton_inicio_pressed() -> void:
	Sfx.tocar("click", -6.0)
	volver_al_inicio.emit()


func _on_boton_salir_pressed() -> void:
	Sfx.tocar("click", -6.0)
	salir.emit()
