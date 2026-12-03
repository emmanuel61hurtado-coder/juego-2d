extends Node2D
## Sangre con física: gotas que vuelan, caen y manchan la arena; charcos bajo los caídos.
## Las manchas quedan durante el combate; las más viejas se borran pasado un límite.

const SUELO: float = 308.0
const GRAVEDAD: float = 900.0
const MAX_MANCHAS: int = 500

var _gotas: Array[Dictionary] = []
var _manchas: Array[Dictionary] = []
var _charcos: Array[Dictionary] = []
var _vuelo := Node2D.new()     # las gotas en el aire se dibujan delante de los luchadores


func _ready() -> void:
	_vuelo.z_index = 5
	_vuelo.draw.connect(_dibujar_vuelo)
	add_child(_vuelo)


## dir: hacia dónde sale despedida (+1 derecha, -1 izquierda, 0 ambos lados).
func salpicar(pos: Vector2, fuerza: float, dir: float = 0.0) -> void:
	for i in int(10 + 14 * fuerza):
		var lado: float = dir if dir != 0.0 else (1.0 if randf() < 0.5 else -1.0)
		var vel := Vector2(lado * randf_range(30.0, 190.0) * fuerza, randf_range(-230.0, -20.0) * fuerza)
		_gotas.append({"p": pos + Vector2(randf_range(-3, 3), randf_range(-3, 3)), "v": vel,
			"t": randf_range(0.8, 2.2), "piso": SUELO + randf_range(-5.0, 16.0)})


func charco(pos: Vector2) -> void:
	_charcos.append({"p": Vector2(pos.x, SUELO + 3.0), "r": 2.0, "meta": randf_range(20.0, 28.0)})


func _process(delta: float) -> void:
	var siguen: Array[Dictionary] = []
	for g in _gotas:
		g["v"].y += GRAVEDAD * delta
		g["p"] += g["v"] * delta
		if g["p"].y >= g["piso"]:
			_manchas.append({"p": Vector2(g["p"].x, g["piso"]), "r": g["t"] * randf_range(0.8, 1.6),
				"c": Color(randf_range(0.30, 0.48), 0.02, 0.03, randf_range(0.6, 0.9))})
		else:
			siguen.append(g)
	_gotas = siguen
	if _manchas.size() > MAX_MANCHAS:
		_manchas = _manchas.slice(_manchas.size() - MAX_MANCHAS)
	for c in _charcos:
		c["r"] = move_toward(c["r"], c["meta"], delta * 6.0)
	queue_redraw()
	_vuelo.queue_redraw()


func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.32))
	for c in _charcos:
		var p := Vector2(c["p"].x, c["p"].y / 0.32)
		draw_circle(p, c["r"], Color(0.22, 0.01, 0.02, 0.92))
		draw_circle(p + Vector2(-c["r"] * 0.25, -c["r"] * 0.3), c["r"] * 0.45, Color(0.5, 0.05, 0.06, 0.6))
	for m in _manchas:
		draw_circle(Vector2(m["p"].x, m["p"].y / 0.32), m["r"], m["c"])


func _dibujar_vuelo() -> void:
	for g in _gotas:
		var largo: Vector2 = g["v"] * 0.012
		_vuelo.draw_line(g["p"], g["p"] - largo, Color(0.62, 0.04, 0.05), maxf(1.0, g["t"] * 0.9))
