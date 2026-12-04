class_name Luchador
extends CharacterBody2D
## Cuerpo común de todo gladiador: estados, animación, daño e impactos.
## Quien decide qué hacer (teclado o IA) es la subclase, en _decidir().

signal cambio
signal murio(quien: Luchador)
signal impacto(pos: Vector2, tipo: String, fuerza: float)
signal sonido(nombre: String)

enum Estado { LIBRE, ATAQUE, ESQUIVA, BLOQUEO, GOLPEADO, ATURDIDO, MUERTO, FIN }

const GRAVEDAD: float = 980.0
const SALTO: float = -345.0
const MARGEN_PARADA: float = 0.15
const DISTANCIA_MINIMA: float = 46.0   # entre cuerpos: evita que se monten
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
var _nivel_hoja: int = 0     # nivel de daño de la hoja cargada (solo una a la vez)
var _capas: Array[Sprite2D] = []     # piezas de equipo dibujadas encima

@onready var _sprite: Sprite2D = $Sprite2D


## bonos: multiplicadores de mejoras, equipo o dificultad (vida, fuerza, defensa, parada).
func preparar(nuevo_id: String, bonos: Dictionary = {}) -> void:
	id = nuevo_id
	datos = Datos.LUCHADORES[id].duplicate(true)
	datos["vida"] = roundf(datos["vida"] * bonos.get("vida", 1.0))
	datos["fuerza"] *= bonos.get("fuerza", 1.0)
	datos["defensa"] = bonos.get("defensa", 0.0)
	datos["parada"] = MARGEN_PARADA + bonos.get("parada", 0.0)
	datos["equipo"] = bonos.get("equipo", {})
	_info = Datos.anims(id)
	vida = datos["vida"]
	resistencia = datos["resistencia"]


func _ready() -> void:
	_sprite.texture = load(_ruta_hoja(0))
	var hoja: Dictionary = Datos.hoja()
	_sprite.hframes = int(hoja["columnas"])
	_sprite.vframes = int(_sprite.texture.get_height() / float(hoja["celda"][1]))
	_sprite.scale = Vector2.ONE / float(hoja["escala"])
	_sprite.material = Datos.material_equipo(id, datos["equipo"])
	for ruta in Datos.capas_equipo(id, datos["equipo"]):
		var capa := Sprite2D.new()
		capa.texture = load(ruta)
		capa.centered = false
		capa.hframes = _sprite.hframes
		capa.vframes = _sprite.vframes
		capa.scale = _sprite.scale
		_sprite.add_child(capa)
		capa.scale = Vector2.ONE      # hereda la escala del cuerpo
		_capas.append(capa)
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
	_sprite.self_modulate = Color(2.6, 2.4, 2.2) if _destello > 0.0 else _color_base()
	for capa in _capas:
		capa.self_modulate = _sprite.self_modulate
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


## Tinte normal del cuerpo; un jefe lo usa para avisar.
func _color_base() -> Color:
	return Color.WHITE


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


func _intentar_accion() -> bool:
	if is_on_floor() and _tomar("esquivar") and _gastar(18.0):
		_esquivar()
		return true
	if is_on_floor() and furia >= 100.0 and _tomar("especial"):
		furia = 0.0
		cambio.emit()
		sonido.emit("furia")
		return _atacar("especial")
	if _tomar("fuerte"):
		return _atacar("fuerte" if is_on_floor() else "aereo")
	if _tomar("rapido"):
		return _atacar("rapido1" if is_on_floor() else "aereo")
	return false


## Atacar y esquivar no cansan. La resistencia solo es la guardia: se gasta bloqueando.
func _gastar(_coste: float) -> bool:
	return true


func _atacar(nombre: String) -> bool:
	if not _gastar(Datos.ATAQUES[nombre]["coste"]):
		return false
	if is_on_floor():
		if mov != 0.0 and (rival == null or absf(rival.global_position.x - global_position.x) > 70.0):
			mirando = 1 if mov > 0.0 else -1
		else:
			_encarar()
	ataque = nombre
	_ventana_golpeada = -1
	_cambiar(Estado.ATAQUE)
	_poner_anim(nombre, true)
	return true


func _ventanas() -> Array:
	return Datos.ATAQUES[ataque].get("ventanas", [_info[ataque]["activo"]])


func _estado_ataque(delta: float) -> void:
	var d: Dictionary = Datos.ATAQUES[ataque]
	var v: Array = _ventanas()
	var ini: int = int(v[0][0])
	var fin: int = int(v[v.size() - 1][1])
	if is_on_floor():
		var avanza: bool = _fotograma >= ini - 1 and _fotograma <= fin and not _pegado()
		velocity.x = move_toward(velocity.x, mirando * d["avance"] if avanza else 0.0, 1400.0 * delta)
	# Tras la ventana activa se puede encadenar o salir esquivando.
	if _fotograma > fin:
		if is_on_floor() and _tomar("esquivar") and _gastar(18.0):
			_esquivar()
			return
		if d["sigue"] != "" and _tomar("rapido"):
			_atacar(d["sigue"])
			return
		if ataque.begins_with("rapido") and _tomar("fuerte"):
			_atacar("fuerte")
			return
	if ataque == "aereo" and is_on_floor() and _t_estado > 0.1:
		_a_libre()
	elif _anim_terminada():
		_a_libre()


func _esquivar() -> void:
	var dir: int = int(signf(mov)) if mov != 0.0 else -mirando
	mirando = dir
	velocity.x = dir * 290.0
	_invulnerable = 0.30
	_cambiar(Estado.ESQUIVA)
	_poner_anim("esquiva", true)
	sonido.emit("esquiva")
	impacto.emit(global_position, "polvo", 0.8)


func _estado_esquiva() -> void:
	velocity.x = mirando * lerpf(290.0, 120.0, clampf(_t_estado / 0.4, 0.0, 1.0))
	if _anim_terminada():
		velocity.x *= 0.4
		_a_libre()


func _estado_bloqueo(delta: float) -> void:
	_encarar()
	_frenar(delta, 900.0)
	if _anim == "bloqueo_golpe" and _anim_terminada():
		_poner_anim("bloqueo")
	if is_on_floor() and _tomar("esquivar") and _gastar(18.0):
		_esquivar()
	elif not quiere_bloquear and _t_estado > 0.10:
		_a_libre()


func _a_libre() -> void:
	ataque = ""
	_cambiar(Estado.LIBRE)


func _cambiar(e: Estado) -> void:
	estado = e
	_t_estado = 0.0


# --- Impactos -----------------------------------------------------------------

func rect_cuerpo() -> Rect2:
	var alto: float = datos["alto"]
	if estado == Estado.ESQUIVA:
		alto *= 0.6
	return Rect2(global_position.x - 10.0, global_position.y - alto, 20.0, alto)


## Posición real del arma en el fotograma dado, en coordenadas de mundo.
func segmento_arma(f: int, cual: String = "arma") -> PackedVector2Array:
	var s: Array = _info[ataque][cual][f]
	return PackedVector2Array([
		global_position + Vector2(s[0] * mirando, s[1]),
		global_position + Vector2(s[2] * mirando, s[3])])


## Recorre el barrido del arma entre el fotograma anterior y el actual. Solo hay
## golpe si ese barrido toca de verdad el cuerpo del rival.
func _buscar_impacto() -> void:
	if rival == null or rival.estado == Estado.MUERTO:
		return
	var v: Array = _ventanas()
	for i in v.size():
		if i <= _ventana_golpeada or _fotograma < int(v[i][0]) or _fotograma > int(v[i][1]):
			continue
		for cual in ["arma", "arma2"]:
			if not _info[ataque].has(cual):
				continue
			var punto: Vector2 = _punto_de_contacto(cual)
			if punto != Vector2.INF:
				_ventana_golpeada = i
				rival.recibir(self, Datos.ATAQUES[ataque], punto)
				return


func _punto_de_contacto(cual: String) -> Vector2:
	var detras: bool = signf(rival.global_position.x - global_position.x) != mirando
	if detras and not Datos.ATAQUES[ataque].get("alrededor", false):
		return Vector2.INF
	var a: PackedVector2Array = segmento_arma(maxi(0, _fotograma - 1), cual)
	var b: PackedVector2Array = segmento_arma(_fotograma, cual)
	var cuerpo: Rect2 = rival.rect_cuerpo().grow(1.5)
	for k in 6:
		var t: float = k / 5.0
		var p0: Vector2 = a[0].lerp(b[0], t)
		var p1: Vector2 = a[1].lerp(b[1], t)
		for q in 10:
			var punto: Vector2 = p0.lerp(p1, 0.1 + 0.1 * q)
			if cuerpo.has_point(punto):
				return punto
	return Vector2.INF


func recibir(quien: Luchador, d: Dictionary, punto: Vector2) -> void:
	if estado == Estado.MUERTO or estado == Estado.FIN or _invulnerable > 0.0:
		return
	var dano: float = d["dano"] * quien.datos["fuerza"] * (1.0 - datos["defensa"])
	var hacia: int = 1 if global_position.x > quien.global_position.x else -1
	if estado == Estado.BLOQUEO and mirando == -hacia and not d.get("imparable", false):
		_recibir_bloqueando(quien, d, dano, punto, hacia)
		return
	vida = maxf(0.0, vida - dano)
	quien.golpes_dados += 1
	quien._sumar_furia(dano * 1.1)
	_sumar_furia(dano * 0.6)
	_destello = 0.07
	var pesado: bool = dano >= 14.0
	var pausa: float = 0.13 if pesado else 0.07
	_congelado = pausa
	quien._congelado = pausa
	impacto.emit(punto, "golpe", 1.6 if pesado else 1.0)
	sonido.emit("golpe_fuerte" if pesado else "golpe")
	if vida <= 0.0:
		_morir(hacia)
		return
	_seguidos += 1
	_t_seguidos = 1.0
	# Un combatiente firme no pierde su golpe fuerte por un ataque ligero.
	var aguanta: bool = datos["firme"] and estado == Estado.ATAQUE and ((ataque == "fuerte" and not pesado) or Datos.ATAQUES[ataque].get("patron", false))
	if not aguanta:
		velocity.x = hacia * d["empuje"]
		ataque = ""
		mirando = -hacia
		_dur_estado = d["aturde"]
		_cambiar(Estado.GOLPEADO)
		_poner_anim("golpeado", true)
	if _seguidos >= 5 and not aguanta:       # nadie queda atrapado en un encadenado sin fin
		_invulnerable = 0.7
		_seguidos = 0
		velocity.x = hacia * 260.0
	cambio.emit()


func _recibir_bloqueando(quien: Luchador, d: Dictionary, dano: float, punto: Vector2, hacia: int) -> void:
	if _t_estado <= datos["parada"]:
		paradas += 1
		_sumar_furia(18.0)
		quien.aturdir(1.0, -hacia)
		_congelado = 0.12
		quien._congelado = 0.12
		impacto.emit(punto, "parada", 1.4)
		sonido.emit("parada")
		return
	vida = maxf(1.0, vida - dano * 0.1)
	_congelado = 0.05
	quien._congelado = 0.05
	velocity.x = hacia * d["empuje"] * 0.6
	impacto.emit(punto, "bloqueo", 1.0)
	sonido.emit("bloqueo")
	# Bloquear no cansa; solo un golpe que rompe guardias la abre un momento.
	if d["rompe"] >= 2.0:
		aturdir(0.7, hacia)
	else:
		_poner_anim("bloqueo_golpe", true)
	cambio.emit()


func aturdir(cuanto: float, hacia: int) -> void:
	if estado == Estado.MUERTO:
		return
	ataque = ""
	_dur_estado = cuanto
	velocity.x = hacia * 90.0
	_cambiar(Estado.ATURDIDO)
	_poner_anim("golpeado", true)


func _morir(hacia: int) -> void:
	mirando = -hacia
	ataque = ""
	velocity.x = hacia * 120.0
	_cambiar(Estado.MUERTO)
	_poner_anim("muerte", true)
	cambio.emit()
	murio.emit(self)


func _sumar_furia(x: float) -> void:
	furia = clampf(furia + x, 0.0, 100.0)
	cambio.emit()


## Cierra el combate: sin órdenes y con la pose indicada.
func terminar(anim: String) -> void:
	activo = false
	if estado != Estado.MUERTO:
		ataque = ""
		_cambiar(Estado.FIN)
		_poner_anim(anim, true)


func curar(parte: float) -> void:
	vida = minf(datos["vida"], vida + datos["vida"] * parte)
	resistencia = datos["resistencia"]
	cambio.emit()


# --- Animación ----------------------------------------------------------------

func _poner_anim(nombre: String, reiniciar: bool = false) -> void:
	if _anim == nombre and not reiniciar:
		return
	_anim = nombre
	_anim_t = 0.0
	_fotograma = 0


func _avanzar_anim(delta: float) -> void:
	var a: Dictionary = _info[_anim]
	_anim_t += delta * float(a["fps"])
	var n: int = int(a["n"])
	_fotograma = int(_anim_t) % n if a["bucle"] else mini(int(_anim_t), n - 1)
	if _anim == "correr" and _fotograma % 8 == 1 and _paso_antes != _fotograma:
		sonido.emit("paso")
		impacto.emit(global_position, "polvo", 0.25)
	if _anim == ataque and ataque != "" and _paso_antes != _fotograma:
		for v in _ventanas():
			if _fotograma == int(v[0]) - 1:
				sonido.emit("tajo_fuerte" if ataque == "fuerte" else "tajo")
	_paso_antes = _fotograma


func _anim_terminada() -> bool:
	return not _info[_anim]["bucle"] and _anim_t >= float(_info[_anim]["n"])


func _ruta_hoja(n: int) -> String:
	return "res://assets/sprites/%s_%d.png" % [id, n]


func _actualizar_vista() -> void:
	var r: float = vida / float(datos["vida"])
	var n: int = 0 if r > 0.66 else (1 if r > 0.33 else 2)
	if n != _nivel_hoja:     # cambia de hoja solo al cruzar un umbral de daño
		_nivel_hoja = n
		_sprite.texture = load(_ruta_hoja(n))
	var cols: int = _sprite.hframes
	_sprite.frame_coords = Vector2i(_fotograma % cols, int(_info[_anim]["fila"]) + _fotograma / cols)
	_sprite.flip_h = mirando < 0
	var h: Dictionary = Datos.hoja()
	var ox: float = h["origen"][0]
	_sprite.offset = Vector2(-ox if mirando > 0 else ox - float(h["celda"][0]), -float(h["origen"][1]))
	for capa in _capas:
		capa.frame_coords = _sprite.frame_coords
		capa.flip_h = _sprite.flip_h
		capa.offset = _sprite.offset
	queue_redraw()


func _draw() -> void:
	var alto: float = clampf(1.0 - (308.0 - global_position.y) / 140.0, 0.4, 1.0)
	draw_set_transform(Vector2(0, 308.0 - global_position.y), 0.0, Vector2(1.0, 0.2))
	draw_circle(Vector2.ZERO, 17.0 * alto, Color(0.05, 0.02, 0.03, 0.5 * alto))


## Dos gladiadores en el suelo no se atraviesan (rodando sí se puede pasar).
func _separar() -> void:
	if rival == null or estado == Estado.ESQUIVA or rival.estado == Estado.ESQUIVA:
		return
	if estado == Estado.MUERTO or rival.estado == Estado.MUERTO:
		return
	var d: Vector2 = global_position - rival.global_position
	if absf(d.x) < DISTANCIA_MINIMA and absf(d.y) < 40.0:
		var lado: float = signf(d.x) if d.x != 0.0 else float(-mirando)
		global_position.x = clampf(global_position.x + lado * (DISTANCIA_MINIMA - absf(d.x)) * 0.5, 60.0, 900.0)


func _pegado() -> bool:
	return rival != null and absf(rival.global_position.x - global_position.x) <= DISTANCIA_MINIMA + 2.0
