extends Node
## Juega una partida real con un bot que pulsa acciones; guarda capturas si se indica carpeta.
## godot --path . res://tests/prueba_partida.tscn -- carpeta_de_capturas

var _dir: String = ""
var _cap: int = 0
var _c: Node2D
var _t: float = 0.0
var _fin: bool = false
var _guardado_previo: String = "{}"    # la prueba no debe alterar tus marcas


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if FileAccess.file_exists(EstadoJuego.RUTA):
		_guardado_previo = FileAccess.get_file_as_string(EstadoJuego.RUTA)
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.size() > 0:
		_dir = args[0]
	if _dir != "":
		var m: Node = (load("res://scenes/menu.tscn") as PackedScene).instantiate()
		add_child(m)
		await get_tree().create_timer(1.0).timeout
		await _capturar("menu")
		m.free()
	_c = (load("res://scenes/combate.tscn") as PackedScene).instantiate()
	add_child(_c)
	_c.jugador.impacto.connect(_al_impacto)


func _al_impacto(_p: Vector2, tipo: String, _f: float) -> void:
	if tipo != "polvo" and _cap < 30 and randf() < 0.3:
		_capturar("golpe")


func _capturar(nombre: String) -> void:
	if _dir == "":
		return
	_cap += 1
	var n: int = _cap
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%02d_%s.png" % [_dir, n, nombre])


func _pulsar(a: String) -> void:
	Input.action_press(a)
	await get_tree().physics_frame
	await get_tree().physics_frame
	Input.action_release(a)


func _physics_process(delta: float) -> void:
	if _c == null or _fin:
		return
	_t += delta
	if _c.hud._hay_resultado or _t > 240.0:
		_terminar()
		return
	var j: Luchador = _c.jugador
	var r: Luchador = _c.rival
	if r is Jefe and r.estado == Luchador.Estado.ATAQUE and r.ataque in ["giro", "aplastar"] and randf() < 0.08 and _cap < 45:
		_capturar("jefe_" + r.ataque)
	if not j.activo:
		for a in ["mover_izquierda", "mover_derecha", "bloquear"]:
			Input.action_release(a)
		return
	var dx: float = r.global_position.x - j.global_position.x
	var amenaza: bool = r.estado == Luchador.Estado.ATAQUE and absf(dx) < 80.0
	if amenaza and randf() < 0.10:
		Input.action_press("bloquear")
	elif not amenaza:
		Input.action_release("bloquear")
	Input.action_release("mover_izquierda")
	Input.action_release("mover_derecha")
	if absf(dx) > 56.0:
		Input.action_press("mover_derecha" if dx > 0 else "mover_izquierda")
	elif not amenaza and randf() < 0.10:
		_pulsar(["ataque_rapido", "ataque_rapido", "ataque_rapido", "ataque_fuerte", "especial", "saltar"].pick_random())
	elif amenaza and r.ataque in ["giro", "aplastar"] and randf() < 0.05:
		_pulsar("esquivar")
	elif amenaza and randf() < 0.015:
		_pulsar("esquivar")


func _terminar() -> void:
	_fin = true
	print("PARTIDA: ronda %d, vida jugador %.0f, vida rival %.0f, tiempo %.0f s, golpes %d, terminó=%s" % [
		_c.ronda + 1, _c.jugador.vida, _c.rival.vida, _c.tiempo, _c.jugador.golpes_dados, _c.hud._hay_resultado])
	if _dir != "":
		await get_tree().create_timer(0.5).timeout
		await _capturar("resultado")
	var f: FileAccess = FileAccess.open(EstadoJuego.RUTA, FileAccess.WRITE)
	f.store_string(_guardado_previo)
	f.close()
	get_tree().quit()
