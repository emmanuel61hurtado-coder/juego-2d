extends Control
## Menú principal sobre la arena viva.

const ARENA: PackedScene = preload("res://scenes/arena_prisioneros.tscn")
const CONTROLES: String = """Flechas izquierda y derecha      Moverse
Flecha arriba      Saltar
V      Ataque rápido (hasta 3 seguidos)
C      Ataque fuerte (rompe guardias)
X      Bloquear, mantener (justo a tiempo: parada)
Espacio      Esquivar rodando
Z      Furia, con la barra llena
Esc  o  P      Pausa
También se puede jugar con mando"""

var _principal: Control
var _ayuda: Control
var _arena: Node2D
var _t: float = 0.0


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	Audio.musica("musica_menu")
	_arena = ARENA.instantiate()
	add_child(_arena)
	var capa := CanvasLayer.new()
	add_child(capa)
	var velo := ColorRect.new()
	velo.color = Color(0.05, 0.02, 0.03, 0.55)
	velo.set_anchors_preset(Control.PRESET_FULL_RECT)
	capa.add_child(velo)

	_principal = Control.new()
	_principal.set_anchors_preset(Control.PRESET_FULL_RECT)
	capa.add_child(_principal)
	var centro := CenterContainer.new()
	centro.set_anchors_preset(Control.PRESET_FULL_RECT)
	_principal.add_child(centro)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 3)
	centro.add_child(col)
	col.add_child(Estilo.etiqueta("GLADIADORES", 38, Estilo.ORO))
	col.add_child(Estilo.etiqueta("EL ÚLTIMO CAMPEÓN", 16, Estilo.CLARO))
	var aire := Control.new()
	aire.custom_minimum_size.y = 4
	col.add_child(aire)
	var pelear: Button = Estilo.boton("Pelea rápida", _elegir.bind("rapida"))
	var corona: Button = Estilo.boton("Campeonato por la Corona" if EstadoJuego.libertad else "Corona: gana la Libertad", _elegir.bind("corona"))
	corona.disabled = not EstadoJuego.libertad
	for b in [pelear, Estilo.boton("Campeonato por la Libertad", _elegir.bind("libertad")), corona,
			Estilo.boton("Gladiadores y tienda", _elegir.bind("tienda")),
			Estilo.boton("Tutorial", _ir.bind("res://scenes/tutorial.tscn")), Estilo.boton("Controles", _ver_ayuda.bind(true)), Estilo.boton("Salir", get_tree().quit)]:
		b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		col.add_child(b)
	var marca: String = "Bolsa %d denarios   ·   " % EstadoJuego.monedas + "Victorias %d   ·   Derrotas %d" % [EstadoJuego.victorias, EstadoJuego.derrotas]
	if EstadoJuego.mejor_tiempo > 0.0:
		marca += "   ·   Mejor tiempo %s" % EstadoJuego.formato(EstadoJuego.mejor_tiempo)
	col.add_child(Estilo.etiqueta(marca, 10, Estilo.TENUE))

	_ayuda = Control.new()
	_ayuda.set_anchors_preset(Control.PRESET_FULL_RECT)
	_ayuda.visible = false
	capa.add_child(_ayuda)
	var c2: VBoxContainer = Estilo.panel(_ayuda)
	c2.add_child(Estilo.etiqueta("CONTROLES", 20, Estilo.ORO))
	c2.add_child(Estilo.etiqueta(CONTROLES, 11))
	c2.add_child(Estilo.boton("Volver", _ver_ayuda.bind(false)))
	pelear.grab_focus()


func _process(delta: float) -> void:
	_t += delta
	_arena.camara.position.y = 228.0
	_arena.camara.position.x = 480.0 + 130.0 * sin(_t * 0.15)


func _elegir(modo: String) -> void:
	EstadoJuego.partida = {"modo": modo}
	# La primera vez se pasa por el entrenamiento.
	_ir("res://scenes/seleccion.tscn" if EstadoJuego.tutorial_visto or modo == "tienda" else "res://scenes/tutorial.tscn")


func _ir(ruta: String) -> void:
	get_tree().change_scene_to_file(ruta)


func _ver_ayuda(si: bool) -> void:
	_ayuda.visible = si
	_principal.visible = not si
	var donde: Control = _ayuda if si else _principal
	(donde.find_children("*", "Button", true, false)[0] as Button).grab_focus()
