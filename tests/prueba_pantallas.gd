extends Node
## Abre cada pantalla, compra en la tienda y pelea con otro gladiador. Restaura el guardado.
## godot --path . res://tests/prueba_pantallas.tscn -- carpeta_de_capturas

var _dir: String = ""
var _previo: String = ""
var _fallos: int = 0


func _ready() -> void:
	var a: PackedStringArray = OS.get_cmdline_user_args()
	_dir = a[0] if a.size() > 0 else ""
	if FileAccess.file_exists(EstadoJuego.RUTA):
		_previo = FileAccess.get_file_as_string(EstadoJuego.RUTA)
	EstadoJuego.monedas = 1000
	EstadoJuego.libertad = true
	EstadoJuego.niveles = {}
	await _ver("res://scenes/menu.tscn", "menu", {})
	await _ver("res://scenes/seleccion.tscn", "libertad", {"modo": "libertad"})
	await _ver("res://scenes/seleccion.tscn", "rapida", {"modo": "rapida"})
	_asegurar(EstadoJuego.comprar("retiarius", "arma"), "comprar un arma")
	_asegurar(EstadoJuego.comprar("retiarius", "vida"), "entrenar vida")
	_asegurar(EstadoJuego.monedas == 1000 - 120 - 70, "la compra cobra lo justo (%d)" % EstadoJuego.monedas)
	var b: Dictionary = EstadoJuego.bonos("retiarius")
	_asegurar(is_equal_approx(b["fuerza"], 1.10) and is_equal_approx(b["vida"], 1.08), "las mejoras dan sus bonos")
	EstadoJuego.monedas = 10
	_asegurar(not EstadoJuego.comprar("retiarius", "escudo"), "sin dinero no se compra")
	EstadoJuego.monedas = 1000
	EstadoJuego.elegido = "retiarius"
	await _ver("res://scenes/seleccion.tscn", "tienda", {"modo": "tienda"})
	for k in 4:     # el equipo comprado se ve en el gladiador
		EstadoJuego.niveles["murmillo"] = {"arma": k, "armadura": k, "escudo": k}
		EstadoJuego.elegido = "murmillo"
		await _ver("res://scenes/seleccion.tscn", "equipo_%d" % k, {"modo": "libertad"})
	EstadoJuego.elegido = "retiarius"
	await _ver("res://scenes/combate.tscn", "corona_retiarius", {"modo": "corona", "jugador": "retiarius"}, 4.0)
	var c: Node = get_child(0).get_child(0)
	_asegurar(c.jugador.id == "retiarius" and c.rival.id == "murmillo", "la Corona usa al gladiador elegido")
	_asegurar(c.rival.datos["vida"] > Datos.LUCHADORES["murmillo"]["vida"], "la Corona endurece a los rivales")
	while not c._peleando:     # el premio solo se paga con el combate en marcha
		await get_tree().process_frame
	c.rival.activo = false
	c.rival._a_libre()     # sin guardia: el golpe debe derribarlo
	c.rival.vida = 1.0
	c.rival.recibir(c.jugador, Datos.ATAQUES["fuerte"], c.rival.global_position)
	await get_tree().create_timer(0.5).timeout
	_asegurar(EstadoJuego.monedas == 1000 + 120, "vencer en la Corona paga doble (%d)" % EstadoJuego.monedas)
	var f: FileAccess = FileAccess.open(EstadoJuego.RUTA, FileAccess.WRITE)
	f.store_string(_previo)
	f.close()
	print("PANTALLAS: %d fallos" % _fallos)
	get_tree().quit(_fallos)


func _asegurar(ok: bool, m: String) -> void:
	if not ok:
		_fallos += 1
	print(("PASA: " if ok else "FALLA: ") + m)


func _ver(ruta: String, nombre: String, partida: Dictionary, espera: float = 0.6) -> void:
	for h in get_children():
		h.free()
	EstadoJuego.partida = partida
	var capa := CanvasLayer.new()
	add_child(capa)
	capa.add_child((load(ruta) as PackedScene).instantiate())
	await get_tree().create_timer(espera).timeout
	if _dir != "":
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_dir, nombre])
