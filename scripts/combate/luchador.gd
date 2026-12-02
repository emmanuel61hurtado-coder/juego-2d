class_name Luchador
extends CharacterBody2D
## Cuerpo común de todo gladiador: estados, animación, daño e impactos.
## Quien decide qué hacer (teclado o IA) es la subclase, en _decidir().

signal cambio
signal murio(quien: Luchador)
signal impacto(pos: Vector2, tipo: String, fuerza: float)
signal sonido(nombre: String)

enum Estado { LIBRE, ATAQUE, ESQUIVA, BLOQUEO, GOLPEADO, ATURDIDO, MUERTO, FIN }

const CELDA := Vector2(144, 104)
const ORIGEN := Vector2(64, 96)
const GRAVEDAD: float = 980.0
const SALTO: float = -345.0
const MARGEN_PARADA: float = 0.15
const MEMORIA_ENTRADA: float = 0.16

var id: String = "heroe"
var datos: Dictionary = {}
var rival: Luchador = null
var vida: float = 1.0
var resistencia: float = 1.0
var furia: float = 0.0
var mirando: int = 1
var estado: Estado = Estado.LIBRE
var ataque: String = ""
var activo: bool = false            # falso antes y después del combate
var golpes_dados: int = 0
var paradas: int = 0

# Intención de este fotograma; la escribe _decidir().
var mov: float = 0.0
var quiere_bloquear: bool = false

var _pedidos: Dictionary = {}
var _anim: String = ""
var _anim_t: float = 0.0
var _fotograma: int = 0
var _info: Dictionary = {}
var _t_estado: float = 0.0
var _dur_estado: float = 0.0
var _congelado: float = 0.0
var _invulnerable: float = 0.0
var _sin_regen: float = 0.0
var _coyote: float = 0.0
var _ventana_golpeada: int = -1
var _seguidos: int = 0
var _t_seguidos: float = 0.0
var _en_suelo_antes: bool = true
var _paso_antes: int = -1
var _destello: float = 0.0
var _texturas: Array[Texture2D] = []

@onready var _sprite: Sprite2D = $Sprite2D


func preparar(nuevo_id: String) -> void:
	id = nuevo_id
	datos = Datos.LUCHADORES[id]
	_info = Datos.anims(id)
	vida = datos["vida"]
	resistencia = datos["resistencia"]


func _ready() -> void:
	for n in 3:
		_texturas.append(load("res://assets/sprites/%s_%d.png" % [id, n]))
	_sprite.texture = _texturas[0]
	_sprite.hframes = int(_texturas[0].get_width() / CELDA.x)
	_sprite.vframes = int(_texturas[0].get_height() / CELDA.y)
	_poner_anim("reposo")
	_actualizar_vista()


## Cada subclase escribe aquí mov, quiere_bloquear y pedir(...).
func _decidir(_delta: float) -> void:
	pass


## Guarda una orden un instante: si llega un poco antes de poder cumplirse, no se pierde.
func pedir(accion: String) -> void:
	_pedidos[accion] = MEMORIA_ENTRADA


func _tomar(accion: String) -> bool:
	if _pedidos.get(accion, 0.0) > 0.0:
		_pedidos.erase(accion)
		return true
	return false


func _physics_process(delta: float) -> void:
	_destello = maxf(0.0, _destello - delta)
	_sprite.self_modulate = Color(2.6, 2.4, 2.2) if _destello > 0.0 else Color.WHITE
	if _congelado > 0.0:
		_congelado -= delta
		if activo:
			_decidir(delta)
		return
	for k in _pedidos.keys():
		_pedidos[k] -= delta
	_invulnerable = maxf(0.0, _invulnerable - delta)
	_t_seguidos -= delta
	if _t_seguidos <= 0.0:
		_seguidos = 0
	_sin_regen -= delta
	if _sin_regen <= 0.0 and estado != Estado.BLOQUEO and resistencia < datos["resistencia"]:
		resistencia = minf(datos["resistencia"], resistencia + datos["regen"] * delta)
		cambio.emit()
	mov = 0.0
	quiere_bloquear = false
	if activo and estado != Estado.MUERTO:
		_decidir(delta)
	_t_estado += delta
	_coyote = 0.09 if is_on_floor() else _coyote - delta
	if not is_on_floor():
		velocity.y += GRAVEDAD * delta

	match estado:
		Estado.LIBRE: _estado_libre(delta)
		Estado.ATAQUE: _estado_ataque(delta)
		Estado.ESQUIVA: _estado_esquiva()
		Estado.BLOQUEO: _estado_bloqueo(delta)
		Estado.GOLPEADO, Estado.ATURDIDO:
			_frenar(delta, 520.0)
			if _t_estado >= _dur_estado:
				_a_libre()
		Estado.MUERTO, Estado.FIN:
			_frenar(delta, 420.0)

	_avanzar_anim(delta)
	if estado == Estado.ATAQUE:
		_buscar_impacto()
	move_and_slide()
	_separar()
	if is_on_floor() and not _en_suelo_antes:
		sonido.emit("caida")
		impacto.emit(global_position, "polvo", 0.6)
	_en_suelo_antes = is_on_floor()
	_actualizar_vista()


func _frenar(delta: float, cuanto: float) -> void:
	velocity.x = move_toward(velocity.x, 0.0, cuanto * delta)


func _estado_libre(delta: float) -> void:
	_encarar()
	if quiere_bloquear and is_on_floor() and resistencia > 0.0:
		_cambiar(Estado.BLOQUEO)
		_poner_anim("bloqueo")
		return
	if _intentar_accion():
		return
	var meta: float = mov * datos["velocidad"]
	if is_on_floor() and signf(mov) == -mirando:
		meta *= 0.72
	velocity.x = move_toward(velocity.x, meta, (1500.0 if is_on_floor() else 700.0) * delta)
	if _coyote > 0.0 and _tomar("saltar"):
		velocity.y = SALTO
		_coyote = 0.0
		sonido.emit("salto")
		impacto.emit(global_position, "polvo", 0.4)
	if not is_on_floor():
		_poner_anim("salto" if velocity.y < 40.0 else "caida")
	elif absf(velocity.x) > 14.0:
		_poner_anim("correr" if signf(velocity.x) == mirando else "andar_atras")
	else:
		_poner_anim("reposo")


func _encarar() -> void:
	if rival != null and is_on_floor():
		var d: float = rival.global_position.x - global_position.x
		if absf(d) > 4.0:
			mirando = 1 if d > 0.0 else -1
