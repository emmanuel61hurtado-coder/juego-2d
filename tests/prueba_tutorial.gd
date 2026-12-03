extends Node
## Completa el tutorial pulsando las teclas como lo haría una persona.
## godot --headless --fixed-fps 60 --path . res://tests/prueba_tutorial.tscn

var _t: Node2D
var _previo: String = "{}"
var _tiempo: float = 0.0


func _ready() -> void:
	if FileAccess.file_exists(EstadoJuego.RUTA):
		_previo = FileAccess.get_file_as_string(EstadoJuego.RUTA)
	_t = (load("res://scenes/tutorial.tscn") as PackedScene).instantiate()
	add_child(_t)


func _toque(a: String) -> void:
	Input.action_press(a)
	await get_tree().physics_frame
	await get_tree().physics_frame
	Input.action_release(a)


func _physics_process(delta: float) -> void:
	_tiempo += delta
	if _t._paso >= _t.PASOS.size() or _tiempo > 90.0:
		_fin()
		return
	var p: String = _t.PASOS[_t._paso][2]
	var c: Luchador = _t.companero
	var dx: float = c.position.x - _t.jugador.position.x
	Input.action_release("mover_derecha")
	if p == "mover" or ((p == "bloqueo" or p == "parada" or p == "fuerte" or p == "combo") and dx > 60.0):
		Input.action_press("mover_derecha")
		return
	match p:
		"saltar": _toque("saltar")
		"combo", "fuerte", "furia", "esquiva":
			if Engine.get_physics_frames() % 9 == 0:
				_toque({"combo": "ataque_rapido", "fuerte": "ataque_fuerte", "furia": "especial", "esquiva": "esquivar"}[p])
		"bloqueo": Input.action_press("bloquear")
		"parada":
			Input.action_release("bloquear")
			if c.estado == Luchador.Estado.ATAQUE and c.ataque == "fuerte" and c._fotograma == 10:
				_toque("bloquear")


var _hecho: bool = false


func _fin() -> void:
	if _hecho:
		return
	_hecho = true
	print("TUTORIAL: paso %d de %d en %.1f s" % [mini(_t._paso, _t.PASOS.size()), _t.PASOS.size(), _tiempo])
	var f: FileAccess = FileAccess.open(EstadoJuego.RUTA, FileAccess.WRITE)
	f.store_string(_previo)
	f.close()
	get_tree().quit()
