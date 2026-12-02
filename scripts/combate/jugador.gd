class_name Jugador
extends Luchador
## Traduce teclado o mando a intenciones.

const ORDENES: Dictionary = {
	"saltar": "saltar", "ataque_rapido": "rapido", "ataque_fuerte": "fuerte",
	"esquivar": "esquivar", "especial": "especial",
}


func _decidir(_delta: float) -> void:
	mov = Input.get_axis("mover_izquierda", "mover_derecha")
	quiere_bloquear = Input.is_action_pressed("bloquear")
	for accion in ORDENES:
		if Input.is_action_just_pressed(accion):
			pedir(ORDENES[accion])
