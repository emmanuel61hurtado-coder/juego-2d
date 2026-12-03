class_name Estilo
## Paleta, tipografía y botones comunes: negro, bronce, rojo oscuro y dorado.

const NEGRO := Color(0.055, 0.035, 0.04, 0.94)
const BRONCE := Color("a86a24")
const ORO := Color("f0c850")
const CLARO := Color("f4ead0")
const TENUE := Color("ac9a78")
const ROJO := Color("b02c26")

static var _fuente: SystemFont


static func fuente() -> SystemFont:
	if _fuente == null:
		_fuente = SystemFont.new()
		_fuente.font_names = PackedStringArray(["Trajan Pro", "Palatino Linotype", "Book Antiqua", "Georgia", "serif"])
		_fuente.font_weight = 700
	return _fuente


static func caja(fondo: Color, borde: Color, ancho: int = 1) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = fondo
	s.border_color = borde
	s.set_border_width_all(ancho)
	s.set_content_margin_all(5)
	s.content_margin_left = 14
	s.content_margin_right = 14
	s.anti_aliasing = false
	return s


static func etiqueta(texto: String, tam: int, color: Color = CLARO) -> Label:
	var l := Label.new()
	l.text = texto
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_override("font", fuente())
	l.add_theme_font_size_override("font_size", tam)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color(0.05, 0.02, 0.03))
	l.add_theme_constant_override("outline_size", 4)
	return l


static func boton(texto: String, al_pulsar: Callable) -> Button:
	var b := Button.new()
	b.text = texto
	b.custom_minimum_size = Vector2(170, 24)
	b.add_theme_font_override("font", fuente())
	b.add_theme_font_size_override("font_size", 12)
	b.add_theme_color_override("font_color", TENUE)
	b.add_theme_color_override("font_focus_color", ORO)
	b.add_theme_color_override("font_hover_color", ORO)
	b.add_theme_stylebox_override("normal", caja(NEGRO, Color("4a2a10")))
	b.add_theme_stylebox_override("hover", caja(Color("3a0c10"), BRONCE))
	b.add_theme_stylebox_override("pressed", caja(Color("5c1218"), ORO))
	b.add_theme_stylebox_override("focus", caja(Color("3a0c10"), ORO))
	b.pressed.connect(func() -> void:
		Audio.efecto("clic")
		al_pulsar.call())
	b.focus_entered.connect(func() -> void: Audio.efecto("mover"))
	b.mouse_entered.connect(b.grab_focus)
	return b


## Primer fotograma de reposo de un gladiador, a la altura pedida.
static func retrato(id: String, alto: float, equipo: Dictionary = {}) -> TextureRect:
	var h: Dictionary = Datos.hoja()
	var a := AtlasTexture.new()
	a.atlas = load("res://assets/sprites/%s_0.png" % id)
	var celda := Vector2(h["celda"][0], h["celda"][1])
	var s: float = h["escala"]
	# Recorta el aire de la celda para que el gladiador llene el retrato.
	a.region = Rect2(Vector2(32 * s, celda.y * float(Datos.anims(id)["reposo"]["fila"]) + 20 * s), Vector2(88 * s, 80 * s))
	var r := TextureRect.new()
	r.texture = a
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	r.custom_minimum_size = Vector2(alto * 88.0 / 80.0, alto)
	r.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	r.material = Datos.material_equipo(id, equipo)
	for ruta in Datos.capas_equipo(id, equipo):
		var pieza := AtlasTexture.new()
		pieza.atlas = load(ruta)
		pieza.region = a.region
		var t := TextureRect.new()
		t.texture = pieza
		t.expand_mode = r.expand_mode
		t.stretch_mode = r.stretch_mode
		t.texture_filter = r.texture_filter
		t.set_anchors_preset(Control.PRESET_FULL_RECT)
		r.add_child(t)
	return r


## Panel centrado con marco doble. Devuelve la columna donde se agregan hijos.
static func panel(padre: Node) -> VBoxContainer:
	var centro := CenterContainer.new()
	centro.set_anchors_preset(Control.PRESET_FULL_RECT)
	padre.add_child(centro)
	var marco := PanelContainer.new()
	var s: StyleBoxFlat = caja(NEGRO, BRONCE, 2)
	s.set_content_margin_all(18)
	s.content_margin_left = 30
	s.content_margin_right = 30
	marco.add_theme_stylebox_override("panel", s)
	centro.add_child(marco)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	marco.add_child(col)
	return col
