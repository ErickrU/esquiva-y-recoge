extends RefCounted

# Sonidos y música.
#   const Sfx := preload("res://escenas/sfx.gd")
#   Sfx.tocar("moneda")            # efecto corto (res://sonidos/moneda.wav)
#   Sfx.tocar("saltar", -3.0, 1.2) # volumen en dB y tono
#   Sfx.musica("musica")           # música en bucle; no se reinicia si ya suena
#
# Los reproductores se cuelgan de la raíz del árbol (no de la escena), así la
# música sigue sonando cuando el nivel se reinicia o se cambia de escena, y
# los efectos siguen sonando aunque el juego esté en pausa.

const RUTA := "res://sonidos/%s.wav"

static var _cache: Dictionary = {}
static var _avisados: Dictionary = {}
static var _musica: AudioStreamPlayer
static var _musica_actual := ""


static func tocar(nombre: String, volumen_db: float = 0.0, tono: float = 1.0) -> void:
	var stream := _stream(nombre)
	var root := _root()
	if stream == null or root == null:
		return
	var reproductor := AudioStreamPlayer.new()
	reproductor.stream = stream
	reproductor.volume_db = volumen_db
	reproductor.pitch_scale = tono
	reproductor.process_mode = Node.PROCESS_MODE_ALWAYS
	reproductor.finished.connect(reproductor.queue_free)
	# Diferido: si se llama desde un _ready() la raíz aún está ocupada montando
	# la escena y add_child fallaría. autoplay arranca el sonido al entrar al árbol.
	reproductor.autoplay = true
	root.add_child.call_deferred(reproductor)


static func musica(nombre: String, volumen_db: float = -12.0) -> void:
	if _musica != null and is_instance_valid(_musica) and _musica_actual == nombre and _musica.playing:
		return
	var stream := _stream(nombre, true)
	var root := _root()
	if stream == null or root == null:
		return
	if _musica == null or not is_instance_valid(_musica):
		_musica = AudioStreamPlayer.new()
		_musica.name = "Musica"
		_musica.process_mode = Node.PROCESS_MODE_ALWAYS
		root.add_child.call_deferred(_musica)
	_musica.stream = stream
	_musica.volume_db = volumen_db
	_musica_actual = nombre
	if _musica.is_inside_tree():
		_musica.play()
	else:
		_musica.autoplay = true # sonará en cuanto entre al árbol


static func detener_musica() -> void:
	if _musica != null and is_instance_valid(_musica):
		_musica.stop()
	_musica_actual = ""


# Baja o sube la música (por ejemplo en pausa) con un fundido corto.
static func volumen_musica(volumen_db: float, duracion: float = 0.3) -> void:
	if _musica == null or not is_instance_valid(_musica):
		return
	var tween := _musica.create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tween.tween_property(_musica, "volume_db", volumen_db, duracion)


static func _stream(nombre: String, bucle: bool = false) -> AudioStream:
	if not _cache.has(nombre):
		var ruta := RUTA % nombre
		var stream: AudioStream = null
		if ResourceLoader.exists(ruta):
			stream = load(ruta)
		if stream == null:
			if not _avisados.has(nombre):
				_avisados[nombre] = true
				push_warning("Sfx: no se encontró %s (¿falta importar los sonidos?)" % ruta)
		elif bucle and stream is AudioStreamWAV:
			var wav := stream as AudioStreamWAV
			var bytes_por_muestra := 2 if wav.format == AudioStreamWAV.FORMAT_16_BITS else 1
			if wav.stereo:
				bytes_por_muestra *= 2
			wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
			wav.loop_begin = 0
			wav.loop_end = wav.data.size() / bytes_por_muestra
		_cache[nombre] = stream
	return _cache[nombre]


static func _root() -> Node:
	var arbol := Engine.get_main_loop() as SceneTree
	return arbol.root if arbol else null
