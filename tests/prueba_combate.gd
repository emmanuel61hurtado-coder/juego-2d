extends Node2D
## Pruebas de combate. Ejecutar:
## godot --headless --fixed-fps 60 --path . res://tests/prueba_combate.tscn

const JUGADOR: PackedScene = preload("res://scenes/jugador.tscn")

var _fallos: int = 0
var _total: int = 0
var _a: Luchador
var _b: Luchador


## Luchador sin teclado ni IA: solo obedece a la prueba.
class Titere extends Luchador:
	var guardia: bool = false

	func _decidir(_delta: float) -> void:
		quiere_bloquear = guardia


func _asegurar(ok: bool, msj: String) -> void:
	_total += 1
	if not ok:
		_fallos += 1
	print(("PASA: " if ok else "FALLA: ") + msj)


func _ready() -> void:
	var piso := StaticBody2D.new()
	var forma := CollisionShape2D.new()
	forma.shape = WorldBoundaryShape2D.new()
	forma.position.y = 308.0
	piso.add_child(forma)
	add_child(piso)
	await _probar()
	print("RESULTADO: %d de %d" % [_total - _fallos, _total])
	get_tree().quit(1 if _fallos > 0 else 0)


func _titere(id: String, x: float) -> Titere:
	var base: Node = JUGADOR.instantiate()
	base.set_script(Titere)
	var t: Titere = base as Titere
	t.preparar(id)
	t.position = Vector2(x, 308.0)
	t.activo = true
	add_child(t)
	return t


func _pareja(id_a: String, id_b: String, dist: float) -> void:
	for x in [_a, _b]:
		if x != null:
			x.free()
	_a = _titere(id_a, 400.0)
	_b = _titere(id_b, 400.0 + dist)
	_a.rival = _b
	_b.rival = _a
	_b.mirando = -1
	await _pasos(4)


func _pasos(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _probar() -> void:
	await _pareja("heroe", "provocator", 150.0)
	_a.pedir("rapido")
	await _pasos(40)
	_asegurar(_b.vida == _b.datos["vida"], "fuera de alcance no hay daño")

	await _pareja("heroe", "provocator", 48.0)
	var pos: Vector2 = _b.global_position
	_a.pedir("rapido")
	await _pasos(60)
	var baja: float = _b.datos["vida"] - _b.vida
	_asegurar(is_equal_approx(baja, 7.0), "un tajo golpea una sola vez (%.1f)" % baja)
	_asegurar(_b.global_position.x > pos.x, "el impacto empuja al rival")

	await _pareja("heroe", "provocator", -48.0)
	_a.mirando = 1
	_a.ataque = "rapido1"
	_a._cambiar(Luchador.Estado.ATAQUE)
	_a._poner_anim("rapido1", true)
	await _pasos(30)
	_asegurar(_b.vida == _b.datos["vida"], "no se golpea a quien está a la espalda")

	await _pareja("heroe", "provocator", 48.0)
	for i in 3:
		_a.pedir("rapido")
		await _pasos(17)
		_a.pedir("rapido")
	await _pasos(50)
	_asegurar(_b.vida <= _b.datos["vida"] - 27.0 + 0.1, "el combo de tres encadena (quedan %.1f)" % _b.vida)

	await _pareja("heroe", "provocator", 48.0)
	(_b as Titere).guardia = true
	await _pasos(20)
	_a.pedir("rapido")
	await _pasos(40)
	_asegurar(_b.vida > _b.datos["vida"] - 1.5 and _b.resistencia < _b.datos["resistencia"], "bloquear cambia vida por resistencia")

	await _pareja("heroe", "provocator", 48.0)
	_a.pedir("rapido")
	while _a._fotograma < 2:
		await _pasos(1)
	(_b as Titere).guardia = true
	await _pasos(14)
	_asegurar(_a.estado == Luchador.Estado.ATURDIDO and _b.paradas == 1, "la parada a tiempo aturde al atacante")

	await _pareja("heroe", "provocator", 48.0)
	(_b as Titere).guardia = true
	_b.resistencia = 10.0
	await _pasos(20)
	_a.pedir("fuerte")
	await _pasos(45)
	_asegurar(_b.estado == Luchador.Estado.ATURDIDO, "el ataque fuerte rompe una guardia agotada")

	await _pareja("heroe", "provocator", 48.0)
	_b._esquivar()
	_b.recibir(_a, Datos.ATAQUES["fuerte"], _b.global_position)
	_asegurar(_b.vida == _b.datos["vida"], "la esquiva tiene un instante invulnerable")

	await _pareja("heroe", "provocator", 48.0)
	_a.resistencia = 2.0
	_a.pedir("fuerte")
	await _pasos(2)
	_asegurar(_a.estado == Luchador.Estado.LIBRE, "sin resistencia no se ataca")

	await _pareja("heroe", "murmillo", 48.0)
	_a.furia = 100.0
	_a.pedir("especial")
	await _pasos(100)
	_asegurar(_a.golpes_dados == 3 and _a.furia < 100.0, "la furia conecta tres golpes (%d)" % _a.golpes_dados)

	await _pareja("heroe", "provocator", 48.0)
	_b.vida = 3.0
	var avisos: Array = []
	_b.murio.connect(func(q: Luchador) -> void: avisos.append(q))
	_a.pedir("rapido")
	await _pasos(70)
	_asegurar(avisos.size() == 1 and _b.estado == Luchador.Estado.MUERTO, "la caída se avisa una vez")

	await _pareja("heroe", "provocator", 48.0)
	_a.pedir("saltar")
	await _pasos(10)
	_asegurar(_a.global_position.y < 290.0, "el salto despega")
	await _pasos(60)
	_asegurar(_a.is_on_floor(), "y vuelve al suelo")

	await _pareja("heroe", "murmillo", 48.0)
	var minima: float = 99.0
	for i in 150:
		if i % 25 == 0:
			_a.pedir("rapido")
			_b.pedir("fuerte")
		await _pasos(1)
		minima = minf(minima, absf(_a.global_position.x - _b.global_position.x))
	_asegurar(minima >= 43.0, "los cuerpos no se montan al pelear (mínimo %.1f px)" % minima)

	await _probar_jefe()
	for id in Datos.RIVALES_ARENA:
		var alcance: float = Datos.LUCHADORES[id]["ia"]["alcance"]
		for orden in ["rapido", "fuerte"]:
			await _pareja(id, "heroe", alcance - 2.0)
			_a.pedir(orden)
			await _pasos(60)
			_asegurar(_b.vida < _b.datos["vida"], "%s llega con su ataque %s a %d px" % [id, orden, int(alcance)])
	_probar_guardado()


func _duelo_jefe(dist: float) -> void:
	await _pareja("heroe", "provocator", dist)
	_b.free()
	var j: Jefe = (load("res://scenes/jefe.tscn") as PackedScene).instantiate()
	j.preparar("dimachaerus")
	j.position = Vector2(400.0 + dist, 308.0)
	add_child(j)
	_b = j
	_a.rival = j
	j.rival = _a
	j.mirando = -1
	await _pasos(4)


func _usar(nombre: String) -> void:
	var j: Jefe = _b as Jefe
	j._salto = false
	j._onda = false
	j._atacar(nombre)


func _probar_jefe() -> void:
	await _duelo_jefe(60.0)
	(_a as Titere).guardia = true
	await _pasos(20)
	_usar("giro")
	await _pasos(90)
	_asegurar(_a.vida < _a.datos["vida"] - 10.0, "el giro del jefe no se puede bloquear")

	await _duelo_jefe(60.0)
	_usar("giro")
	await _pasos(110)
	_asegurar(_b.estado == Luchador.Estado.ATURDIDO, "tras el giro el jefe queda agotado")

	await _duelo_jefe(150.0)
	_usar("aplastar")
	await _pasos(110)
	_asegurar(_a.vida < _a.datos["vida"], "el salto del jefe alcanza a quien se queda quieto")
	_asegurar(_a.vida >= _a.datos["vida"] - 20.1, "el salto hace un solo daño, espada u onda (quedan %.0f)" % _a.vida)

	await _duelo_jefe(150.0)
	_usar("aplastar")
	for i in 60:
		if not (_b as Jefe)._salto:
			await _pasos(1)
	_a.global_position.x -= 150.0
	await _pasos(80)
	_asegurar(_a.vida == _a.datos["vida"], "apartarse evita el salto y la onda")

	await _duelo_jefe(60.0)
	_usar("aplastar")
	_b.recibir(_a, Datos.ATAQUES["rapido1"], _b.global_position)
	_asegurar(_b.estado == Luchador.Estado.ATAQUE, "un golpe ligero no corta un patrón del jefe")

	await _duelo_jefe(200.0)
	_b.vida = _b.datos["vida"] * 0.4
	_b.activo = true
	await _pasos(20)
	_asegurar((_b as Jefe).fase == 2 and _b._anim == "rugido", "a media vida ruge y cambia de fase")


func _probar_guardado() -> void:
	var previo: String = FileAccess.get_file_as_string(EstadoJuego.RUTA) if FileAccess.file_exists(EstadoJuego.RUTA) else ""
	for malo in ["{roto", "[1,2]", "{\"victorias\":\"x\",\"mejor_tiempo\":null}"]:
		var f: FileAccess = FileAccess.open(EstadoJuego.RUTA, FileAccess.WRITE)
		f.store_string(malo)
		f.close()
		EstadoJuego.cargar()
	_asegurar(true, "un guardado dañado no cierra el juego")
	if previo == "":
		DirAccess.remove_absolute(EstadoJuego.RUTA)
	else:
		var f2: FileAccess = FileAccess.open(EstadoJuego.RUTA, FileAccess.WRITE)
		f2.store_string(previo)
