class_name Datos
## Números del combate en un solo lugar: balancear no exige tocar la lógica.

## rompe: multiplicador contra la resistencia de quien bloquea.
## ventanas: tramos de fotogramas que golpean por separado (si falta, uno solo).
const ATAQUES: Dictionary = {
	"rapido1": {"dano": 7, "coste": 9, "empuje": 70, "aturde": 0.28, "rompe": 1.0, "avance": 70, "sigue": "rapido2"},
	"rapido2": {"dano": 8, "coste": 9, "empuje": 80, "aturde": 0.30, "rompe": 1.0, "avance": 120, "sigue": "rapido3"},
	"rapido3": {"dano": 12, "coste": 13, "empuje": 190, "aturde": 0.42, "rompe": 1.3, "avance": 90, "sigue": ""},
	"fuerte": {"dano": 18, "coste": 24, "empuje": 230, "aturde": 0.5, "rompe": 2.1, "avance": 140, "sigue": ""},
	"aereo": {"dano": 11, "coste": 12, "empuje": 120, "aturde": 0.36, "rompe": 1.2, "avance": 0, "sigue": ""},
	"especial": {"dano": 13, "coste": 0, "empuje": 90, "aturde": 0.45, "rompe": 1.6, "avance": 110, "sigue": "",
		"ventanas": [[6, 8], [12, 14], [20, 22]]},
	# Patrones de jefe. imparable: no se bloquea. alrededor: golpea también detrás.
	"aplastar": {"dano": 20, "coste": 0, "empuje": 230, "aturde": 0.5, "rompe": 1.8, "avance": 0, "sigue": "", "patron": true},
	"onda": {"dano": 12, "coste": 0, "empuje": 200, "aturde": 0.45, "rompe": 1.4, "avance": 0, "sigue": ""},
	"giro": {"dano": 11, "coste": 0, "empuje": 150, "aturde": 0.36, "rompe": 1.0, "avance": 190, "sigue": "", "patron": true,
		"imparable": true, "alrededor": true, "ventanas": [[14, 16], [22, 24], [30, 30]]},
}

const LUCHADORES: Dictionary = {
	"heroe": {"nombre": "EL DESCONOCIDO", "clase": "Thraex", "vida": 225, "resistencia": 100, "regen": 24.0,
		"velocidad": 155, "fuerza": 1.0, "alto": 50, "firme": false},
	"provocator": {"nombre": "VARRO", "clase": "Provocator", "vida": 170, "resistencia": 90, "regen": 18.0,
		"velocidad": 120, "fuerza": 0.85, "alto": 50, "firme": false,
		"ia": {"alcance": 52, "agresividad": 0.50, "bloqueo": 0.22, "esquiva": 0.06, "fuerte": 0.18, "combo": 2, "reaccion": 0.20, "retirada": 0.55}},
	"retiarius": {"nombre": "KALENDIO", "clase": "Retiarius", "vida": 180, "resistencia": 110, "regen": 26.0,
		"velocidad": 150, "fuerza": 0.95, "alto": 49, "firme": false,
		"ia": {"alcance": 70, "agresividad": 0.58, "bloqueo": 0.05, "esquiva": 0.46, "fuerte": 0.30, "combo": 2, "reaccion": 0.14, "retirada": 0.9}},
	"murmillo": {"nombre": "CRIXO", "clase": "Murmillo", "vida": 265, "resistencia": 130, "regen": 18.0,
		"velocidad": 98, "fuerza": 1.2, "alto": 54, "firme": true,
		"ia": {"alcance": 54, "agresividad": 0.52, "bloqueo": 0.62, "esquiva": 0.0, "fuerte": 0.42, "combo": 3, "reaccion": 0.13, "retirada": 0.25}},
	"dimachaerus": {"nombre": "SEXTO FÉRREO", "clase": "Dimachaerus, campeón de los prisioneros", "vida": 350, "resistencia": 140, "regen": 24.0,
		"velocidad": 122, "fuerza": 1.0, "alto": 56, "firme": true, "jefe": true,
		"ia": {"alcance": 56, "agresividad": 0.60, "bloqueo": 0.16, "esquiva": 0.10, "fuerte": 0.22, "combo": 3, "reaccion": 0.15, "retirada": 0.45}},
}

const RIVALES_ARENA: Array[String] = ["provocator", "retiarius", "murmillo", "dimachaerus"]

## Modos de juego. dureza multiplica vida y fuerza de los rivales; paga multiplica el premio.
const MODOS: Dictionary = {
	"rapida": {"nombre": "Pelea rápida", "paga": 0.6, "dureza": 1.0},
	"libertad": {"nombre": "Campeonato por la Libertad", "paga": 1.0, "dureza": 1.0,
		"rivales": ["provocator", "retiarius", "murmillo", "dimachaerus"]},
	"corona": {"nombre": "Campeonato por la Corona", "paga": 2.0, "dureza": 1.35, "noche": true,
		"rivales": ["murmillo", "retiarius", "provocator", "dimachaerus"],
		"equipo_rival": {"arma": 2, "armadura": 2, "escudo": 2}},
}

## Denarios por vencer a cada clase.
const PREMIO: Dictionary = {"heroe": 45, "provocator": 40, "retiarius": 50, "murmillo": 60, "dimachaerus": 140}

const MEJORA_MAX: int = 5
const MEJORA_PRECIO: int = 70      # el nivel n cuesta 70 * n

## Tres piezas por tipo, compradas en orden. bono: vida/fuerza multiplican, defensa resta daño,
## parada alarga el margen de la parada perfecta (segundos).
const TIENDA: Dictionary = {
	"arma": [
		{"nombre": "Hoja de hierro templado", "precio": 120, "bono": {"fuerza": 0.10}, "tinte": Color(0.62, 0.64, 0.7, 0.85)},
		{"nombre": "Hoja de acero nórico", "precio": 260, "bono": {"fuerza": 0.14}, "tinte": Color(0.7, 0.85, 1.0, 0.9)},
		{"nombre": "Hoja de maestro herrero", "precio": 480, "bono": {"fuerza": 0.18}, "tinte": Color(1.0, 0.78, 0.35, 0.9)},
	],
	"armadura": [
		{"nombre": "Correas de cuero curtido", "precio": 100, "bono": {"defensa": 0.08}, "tinte": Color(0.55, 0.36, 0.22, 0.8)},
		{"nombre": "Manica y grebas de bronce", "precio": 240, "bono": {"defensa": 0.10, "vida": 0.05}, "tinte": Color(0.95, 0.68, 0.3, 0.85)},
		{"nombre": "Protecciones de escamas", "precio": 450, "bono": {"defensa": 0.12, "vida": 0.08}, "tinte": Color(0.78, 0.82, 0.9, 0.85)},
	],
	"escudo": [
		{"nombre": "Refuerzo de cuero", "precio": 90, "bono": {"parada": 0.03, "defensa": 0.03}, "tinte": Color(0.58, 0.38, 0.24, 0.95)},
		{"nombre": "Umbo de bronce", "precio": 210, "bono": {"parada": 0.04, "defensa": 0.04}, "tinte": Color(0.95, 0.7, 0.32, 0.95)},
		{"nombre": "Roble con canto de hierro", "precio": 400, "bono": {"parada": 0.05, "defensa": 0.05}, "tinte": Color(0.42, 0.3, 0.22, 0.95)},
	],
}

static var _anims: Dictionary = {}
static var _sombreador: Shader = preload("res://assets/equipo.gdshader")


## Capas con la forma de cada pieza comprada (más ancha, más grande, más ornamentada).
static func capas_equipo(id: String, equipo: Dictionary) -> Array[String]:
	var rutas: Array[String] = []
	for que in ["armadura", "escudo", "arma"]:
		var ruta: String = "res://assets/sprites/%s_%s%d.png" % [id, que, equipo.get(que, 0)]
		if equipo.get(que, 0) > 0 and ResourceLoader.exists(ruta):
			rutas.append(ruta)
	return rutas


## Material que viste a un gladiador con su equipo; null si no lleva nada comprado.
## equipo: {"arma": nivel, "armadura": nivel, "escudo": nivel}
static func material_equipo(id: String, equipo: Dictionary) -> ShaderMaterial:
	if equipo.values().all(func(n: int) -> bool: return n <= 0):
		return null
	var m := ShaderMaterial.new()
	m.shader = _sombreador
	m.set_shader_parameter("mascara", load("res://assets/sprites/%s_mascara.png" % id))
	for que in TIENDA:
		var n: int = equipo.get(que, 0)
		if n > 0:
			m.set_shader_parameter(que, TIENDA[que][n - 1]["tinte"])
	m.set_shader_parameter("brillo", 1.0 if equipo.get("arma", 0) >= 3 else 0.0)
	return m


static func anims(id: String) -> Dictionary:
	if _anims.is_empty():
		var texto: String = FileAccess.get_file_as_string("res://assets/sprites/anims.json")
		_anims = JSON.parse_string(texto)
	return _anims["luchadores"][id]


## Celda, origen, escala y columnas de las hojas de sprites.
static func hoja() -> Dictionary:
	anims("heroe")
	return _anims
