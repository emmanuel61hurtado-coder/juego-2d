extends Node2D
## Tutorial corto: cada paso se supera haciendo la acción frente a un compañero de práctica.

const JUGADOR: PackedScene = preload("res://scenes/jugador.tscn")
const RIVAL: PackedScene = preload("res://scenes/rival.tscn")

## [tecla, texto, prueba]
const PASOS: Array = [
	["FLECHAS", "Muévete por la arena con las flechas izquierda y derecha", "mover"],
	["FLECHA ARRIBA", "Salta", "saltar"],
	["V  V  V", "Golpe rápido: púlsalo tres veces seguidas para el combo", "combo"],
	["C", "Golpe fuerte: lento, pero rompe guardias", "fuerte"],
	["X", "Mantén X para bloquear el ataque de tu compañero", "bloqueo"],
	["X", "Cuando levante el arma, pulsa X justo antes del golpe: parada perfecta", "parada"],
	["Espacio", "Esquiva rodando (apunta con las flechas)", "esquiva"],
	["Z", "Tu barra dorada de furia está llena: suéltala", "furia"],
]

var jugador: Jugador
var companero: Rival
var _paso: int = -1
var _recorrido: float = 0.0
var _x_antes: float = 0.0
var _visto: Dictionary = {}
var _t_ataque: float = 0.0
var _tecla: Label
var _texto: Label
var _avance: Label

@onready var arena: Node2D = $Arena
@onready var hud: CanvasLayer = $HUD


func _ready() -> void:
	Audio.musica("musica_menu")
	jugador = JUGADOR.instantiate()
	jugador.preparar("heroe")
	jugador.position = Vector2(380, 308)
	companero = RIVAL.instantiate()
	companero.preparar("provocator")
	companero.position = Vector2(560, 308)
	for l in [jugador, companero]:
		arena.get_node("Luchadores").add_child(l)
		l.impacto.connect(arena.efecto)
		l.sonido.connect(_al_sonar.bind(l))
	jugador.rival = companero
	companero.rival = jugador
	companero.mirando = -1
	arena.seguir = [jugador, companero] as Array[Node2D]
	hud.poner_jugador(jugador)
	hud.poner_rival(companero)
	_armar_cartel()
	jugador.activo = true
	_x_antes = jugador.position.x
	_siguiente()


func _armar_cartel() -> void:
	var capa := CanvasLayer.new()
	add_child(capa)
	var col := VBoxContainer.new()
	col.set_anchors_preset(Control.PRESET_CENTER_TOP)
	col.offset_top = 64
	col.grow_horizontal = Control.GROW_DIRECTION_BOTH
	capa.add_child(col)
	_avance = Estilo.etiqueta("", 10, Estilo.TENUE)
	_tecla = Estilo.etiqueta("", 26, Estilo.ORO)
	_texto = Estilo.etiqueta("", 13)
	for l in [_avance, _tecla, _texto, Estilo.etiqueta("Enter: saltar el tutorial", 9, Estilo.TENUE)]:
		col.add_child(l)


func _siguiente() -> void:
	_paso += 1
	if _paso > 0:
		Audio.efecto("parada")
	if _paso >= PASOS.size():
		_terminar()
		return
	var p: Array = PASOS[_paso]
	_avance.text = "ENTRENAMIENTO  ·  %d DE %d" % [_paso + 1, PASOS.size()]
	_tecla.text = p[0]
	_texto.text = p[1]
	_visto.clear()
	_t_ataque = 1.2
	if p[2] == "furia":
		jugador.furia = 100.0
		jugador.cambio.emit()


func _al_sonar(nombre: String, quien: Luchador) -> void:
	if nombre != "sin_aire":
		Audio.efecto(nombre)
	# Quien bloquea suena "bloqueo"; quien recibe un golpe suena "golpe…".
	_visto[nombre if quien == jugador else nombre + "_rival"] = true


func _physics_process(delta: float) -> void:
	if _paso < 0 or _paso >= PASOS.size():
		return
	# Nadie cae en la práctica.
	for l in [jugador, companero]:
		if l.vida < l.datos["vida"] * 0.4:
			l.curar(1.0)
	_recorrido += absf(jugador.position.x - _x_antes)
	_x_antes = jugador.position.x
	var prueba: String = PASOS[_paso][2]
	if prueba in ["bloqueo", "parada"]:
		_atacar_si_cerca(delta)
	if _cumplido(prueba):
		_siguiente()


func _atacar_si_cerca(delta: float) -> void:
	_t_ataque -= delta
	var dist: float = absf(companero.position.x - jugador.position.x)
	if dist > 80.0:
		_texto.text = "Acércate a tu compañero"
		return
	_texto.text = PASOS[_paso][1]
	if _t_ataque <= 0.0 and companero.estado == Luchador.Estado.LIBRE:
		_t_ataque = 1.8
		# Para la parada usa el golpe fuerte: su preparación se ve venir.
		companero.pedir("fuerte" if PASOS[_paso][2] == "parada" else "rapido")
		companero.resistencia = companero.datos["resistencia"]


func _cumplido(prueba: String) -> bool:
	match prueba:
		"mover": return _recorrido > 140.0
		"saltar": return not jugador.is_on_floor()
		"combo": return jugador.ataque == "rapido3"
		"fuerte": return jugador.ataque == "fuerte" and _visto.has("golpe_fuerte_rival")
		"bloqueo": return _visto.has("bloqueo") or _visto.has("parada")
		"parada": return _visto.has("parada")
		"esquiva": return jugador.estado == Luchador.Estado.ESQUIVA
		"furia": return jugador.ataque == "especial"
	return false


func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed("ui_accept") and e is InputEventKey and e.keycode == KEY_ENTER:
		_terminar()


func _terminar() -> void:
	if _paso > PASOS.size():
		return
	_paso = PASOS.size() + 1
	EstadoJuego.tutorial_visto = true
	EstadoJuego.guardar()
	_avance.text = ""
	_tecla.text = "¡LISTO!"
	_texto.text = "La arena te espera"
	Audio.efecto("inicio")
	await get_tree().create_timer(1.6).timeout
	if EstadoJuego.partida.get("modo", "tienda") == "tienda":
		EstadoJuego.partida = {"modo": "libertad"}
	get_tree().change_scene_to_file("res://scenes/seleccion.tscn")
