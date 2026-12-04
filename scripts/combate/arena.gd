extends Node2D
## Escenario: profundidad, público, antorchas, cámara y efectos de impacto.

const ANTORCHAS: Array[int] = [108, 232, 400, 560, 728, 852]
const FACTORES: Dictionary = {"Cielo": 0.15, "Arcos": 0.35, "Gradas": 0.65, "Frente": 1.35}

var seguir: Array[Node2D] = []
var euforia: float = 0.0      # 0 a 1: acelera al público tras un buen golpe

var _base: Dictionary = {}
var _t: float = 0.0
var _temblor: float = 0.0
var _llamas: Array[Sprite2D] = []
var _luces: Array[PointLight2D] = []
var _material_luz := CanvasItemMaterial.new()

@onready var camara: Camera2D = $Camara
@onready var _gradas: Sprite2D = $Gradas
@onready var _efectos: Node2D = $Efectos
@onready var sangre: Node2D = $Sangre


func _ready() -> void:
	_material_luz.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	for n in FACTORES:
		_base[n] = (get_node(n) as Node2D).position.x
	var grad := Gradient.new()
	grad.set_color(0, Color(1, 1, 1, 1))
	grad.set_color(1, Color(0, 0, 0, 0))
	var tex := GradientTexture2D.new()
	tex.gradient = grad
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	tex.width = 256
	tex.height = 256
	var llama: Texture2D = load("res://assets/sprites/llama.png")
	for x in ANTORCHAS:
		var s := Sprite2D.new()
		s.texture = llama
		s.hframes = 6
		s.position = Vector2(x, 191)
		s.material = _material_luz
		$Antorchas.add_child(s)
		_llamas.append(s)
		var l := PointLight2D.new()
		l.texture = tex
		l.color = Color(1.0, 0.62, 0.28)
		l.texture_scale = 1.15
		l.position = Vector2(x, 206)
		$Antorchas.add_child(l)
		_luces.append(l)
		$Antorchas.add_child(_brasas(Vector2(x, 186)))


func _brasas(pos: Vector2) -> CPUParticles2D:
	var p := CPUParticles2D.new()
	p.position = pos
	p.amount = 5
	p.lifetime = 1.4
	p.direction = Vector2.UP
	p.spread = 25.0
	p.gravity = Vector2(6, -18)
	p.initial_velocity_min = 8.0
	p.initial_velocity_max = 18.0
	p.color = Color(1.0, 0.6, 0.2, 0.9)
	p.material = _material_luz
	return p


func _process(delta: float) -> void:
	_t += delta
	euforia = maxf(0.0, euforia - delta * 0.4)
	_gradas.frame = int(_t * lerpf(2.5, 11.0, euforia)) % 4
	for i in _llamas.size():
		_llamas[i].frame = int(_t * 11.0 + i * 2.3) % 6
		_luces[i].energy = 0.85 + 0.10 * sin(_t * 9.0 + i * 1.7) + 0.06 * sin(_t * 23.0 + i)
	_mover_camara(delta)
	for n in FACTORES:
		(get_node(n) as Node2D).position.x = _base[n] + (camara.position.x - 480.0) * (1.0 - FACTORES[n])


func _mover_camara(delta: float) -> void:
	if seguir.is_empty():
		return
	var a: float = seguir[0].global_position.x
	var b: float = seguir[seguir.size() - 1].global_position.x
	# Cerca para lucir a los gladiadores; se abre solo lo justo para que quepan los dos.
	var z: float = clampf(600.0 / (absf(a - b) + 150.0), 1.5, 2.2)
	var suave: float = 1.0 - exp(-5.0 * delta)
	camara.zoom = camara.zoom.lerp(Vector2(z, z), suave)
	var medio: float = 320.0 / camara.zoom.x
	var alto: float = 180.0 / camara.zoom.x
	var meta := Vector2(clampf((a + b) * 0.5, medio + 8.0, 952.0 - medio), minf(308.0 - alto * 0.6, 352.0 - alto))
	camara.position = camara.position.lerp(meta, suave)
	_temblor = maxf(0.0, _temblor - delta * 18.0)
	camara.offset = Vector2(randf_range(-1, 1), randf_range(-1, 1)) * _temblor


func efecto(pos: Vector2, tipo: String, fuerza: float) -> void:
	if tipo == "golpe":
		$Sangre.salpicar(pos, fuerza)
	if tipo == "polvo":
		_particulas(pos, Color(0.78, 0.6, 0.4, 0.75), int(4 + 8 * fuerza), 18.0 + 34.0 * fuerza, -22.0, 0.45, 1.6, false)
		return
	if tipo == "onda":
		_temblor = maxf(_temblor, 5.0 * fuerza)
		euforia = 1.0
		# El polvo cubre justo el tramo que golpea la onda.
		for i in range(-5, 6):
			_particulas(pos + Vector2(i * 15.0 * fuerza, 0), Color(0.82, 0.64, 0.42, 0.9), 5, 70.0, -30.0, 0.5, 2.0, false)
		return
	_temblor = maxf(_temblor, 2.2 * fuerza)
	var tono := Color.WHITE
	if tipo == "golpe":
		_particulas(pos, Color(0.85, 0.66, 0.44), int(8 * fuerza), 95.0, 260.0, 0.4, 1.4, false)
		euforia = minf(1.0, euforia + 0.28 * fuerza)
	else:
		tono = Color(0.75, 0.92, 1.0) if tipo == "parada" else Color(1.0, 0.85, 0.6)
		_particulas(pos, Color(1.0, 0.85, 0.4), int(12 * fuerza), 150.0, 300.0, 0.35, 1.0, true)
		if tipo == "parada":
			euforia = 1.0
	var s := Sprite2D.new()
	s.texture = load("res://assets/sprites/impacto.png")
	s.hframes = 6
	s.position = pos
	s.rotation = randf() * TAU
	s.scale = Vector2.ONE * (0.42 + 0.22 * fuerza)
	s.modulate = tono
	s.material = _material_luz
	_efectos.add_child(s)
	var tw := create_tween()
	tw.tween_property(s, "frame", 5, 0.20)
	tw.tween_callback(s.queue_free)


func _particulas(pos: Vector2, c: Color, n: int, vel: float, grav: float, vida: float, tam: float, brilla: bool) -> void:
	var p := CPUParticles2D.new()
	p.position = pos
	p.one_shot = true
	p.explosiveness = 0.95
	p.amount = maxi(1, n)
	p.lifetime = vida
	p.direction = Vector2.UP
	p.spread = 80.0 if grav < 0.0 else 180.0
	p.gravity = Vector2(0, grav)
	p.initial_velocity_min = vel * 0.35
	p.initial_velocity_max = vel
	p.scale_amount_min = tam * 0.6
	p.scale_amount_max = tam * 1.5
	p.color = c
	if brilla:
		p.material = _material_luz
	_efectos.add_child(p)
	p.finished.connect(p.queue_free)
	p.emitting = true
