extends Node
## Progreso que sobrevive al cambio de escena. Se guarda en user://save.json.

const RUTA: String = "user://save.json"

var victorias: int = 0
var derrotas: int = 0
var mejor_tiempo: float = 0.0     # 0 = aún sin marca
var tutorial_visto: bool = false


func _ready() -> void:
	cargar()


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
	f.store_string(JSON.stringify({"victorias": victorias, "derrotas": derrotas, "mejor_tiempo": mejor_tiempo, "tutorial_visto": tutorial_visto}))
	return true


func cargar() -> void:
	if not FileAccess.file_exists(RUTA):
		return
	var j := JSON.new()
	if j.parse(FileAccess.get_file_as_string(RUTA)) != OK or typeof(j.data) != TYPE_DICTIONARY:
		return
	victorias = int(_numero(j.data, "victorias"))
	derrotas = int(_numero(j.data, "derrotas"))
	mejor_tiempo = _numero(j.data, "mejor_tiempo")
	tutorial_visto = j.data.get("tutorial_visto", false) == true


func _numero(d: Dictionary, clave: String) -> float:
	var v: Variant = d.get(clave, 0)
	return clampf(v, 0.0, 99999.0) if (v is float or v is int) else 0.0


static func formato(t: float) -> String:
	return "%d:%02d" % [int(t) / 60, int(t) % 60]
