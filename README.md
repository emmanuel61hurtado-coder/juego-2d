# Gladiadores: El Último Campeón

Juego 2D de combate lateral en la arena romana. Empiezas como un gladiador desconocido y peleas por la libertad y, después, por la corona.

## Descargar y jugar (Windows)

**[⬇ Descargar Gladiadores.exe](https://github.com/emmanuel61hurtado-coder/juego-2d/releases/latest/download/Gladiadores.exe)**

1. Descarga el archivo y ábrelo con doble clic. No necesita instalación.
2. Si Windows muestra «Windows protegió su PC», pulsa **Más información → Ejecutar de todas formas**. Aparece porque el ejecutable no está firmado.
3. Tu progreso se guarda solo, en `%APPDATA%\Godot\app_userdata\Gladiadores- El Último Campeón\`.

Todas las versiones: [Releases](https://github.com/emmanuel61hurtado-coder/juego-2d/releases).

## Controles

| Tecla | Acción |
|---|---|
| ← → | Moverse |
| ↑ | Saltar |
| **V** | Golpe rápido (púlsalo hasta 3 veces para el combo) |
| **C** | Golpe fuerte: lento, rompe la guardia |
| **X** | Bloquear (mantener). Pulsado justo antes del golpe: **parada perfecta**, aturde al rival |
| **Espacio** | Esquivar rodando |
| **Z** | Furia, cuando la barra dorada está llena |
| Esc / P | Pausa |

También se juega con mando. La primera vez, un tutorial corto enseña cada botón.

## Modos

- **Pelea rápida:** eliges tu gladiador y tu rival. Un solo combate.
- **Campeonato por la Libertad:** tres rivales y el jefe, Sexto Férreo.
- **Campeonato por la Corona:** se desbloquea al ganar la Libertad. De noche, con rivales más duros y equipados, y paga el doble.

## Gladiadores

| Nombre | Clase | Estilo |
|---|---|---|
| El Desconocido | Thraex | Sica curva y escudo pequeño; equilibrado |
| Varro | Provocator | Gladius y peto; básico |
| Kalendio | Retiarius | Tridente y red; ágil y de largo alcance |
| Crixo | Murmillo | Scutum y casco con cresta; defensivo y pesado |
| Sexto Férreo | Dimachaerus | Dos espadas; jefe con salto y giro que no se bloquea |

Todos son jugables.

## Denarios y tienda

Cada victoria paga denarios. En **Gladiadores y tienda** cada gladiador tiene sus propias mejoras:

- **Entrenamiento:** vida y fuerza, 5 niveles.
- **Armas:** hierro templado → acero nórico → maestro herrero. Más daño.
- **Armaduras:** cuero → bronce → escamas. Menos daño recibido y más vida.
- **Escudos:** cuero → bronce → roble con hierro. Margen de parada más amplio.

El equipo comprado cambia el aspecto del gladiador.

## Para desarrolladores

- Motor: **Godot 4.7.2** (GDScript, renderizador Compatibility). Abre la carpeta con Godot y pulsa F5.
- Arte y sonido propios, generados con los scripts de `tools/` (Python y Pillow).
- Pruebas: `godot --headless --fixed-fps 60 --path . res://tests/prueba_combate.tscn`.
- **Publicar una versión:** sube una etiqueta `vX.Y.Z` (`git tag v1.1.0 && git push origin v1.1.0`). La acción `.github/workflows/windows.yml` exporta el `.exe` y lo adjunta a la release.
- Arquitectura, reglas y avance: [PROJECT_CONTEXT.md](PROJECT_CONTEXT.md).

## Licencias

Código, arte y sonido creados para este proyecto. Hecho con [Godot Engine](https://godotengine.org) (licencia MIT, © Juan Linietsky, Ariel Manzur y colaboradores).
