extends Control
## Elegir gladiador antes de pelear; en la pelea rápida también se elige el rival.
## La tienda usa el mismo selector con modo = "tienda".

const ORDEN: Array[String] = ["heroe", "provocator", "retiarius", "murmillo", "dimachaerus"]

var modo: String = "libertad"
var _yo: int = 0
var _otro: int = 1
var _columna: VBoxContainer
var _cuerpo: VBoxContainer
var _bolsa: Label


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	modo = EstadoJuego.partida.get("modo", "libertad")
	_yo = maxi(0, ORDEN.find(EstadoJuego.elegido))
	var fondo := ColorRect.new()
	fondo.color = Color(0.05, 0.03, 0.04)
	fondo.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(fondo)
	_columna = Estilo.panel(self)
	_columna.add_theme_constant_override("separation", 3)
	(_columna.get_parent() as PanelContainer).get_theme_stylebox("panel").set_content_margin_all(10)
	_dibujar()


func _dibujar() -> void:
	for h in _columna.get_children():
		h.queue_free()
	var titulo: String = "TIENDA DEL LUDUS" if modo == "tienda" else Datos.MODOS[modo]["nombre"].to_upper()
	_columna.add_child(Estilo.etiqueta(titulo, 18, Estilo.ORO))
	_bolsa = Estilo.etiqueta("Bolsa: %d denarios" % EstadoJuego.monedas, 11, Estilo.ORO)
	_columna.add_child(_bolsa)
	var fila := HBoxContainer.new()
	fila.add_theme_constant_override("separation", 22)
	fila.alignment = BoxContainer.ALIGNMENT_CENTER
	_columna.add_child(fila)
	fila.add_child(_ficha("TU GLADIADOR", ORDEN[_yo], func(d: int) -> void: _yo = wrapi(_yo + d, 0, ORDEN.size()), true))
	if modo == "rapida":
		fila.add_child(_ficha("RIVAL", ORDEN[_otro], func(d: int) -> void: _otro = wrapi(_otro + d, 0, ORDEN.size()), false))
	_cuerpo = VBoxContainer.new()
	_cuerpo.add_theme_constant_override("separation", 1)
	_columna.add_child(_cuerpo)
	if modo == "tienda":
		_tienda(ORDEN[_yo])
	var botones := HBoxContainer.new()
	botones.alignment = BoxContainer.ALIGNMENT_CENTER
	botones.add_theme_constant_override("separation", 8)
	_columna.add_child(botones)
	var primero: Button
	if modo != "tienda":
		primero = Estilo.boton("¡A la arena!", _pelear)
		botones.add_child(primero)
		botones.add_child(Estilo.boton("Tienda", _ir_tienda))
	var volver: Button = Estilo.boton("Volver", _volver)
	botones.add_child(volver)
	(primero if primero != null else volver).grab_focus.call_deferred()


func _ficha(rotulo: String, id: String, cambiar: Callable, mio: bool) -> VBoxContainer:
	var c := VBoxContainer.new()
	c.add_theme_constant_override("separation", 2)
	c.add_child(Estilo.etiqueta(rotulo, 9, Estilo.TENUE))
	var foto: TextureRect = Estilo.retrato(id, 56 if modo == "tienda" else 96)
	if mio:
		foto.material = Datos.material_equipo(id, EstadoJuego.equipo(id))
	c.add_child(foto)
	var d: Dictionary = Datos.LUCHADORES[id]
	c.add_child(Estilo.etiqueta(d["nombre"], 13, Estilo.CLARO))
	c.add_child(Estilo.etiqueta(d["clase"].split(",")[0], 9, Estilo.TENUE))
	var b: Dictionary = EstadoJuego.bonos(id) if mio else {"vida": 1.0, "fuerza": 1.0, "defensa": 0.0}
	c.add_child(Estilo.etiqueta("Vida %d   Fuerza %d%%   Defensa %d%%" % [
		roundi(d["vida"] * b["vida"]), roundi(d["fuerza"] * b["fuerza"] * 100.0), roundi(b["defensa"] * 100.0)], 9))
	var flechas := HBoxContainer.new()
	flechas.alignment = BoxContainer.ALIGNMENT_CENTER
	for paso in [-1, 1]:
		var f: Button = Estilo.boton("◀" if paso < 0 else "▶", func() -> void:
			cambiar.call(paso)
			_dibujar())
		f.custom_minimum_size = Vector2(36, 20)
		flechas.add_child(f)
	c.add_child(flechas)
	return c


func _tienda(id: String) -> void:
	var filas: Array = [["vida", "Entrenar vida (+8 %)"], ["fuerza", "Entrenar fuerza (+6 %)"],
		["arma", "Armas"], ["armadura", "Armaduras"], ["escudo", "Escudos"]]
	for f in filas:
		var que: String = f[0]
		var n: int = EstadoJuego.nivel(id, que)
		var p: int = EstadoJuego.precio(id, que)
		var tiene: String
		if que in EstadoJuego.ATRIBUTOS:
			tiene = "Nivel %d de %d" % [n, Datos.MEJORA_MAX]
		else:
			tiene = Datos.TIENDA[que][n - 1]["nombre"] if n > 0 else "Sin mejorar"
		var sig: String = "" if p < 0 or que in EstadoJuego.ATRIBUTOS else "  →  " + Datos.TIENDA[que][n]["nombre"]
		var fila := HBoxContainer.new()
		fila.add_theme_constant_override("separation", 8)
		var txt: Label = Estilo.etiqueta("%s:  %s%s" % [f[1], tiene, sig], 9)
		txt.custom_minimum_size.x = 330
		txt.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		fila.add_child(txt)
		var b: Button = Estilo.boton("Completo" if p < 0 else "%d denarios" % p, func() -> void:
			if EstadoJuego.comprar(id, que):
				Audio.efecto("parada")
			else:
				Audio.efecto("bloqueo")
			_dibujar())
		b.custom_minimum_size = Vector2(96, 16)
		b.add_theme_font_size_override("font_size", 10)
		b.disabled = p < 0 or EstadoJuego.monedas < p
		fila.add_child(b)
		_cuerpo.add_child(fila)


func _pelear() -> void:
	EstadoJuego.elegido = ORDEN[_yo]
	EstadoJuego.guardar()
	EstadoJuego.partida = {"modo": modo, "jugador": ORDEN[_yo]}
	if modo == "rapida":
		EstadoJuego.partida["rivales"] = [ORDEN[_otro]]
	get_tree().change_scene_to_file("res://scenes/combate.tscn")


func _volver() -> void:
	var antes: String = EstadoJuego.partida.get("volver", "")
	if modo == "tienda" and antes != "":
		EstadoJuego.partida = {"modo": antes}
		get_tree().reload_current_scene()
	else:
		get_tree().change_scene_to_file("res://scenes/menu.tscn")


func _ir_tienda() -> void:
	EstadoJuego.elegido = ORDEN[_yo]
	EstadoJuego.partida = {"modo": "tienda", "volver": modo}
	get_tree().reload_current_scene()
