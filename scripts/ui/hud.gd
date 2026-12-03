extends CanvasLayer
## Barras, anuncios, pausa y resultado. Escucha señales: ningún luchador lo conoce.

var _jugador: Luchador
var _rival: Luchador
var _fantasma: Array[float] = [1.0, 1.0]    # vida que baja con retraso
var _t: float = 0.0
var _lienzo := Control.new()
var _velo := ColorRect.new()
var _titulo: Label
var _sub: Label
var _pausa: Control
var _hay_resultado: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_lienzo.set_anchors_preset(Control.PRESET_FULL_RECT)
	_lienzo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_lienzo.draw.connect(_dibujar)
	add_child(_lienzo)
	var col := VBoxContainer.new()
	col.set_anchors_preset(Control.PRESET_HCENTER_WIDE)
	col.offset_top = -76
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(col)
	_titulo = Estilo.etiqueta("", 30, Estilo.ORO)
	_sub = Estilo.etiqueta("", 14)
	col.add_child(_titulo)
	col.add_child(_sub)
	_velo.color = Color(0.03, 0.02, 0.02, 0.0)
	_velo.set_anchors_preset(Control.PRESET_FULL_RECT)
	_velo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_velo)


func poner_jugador(l: Luchador) -> void:
	_jugador = l


func poner_rival(l: Luchador) -> void:
	_rival = l
	_fantasma[1] = 1.0


func _process(delta: float) -> void:
	_t += delta
	for i in 2:
		var l: Luchador = _jugador if i == 0 else _rival
		if is_instance_valid(l):
			var r: float = l.vida / float(l.datos["vida"])
			_fantasma[i] = maxf(r, move_toward(_fantasma[i], r, delta * 0.35))
	_lienzo.queue_redraw()
	if Input.is_action_just_pressed("pausar") and not _hay_resultado:
		_alternar_pausa()


func _dibujar() -> void:
	if is_instance_valid(_jugador):
		_barras(_jugador, 0, 14.0, 1)
	if is_instance_valid(_rival):
		_barras(_rival, 1, 626.0, -1)


## lado 1 crece hacia la derecha; -1 hacia la izquierda.
func _barras(l: Luchador, i: int, x: float, lado: int) -> void:
	var f: Font = Estilo.fuente()
	var txt: String = l.datos["nombre"]
	var w: float = f.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x
	var px: float = x if lado > 0 else x - w
	_lienzo.draw_string_outline(f, Vector2(px, 17), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, 4, Color(0.05, 0.02, 0.03))
	_lienzo.draw_string(f, Vector2(px, 17), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Estilo.CLARO)
	var r: float = l.vida / float(l.datos["vida"])
	var pulso: float = 0.25 * (0.5 + 0.5 * sin(_t * 9.0)) if r < 0.3 else 0.0
	_marco(x, 21, 236, 11, lado)
	_relleno(x, 23, 232, 7, lado, _fantasma[i], Color("e8c890"))
	_relleno(x, 23, 232, 7, lado, r, Color("a02420").lightened(pulso))
	_relleno(x, 23, 232, 2, lado, r, Color("d8543c").lightened(pulso))
	if l.datos.get("jefe", false):     # marca del cambio de fase
		_lienzo.draw_rect(Rect2(x + lado * 118.0 - 1.0, 21, 2, 11), Estilo.ORO)
	if i == 0:
		var lleno: bool = l.furia >= 100.0
		_marco(x, 35, 112, 6, lado)
		_relleno(x, 37, 108, 2, lado, l.furia / 100.0, Estilo.ORO.lightened(0.4 * absf(sin(_t * 6.0))) if lleno else Color("a8742a"))
		if lleno:
			_lienzo.draw_string(f, Vector2(x + 118, 42), "FURIA [Z]", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Estilo.ORO)


func _marco(x: float, y: float, w: float, h: float, lado: int) -> void:
	var r := Rect2(x if lado > 0 else x - w, y, w, h)
	_lienzo.draw_rect(r, Color(0.05, 0.03, 0.04, 0.92))
	_lienzo.draw_rect(Rect2(r.position + Vector2(0.5, 0.5), r.size - Vector2.ONE), Estilo.BRONCE, false, 1.0)
	_lienzo.draw_rect(Rect2(r.position, Vector2(2, h)), Estilo.ORO)
	_lienzo.draw_rect(Rect2(r.end - Vector2(2, h), Vector2(2, h)), Estilo.ORO)


func _relleno(x: float, y: float, w: float, h: float, lado: int, parte: float, c: Color) -> void:
	var a: float = w * clampf(parte, 0.0, 1.0)
	_lienzo.draw_rect(Rect2(x + 2 if lado > 0 else x - 2 - a, y, a, h), c)


func anunciar(titulo: String, sub: String, dur: float) -> void:
	_titulo.text = titulo
	_sub.text = sub
	_titulo.modulate.a = 0.0
	_sub.modulate.a = 0.0
	var tw := create_tween().set_parallel(true)
	tw.tween_property(_titulo, "modulate:a", 1.0, 0.15)
	tw.tween_property(_sub, "modulate:a", 1.0, 0.25)
	await get_tree().create_timer(dur, false).timeout
	_titulo.text = ""
	_sub.text = ""


## Aviso flotante del premio cobrado.
func premio(cuanto: int) -> void:
	var l: Label = Estilo.etiqueta("+%d denarios" % cuanto, 16, Estilo.ORO)
	l.set_anchors_preset(Control.PRESET_CENTER)
	l.position = Vector2(320 - 60, 120)
	l.size = Vector2(120, 20)
	add_child(l)
	var tw := create_tween().set_parallel(true)
	tw.tween_property(l, "position:y", 90.0, 1.4)
	tw.tween_property(l, "modulate:a", 0.0, 1.4).set_delay(0.6)
	tw.chain().tween_callback(l.queue_free)


func fundir(oscuro: bool) -> void:
	var tw := create_tween()
	tw.tween_property(_velo, "color:a", 1.0 if oscuro else 0.0, 0.35)
	await tw.finished


func _capa() -> ColorRect:
	var c := ColorRect.new()
	c.color = Color(0.03, 0.02, 0.02, 0.62)
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(c)
	return c


func _alternar_pausa() -> void:
	if _pausa != null:
		_pausa.queue_free()
		_pausa = null
		get_tree().paused = false
		return
	get_tree().paused = true
	_pausa = _capa()
	var col: VBoxContainer = Estilo.panel(_pausa)
	col.add_child(Estilo.etiqueta("PAUSA", 22, Estilo.ORO))
	var b: Button = Estilo.boton("Reanudar", _alternar_pausa)
	col.add_child(b)
	col.add_child(Estilo.boton("Reiniciar", _ir.bind("res://scenes/combate.tscn")))
	col.add_child(Estilo.boton("Menú principal", _ir.bind("res://scenes/menu.tscn")))
	b.grab_focus()


func _ir(ruta: String) -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file(ruta)


func mostrar_resultado(gano: bool, d: Dictionary) -> void:
	_hay_resultado = true
	var col: VBoxContainer = Estilo.panel(_capa())
	col.add_child(Estilo.etiqueta("VICTORIA" if gano else "HAS CAÍDO", 28, Estilo.ORO if gano else Estilo.ROJO.lightened(0.25)))
	col.add_child(Estilo.etiqueta("La arena ya conoce tu nombre" if gano else "La arena no perdona, pero espera", 11, Estilo.TENUE))
	var t: String = EstadoJuego.formato(d["tiempo"])
	if d["record"]:
		t += "   ¡MEJOR MARCA!"
	col.add_child(Estilo.etiqueta(d["titulo"], 10, Estilo.TENUE))
	col.add_child(Estilo.etiqueta("+%d denarios   ·   bolsa %d" % [d["ganado"], EstadoJuego.monedas], 14, Estilo.ORO))
	col.add_child(Estilo.etiqueta("Tiempo  %s\nRivales vencidos  %d\nGolpes acertados  %d\nParadas perfectas  %d" % [t, d["rivales"], d["golpes"], d["paradas"]], 12))
	var b: Button = Estilo.boton("Pelear otra vez", _ir.bind("res://scenes/combate.tscn"))
	col.add_child(b)
	col.add_child(Estilo.boton("Menú principal", _ir.bind("res://scenes/menu.tscn")))
	b.grab_focus()
