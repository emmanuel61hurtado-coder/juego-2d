extends Node
## Progreso que sobrevive al cambio de escena. Se guarda en user://save.json.

const RUTA: String = "user://save.json"
const ATRIBUTOS: Array[String] = ["vida", "fuerza"]
const EQUIPO: Array[String] = ["arma", "armadura", "escudo"]

var victorias: int = 0
var derrotas: int = 0
var mejor_tiempo: float = 0.0     # 0 = aún sin marca
var tutorial_visto: bool = false
var monedas: int = 0
var libertad: bool = false        # ganó el Campeonato por la Libertad
var corona: bool = false
var elegido: String = "heroe"
## id del gladiador -> {"vida": n, "fuerza": n, "arma": n, "armadura": n, "escudo": n}
var niveles: Dictionary = {}

## La próxima pelea: {"modo", "jugador", "rivales"}. La escribe el menú, la lee el combate.
var partida: Dictionary = {}


func _ready() -> void:
	cargar()


func nivel(id: String, que: String) -> int:
	return int(niveles.get(id, {}).get(que, 0))


func precio(id: String, que: String) -> int:
	var n: int = nivel(id, que)
	if que in ATRIBUTOS:
		return -1 if n >= Datos.MEJORA_MAX else Datos.MEJORA_PRECIO * (n + 1)
	var tienda: Array = Datos.TIENDA[que]
	return -1 if n >= tienda.size() else int(tienda[n]["precio"])


## Compra la siguiente mejora o pieza. Devuelve si se pudo.
func comprar(id: String, que: String) -> bool:
	var p: int = precio(id, que)
	if p < 0 or monedas < p:
		return false
	monedas -= p
	if not niveles.has(id):
		niveles[id] = {}
	niveles[id][que] = nivel(id, que) + 1
	guardar()
	return true


## Multiplicadores que el equipo y las mejoras dan a un gladiador del jugador.
func bonos(id: String) -> Dictionary:
	var b: Dictionary = {"vida": 1.0 + 0.08 * nivel(id, "vida"), "fuerza": 1.0 + 0.06 * nivel(id, "fuerza"),
		"defensa": 0.0, "parada": 0.0}
	for que in EQUIPO:
		for i in nivel(id, que):
			var pieza: Dictionary = Datos.TIENDA[que][i]
			for k in pieza["bono"]:
				b[k] += pieza["bono"][k]
	b["equipo"] = equipo(id)
	return b


func equipo(id: String) -> Dictionary:
	var e: Dictionary = {}
	for que in EQUIPO:
		e[que] = nivel(id, que)
	return e


func cobrar(cuanto: int) -> void:
	monedas += cuanto
	guardar()


## Anota el resultado y devuelve si es la mejor marca.
func registrar(gano: bool, tiempo: float) -> bool:
	var mejora: bool = false
	if gano:
		victorias += 1
		mejora = mejor_tiempo <= 0.0 or tiempo < mejor_tiempo
		if mejora:
			mejor_tiempo = tiempo
	else:
		derrotas += 1
	guardar()
	return mejora


func guardar() -> bool:
	var f: FileAccess = FileAccess.open(RUTA, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify({"victorias": victorias, "derrotas": derrotas, "mejor_tiempo": mejor_tiempo,
		"tutorial_visto": tutorial_visto, "monedas": monedas, "libertad": libertad, "corona": corona,
		"elegido": elegido, "niveles": niveles}))
	return true


func cargar() -> void:
	if not FileAccess.file_exists(RUTA):
		return
	var j := JSON.new()
	if j.parse(FileAccess.get_file_as_string(RUTA)) != OK or typeof(j.data) != TYPE_DICTIONARY:
		return
	var d: Dictionary = j.data
	victorias = int(_numero(d, "victorias"))
	derrotas = int(_numero(d, "derrotas"))
	mejor_tiempo = _numero(d, "mejor_tiempo")
	monedas = int(_numero(d, "monedas"))
	tutorial_visto = d.get("tutorial_visto", false) == true
	libertad = d.get("libertad", false) == true
	corona = d.get("corona", false) == true
	var e: Variant = d.get("elegido", "heroe")
	elegido = e if (e is String and Datos.LUCHADORES.has(e)) else "heroe"
	niveles = {}
	var n: Variant = d.get("niveles", {})
	if n is Dictionary:
		for id in n:
			if Datos.LUCHADORES.has(id) and n[id] is Dictionary:
				niveles[id] = {}
				for que in ATRIBUTOS + EQUIPO:
					var tope: int = Datos.MEJORA_MAX if que in ATRIBUTOS else Datos.TIENDA[que].size()
					niveles[id][que] = clampi(int(_numero(n[id], que)), 0, tope)


func _numero(d: Dictionary, clave: String) -> float:
	var v: Variant = d.get(clave, 0)
	return clampf(v, 0.0, 999999.0) if (v is float or v is int) else 0.0


static func formato(t: float) -> String:
	return "%d:%02d" % [int(t) / 60, int(t) % 60]
