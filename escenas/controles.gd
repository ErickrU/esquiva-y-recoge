extends RefCounted

# Acciones de entrada del juego. Se registran en código al arrancar (desde
# player.gd y main.gd), así no dependen del Input Map del proyecto y siempre
# están disponibles. Si prefieres verlas en Proyecto > Ajustes > Mapa de
# entrada, créalas ahí con estos mismos nombres: las teclas se suman.
#
#   mover_izquierda  ← / A          mover_derecha  → / D
#   saltar           Espacio / W / ↑ dash           Shift
#   pausa            Esc / P

const ACCIONES := {
	"mover_izquierda": [KEY_LEFT, KEY_A],
	"mover_derecha": [KEY_RIGHT, KEY_D],
	"saltar": [KEY_SPACE, KEY_W, KEY_UP],
	"dash": [KEY_SHIFT],
	"pausa": [KEY_ESCAPE, KEY_P],
}

static var _registradas := false


static func registrar() -> void:
	if _registradas:
		return
	_registradas = true
	for accion in ACCIONES:
		if not InputMap.has_action(accion):
			InputMap.add_action(accion)
		for tecla in ACCIONES[accion]:
			var evento := InputEventKey.new()
			evento.physical_keycode = tecla
			if not InputMap.action_has_event(accion, evento):
				InputMap.action_add_event(accion, evento)


# Texto para mostrar los controles en pantalla
static func descripcion() -> String:
	# Sin símbolos de flecha: la fuente del build web no trae esos glifos
	return "Flechas  o  A D : moverse\nEspacio / W : saltar (doble salto al subir de rango)\nShift : dash\nEsc / P : pausa"
