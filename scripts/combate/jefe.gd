class_name Jefe
extends Rival
## Campeón de arena con dos fases y ataques propios que se anuncian.
## - Aplastar: salta sobre el jugador y la caída levanta una onda (se salta o se rueda).
## - Giro (fase 2): avanza girando; brilla en rojo porque no se puede bloquear.
## Tras cada patrón queda agotado un momento: ahí se le castiga.

const RADIO_ONDA: float = 78.0
const FOTOGRAMA_AIRE: int = 12
const FOTOGRAMA_CAIDA: int = 20

var fase: int = 1
var _t_patron: float = 3.0
var _salto: bool = false
var _onda: bool = false


func _decidir(delta: float) -> void:
	_t_patron -= delta
	if estado == Estado.LIBRE and is_on_floor():
		if fase == 1 and vida <= datos["vida"] * 0.5:
			_rugir()
			return
		if _t_patron <= 0.0 and rival != null and rival.estado != Estado.MUERTO:
			_usar_patron()
			return
	super(delta)


func _rugir() -> void:
	fase = 2
	_t_patron = 1.2
	_invulnerable = 1.3
	_dur_estado = 1.2
	velocity.x = 0.0
	resistencia = datos["resistencia"]
	_cambiar(Estado.ATURDIDO)
	_poner_anim("rugido", true)
	sonido.emit("furia")
	sonido.emit("ovacion")
	impacto.emit(global_position, "onda", 0.7)
	cambio.emit()


func _usar_patron() -> void:
	var lejos: bool = absf(rival.global_position.x - global_position.x) > 95.0
	var nombre: String = "aplastar"
	if fase == 2 and (randf() < 0.55 if lejos else randf() < 0.7):
		nombre = "giro"
	_t_patron = randf_range(4.2, 5.6) if fase == 1 else randf_range(3.0, 4.2)
	_t_bloqueo = 0.0
	_salto = false
	_onda = false
	_atacar(nombre)


func _estado_ataque(delta: float) -> void:
	if ataque == "aplastar":
		_paso_aplastar(delta)
		return
	super(delta)
	if ataque == "" and _anim == "giro":
		_agotarse()


func _paso_aplastar(delta: float) -> void:
	if not _salto:
		_frenar(delta, 900.0)
		if _fotograma >= FOTOGRAMA_AIRE:
			_salto = true
			velocity.y = -370.0
			# Cae donde está el jugador al saltar; moverse a tiempo lo evita.
			var dx: float = rival.global_position.x - global_position.x
			var hueco: float = signf(dx) * DISTANCIA_MINIMA
			velocity.x = clampf((dx - hueco) / 0.75, -330.0, 330.0)
			sonido.emit("salto")
		return
	if not _onda:
		if is_on_floor() and velocity.y >= 0.0 and _t_estado > 0.5:
			_onda = true
			_anim_t = float(FOTOGRAMA_CAIDA)
			velocity.x = 0.0
			_golpear_onda()
		else:
			# Sostiene la pose en el aire hasta tocar el suelo.
			_anim_t = minf(_anim_t, float(FOTOGRAMA_CAIDA) - 0.6)
		return
	velocity.x = 0.0
	if _anim_terminada():
		_agotarse()


func _golpear_onda() -> void:
	impacto.emit(global_position, "onda", 1.0)
	sonido.emit("golpe_fuerte")
	if rival == null or not rival.is_on_floor():
		return
	# Si las espadas ya lo alcanzan, la onda no suma un segundo golpe.
	_fotograma = FOTOGRAMA_CAIDA
	if _punto_de_contacto("arma") != Vector2.INF or _punto_de_contacto("arma2") != Vector2.INF:
		return
	if absf(rival.global_position.x - global_position.x) <= RADIO_ONDA:
		rival.recibir(self, Datos.ATAQUES["onda"], rival.global_position + Vector2(0, -12))


func _agotarse() -> void:
	_t_decision = 0.4
	aturdir(1.1 if fase == 1 else 0.85, 0)
	_poner_anim("reposo", true)    # se recupera de pie: es una apertura, no cansancio


func _color_base() -> Color:
	if estado == Estado.ATAQUE and Datos.ATAQUES[ataque].get("imparable", false):
		var p: float = 0.5 + 0.5 * sin(_t_estado * 26.0)
		return Color(1.0, 1.0, 1.0).lerp(Color(2.2, 0.55, 0.45), p)
	return Color(1.16, 0.92, 0.88) if fase == 2 else Color.WHITE
