extends Node
## Reproduce música, público y efectos por sus buses.

const CANALES: int = 10

var _canales: Array[AudioStreamPlayer] = []
var _sig: int = 0
var _musica := AudioStreamPlayer.new()
var _publico := AudioStreamPlayer.new()
var _sonando: String = ""


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_musica.bus = &"Musica"
	add_child(_musica)
	_publico.bus = &"Efectos"
	_publico.volume_db = -14.0
	_publico.stream = _en_bucle("publico")
	add_child(_publico)
	for i in CANALES:
		var p := AudioStreamPlayer.new()
		p.bus = &"Efectos"
		add_child(p)
		_canales.append(p)


func _en_bucle(nombre: String) -> AudioStreamWAV:
	var s: AudioStreamWAV = load("res://assets/audio/%s.wav" % nombre)
	s.loop_mode = AudioStreamWAV.LOOP_FORWARD
	s.loop_end = int(s.get_length() * s.mix_rate)
	return s


func efecto(nombre: String) -> void:
	var p: AudioStreamPlayer = _canales[_sig]
	_sig = (_sig + 1) % CANALES
	p.stream = load("res://assets/audio/%s.wav" % nombre)
	p.pitch_scale = randf_range(0.94, 1.06) if not nombre in ["inicio", "victoria", "derrota"] else 1.0
	p.play()


func musica(nombre: String) -> void:
	if nombre == _sonando:
		return
	_sonando = nombre
	_musica.stop()
	if nombre != "":
		_musica.stream = _en_bucle(nombre)
		_musica.play()


func ambiente(si: bool) -> void:
	if si:
		_publico.play()
	else:
		_publico.stop()
