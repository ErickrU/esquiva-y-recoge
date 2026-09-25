extends RefCounted

# Récords guardados en disco (user://records.cfg), uno por nivel:
# mejor puntuación y mejor tiempo de una partida completada.
#   const Registros := preload("res://escenas/registros.gd")
#   var r := Registros.obtener("nivel1")        # {} si aún no hay récord
#   var nuevo := Registros.guardar("nivel1", puntos, tiempo)
#   nuevo.puntos / nuevo.tiempo -> true si se batió ese récord

const RUTA := "user://records.cfg"


static func obtener(nivel_id: String) -> Dictionary:
	var config := ConfigFile.new()
	if config.load(RUTA) != OK or not config.has_section(nivel_id):
		return {}
	return {
		"puntos": int(config.get_value(nivel_id, "puntos", 0)),
		"tiempo": float(config.get_value(nivel_id, "tiempo", 0.0)),
		"partidas": int(config.get_value(nivel_id, "partidas", 0)),
	}


static func guardar(nivel_id: String, puntos: int, tiempo: float) -> Dictionary:
	var config := ConfigFile.new()
	config.load(RUTA) # si no existe, se crea al guardar
	var anterior := obtener(nivel_id)
	var mejor_puntos: bool = anterior.is_empty() or puntos > int(anterior.puntos)
	var mejor_tiempo: bool = anterior.is_empty() or tiempo < float(anterior.tiempo)
	if mejor_puntos:
		config.set_value(nivel_id, "puntos", puntos)
	if mejor_tiempo:
		config.set_value(nivel_id, "tiempo", tiempo)
	config.set_value(nivel_id, "partidas", anterior.get("partidas", 0) + 1)
	var error := config.save(RUTA)
	if error != OK:
		push_warning("Registros: no se pudo guardar %s (error %d)" % [RUTA, error])
	return {"puntos": mejor_puntos, "tiempo": mejor_tiempo}


static func borrar() -> void:
	if FileAccess.file_exists(RUTA):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(RUTA))


static func formatear_tiempo(segundos: float) -> String:
	var minutos := int(segundos / 60.0)
	var segs := int(segundos) % 60
	return "%02d:%02d" % [minutos, segs]
