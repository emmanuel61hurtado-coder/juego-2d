extends Node2D
## Coordina una pelea rápida o un campeonato: rondas seguidas, premios, ganar o perder.

const JUGADOR: PackedScene = preload("res://scenes/jugador.tscn")
const RIVAL: PackedScene = preload("res://scenes/rival.tscn")
const JEFE: PackedScene = preload("res://scenes/jefe.tscn")
const DESCANSO: float = 0.45      # parte de la vida que recupera entre combates
const DESCANSO_JEFE: float = 0.7

var jugador: Jugador
var rival: Rival
var ronda: int = 0
var tiempo: float = 0.0
var _peleando: bool = false
var modo: Dictionary = {}
var rivales: Array = []
var ganado: int = 0

@onready var arena: Node2D = $Arena
@onready var hud: CanvasLayer = $HUD


func _ready() -> void:
	Audio.musica("musica_combate")
	Audio.ambiente(true)
	var p: Dictionary = EstadoJuego.partida
	if p.is_empty():
		p = {"modo": "libertad", "jugador": EstadoJuego.elegido}
	modo = Datos.MODOS[p["modo"]]
	rivales = p.get("rivales", modo.get("rivales", []))
	if modo.get("noche", false):
		arena.get_node("Ambiente").color = Color(0.36, 0.38, 0.6)
	jugador = _crear(JUGADOR, p["jugador"], 380.0, EstadoJuego.bonos(p["jugador"])) as Jugador
	hud.poner_jugador(jugador)
	_nueva_ronda()


func _process(delta: float) -> void:
	if _peleando:
		tiempo += delta


func _crear(escena: PackedScene, id: String, x: float, bonos: Dictionary = {}) -> Luchador:
	var l: Luchador = escena.instantiate()
	l.preparar(id, bonos)
	l.position = Vector2(x, 308.0)
	arena.get_node("Luchadores").add_child(l)
	l.impacto.connect(arena.efecto)
	l.sonido.connect(_sonar)
	l.murio.connect(_al_morir)
	return l


func _sonar(nombre: String) -> void:
	Audio.efecto(nombre)


func _nueva_ronda() -> void:
	if rival != null:
		rival.queue_free()
	var id: String = rivales[ronda]
	var es_jefe: bool = Datos.LUCHADORES[id].get("jefe", false) and rivales.size() > 1
	var duro: float = modo["dureza"]
	rival = _crear(JEFE if Datos.LUCHADORES[id].get("jefe", false) else RIVAL, id, 580.0, {"vida": duro, "fuerza": duro, "equipo": modo.get("equipo_rival", {})}) as Rival
	jugador.rival = rival
	rival.rival = jugador
	if ronda > 0:
		jugador.curar(DESCANSO_JEFE if es_jefe else DESCANSO)
		jugador._a_libre()
	jugador.position = Vector2(380.0, 308.0)
	jugador.velocity = Vector2.ZERO
	jugador.mirando = 1
	rival.mirando = -1
	arena.seguir = [jugador, rival] as Array[Node2D]
	hud.poner_rival(rival)
	Audio.efecto("inicio")
	await hud.anunciar("JEFE DE LA ARENA" if es_jefe else (modo["nombre"].to_upper() if rivales.size() == 1 else "COMBATE %d DE %d" % [ronda + 1, rivales.size()]),
		"%s  ·  %s" % [rival.datos["nombre"], rival.datos["clase"]], 1.7)
	await hud.anunciar("¡PUGNATE!", "", 0.6)
	jugador.activo = true
	rival.activo = true
	_peleando = true


func _al_morir(quien: Luchador) -> void:
	if not _peleando:
		return
	_peleando = false
	arena.sangre.charco(quien.global_position)
	var gana: bool = quien == rival
	if gana:
		var premio: int = int(Datos.PREMIO[rival.id] * modo["paga"])
		ganado += premio
		EstadoJuego.cobrar(premio)
		hud.premio(premio)
	var otro: Luchador = jugador if gana else rival
	jugador.activo = false
	rival.activo = false
	arena.euforia = 1.0
	Audio.efecto("ovacion")
	Engine.time_scale = 0.35
	await get_tree().create_timer(0.9, false, false, true).timeout
	Engine.time_scale = 1.0
	otro.terminar("victoria")
	await get_tree().create_timer(1.2, false).timeout
	if not gana:
		_cerrar(false)
	elif ronda + 1 >= rivales.size():
		_cerrar(true)
	else:
		ronda += 1
		await hud.fundir(true)
		_nueva_ronda()
		hud.fundir(false)


func _cerrar(gano: bool) -> void:
	Audio.musica("")
	Audio.efecto("victoria" if gano else "derrota")
	var p: String = EstadoJuego.partida.get("modo", "libertad")
	if gano and p == "libertad":
		EstadoJuego.libertad = true
	elif gano and p == "corona":
		EstadoJuego.corona = true
	var es_record: bool = EstadoJuego.registrar(gano, tiempo)
	hud.mostrar_resultado(gano, {"ganado": ganado, "titulo": modo["nombre"],
		"tiempo": tiempo, "golpes": jugador.golpes_dados, "paradas": jugador.paradas,
		"rivales": ronda + (1 if gano else 0), "record": es_record})


func _exit_tree() -> void:
	Engine.time_scale = 1.0
	Audio.ambiente(false)
