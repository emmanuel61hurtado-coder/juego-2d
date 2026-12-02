class_name Rival
extends Luchador
## IA de combate. Lee lo mismo que ve el jugador (distancia y animación) y reacciona
## con retraso humano; el carácter de cada clase está en Datos.LUCHADORES[id]["ia"].

var _t_decision: float = 0.6
var _t_retirada: float = 0.0
var _t_bloqueo: float = 0.0
var _t_reaccion: float = -1.0
var _ataque_visto: bool = false
var _golpes_pendientes: int = 0


func _decidir(delta: float) -> void:
	if rival == null or rival.estado == Estado.MUERTO:
		return
	var ia: Dictionary = datos["ia"]
	var dx: float = rival.global_position.x - global_position.x
	var dist: float = absf(dx)
	var hacia: float = signf(dx)
	_t_bloqueo -= delta
	_t_retirada -= delta
	_t_decision -= delta

	_vigilar_ataque(delta, ia, dist)
	quiere_bloquear = _t_bloqueo > 0.0
	if quiere_bloquear:
		return

	# Encadena el combo ya empezado.
	if estado == Estado.ATAQUE:
		if _golpes_pendientes > 0 and _pedidos.get("rapido", 0.0) <= 0.0 and dist < ia["alcance"] + 22.0:
			_golpes_pendientes -= 1
			pedir("rapido")
		return

	# Castiga al aturdido sin pensarlo.
	if rival.estado == Estado.ATURDIDO and dist < ia["alcance"] + 6.0 and _t_decision <= 0.25:
		_t_decision = 0.6
		pedir("fuerte")
		return

	var cansado: bool = resistencia < datos["resistencia"] * 0.22
	if _t_retirada > 0.0 or cansado:
		if dist < ia["alcance"] + 46.0:
			mov = -hacia
		return
	if dist > ia["alcance"]:
		mov = hacia
		return
	if _t_decision > 0.0:
		if dist < ia["alcance"] * 0.6 and ia["retirada"] > 0.5:
			mov = -hacia
		return
	_t_decision = randf_range(0.22, 0.5)
	if randf() < ia["agresividad"]:
		if randf() < ia["fuerte"]:
			pedir("fuerte")
			_golpes_pendientes = 0
		else:
			pedir("rapido")
			_golpes_pendientes = randi_range(0, int(ia["combo"]) - 1)
		_t_decision = randf_range(0.5, 0.95)
		_t_retirada = ia["retirada"] * randf_range(0.4, 1.2) if randf() < 0.6 else 0.0
	elif randf() < ia["bloqueo"] * 0.5:
		_t_bloqueo = randf_range(0.35, 0.8)


## Decide UNA vez por ataque visto, y solo después de su tiempo de reacción.
func _vigilar_ataque(delta: float, ia: Dictionary, dist: float) -> void:
	var amenaza: bool = rival.estado == Estado.ATAQUE and dist < 74.0
	if not amenaza:
		_ataque_visto = false
		_t_reaccion = -1.0
		return
	if not _ataque_visto:
		_ataque_visto = true
		_t_reaccion = ia["reaccion"] * randf_range(0.7, 1.4)
		return
	if _t_reaccion < 0.0:
		return
	_t_reaccion -= delta
	if _t_reaccion >= 0.0 or estado != Estado.LIBRE:
		return
	var r: float = randf()
	if r < ia["bloqueo"]:
		_t_bloqueo = randf_range(0.3, 0.6)
	elif r < ia["bloqueo"] + ia["esquiva"]:
		mov = -signf(rival.global_position.x - global_position.x)
		# Con la pared a la espalda, rueda hacia el otro lado.
		if global_position.x + mov * 110.0 < 70.0 or global_position.x + mov * 110.0 > 890.0:
			mov = -mov
		pedir("esquivar")
