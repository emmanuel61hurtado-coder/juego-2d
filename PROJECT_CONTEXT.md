# Gladiadores: El Último Campeón — contexto y avance

**Motor:** Godot 4.7.2, GDScript tipado, GL Compatibility, 640x360 (`canvas_items`). Sin dependencias externas.

## Diseño en una página
- **Bucle:** leer al rival → atacar, bloquear o esquivar → gestionar resistencia → soltar la furia → siguiente rival.
- **Victoria:** vencer a los 3 rivales y al jefe de la arena. **Derrota:** vida en 0. Se recupera 45 % de vida entre combates y 70 % antes del jefe.
- **Fuera de alcance por ahora:** multijugador, 3D, mundo abierto.
- **Clases:** Thraex (héroe: sica y parmula), Provocator (gladius, peto), Retiarius (tridente, red, galerus, sin casco), Murmillo (scutum, casco con cresta, manica).
- **Jefe:** Sexto Férreo, Dimachaerus (dos espadas). Salto con onda; a media vida ruge y suma el giro imparable (brilla en rojo). Tras cada patrón queda agotado.

## Dónde está cada cosa
- `scripts/combate/datos.gd`: todos los números (ataques, luchadores, IA).
- `scripts/combate/luchador.gd`: estados, animación e impactos. `jugador.gd` y `rival.gd` solo deciden; `jefe.gd` agrega los patrones.
- `scripts/combate/combate.gd`: rondas. `arena.gd`: escenario, cámara, efectos.
- `scripts/ui/`: estilo, HUD y menú. `scripts/autoload/`: guardado y audio.
- `tools/generar_*.py`: arte y audio propios (Python + Pillow). No editar los PNG ni WAV a mano: se regeneran.
- `assets/sprites/anims.json`: filas, fps, fotogramas activos y posición real del arma. El impacto usa ese dato.

## Reglas
Nada de sintaxis de Godot 3; `snake_case`; textos en español; señales, no rutas rígidas. Un sistema por turno. Probar antes de guardar.

## Pruebas
- `godot --headless --fixed-fps 60 --path . res://tests/prueba_combate.tscn`
- `godot --headless --fixed-fps 60 --path . res://tests/prueba_partida.tscn` (bot; al terminar restaura el guardado)

## Avance
- [x] Fases 1 y 2: inspección y estructura
- [x] Fase 3: protagonista y animaciones
- [x] Fase 4: combate
- [x] Fase 5: tres rivales con IA (básico, ágil, defensivo)
- [x] Fase 6: primera arena y primer jefe
- [ ] Fase 7: experiencia, monedas, inventario, tienda
- [ ] Fase 8: campeonatos 2 a 5
- [ ] Fase 9: pantallas restantes, configuración, pulido
- [ ] Fase 10: pruebas finales y exportación

## Pendientes conocidos
- El retiarius aún no lanza la red.
- La tipografía usa fuentes del sistema; antes de exportar hay que incluir una con licencia libre.
- Al cerrar, Godot avisa de recursos en uso en las pruebas (salida brusca con audio sonando).
- Incluir el aviso MIT de Godot en los créditos.

## Publicar en Coolify (versión web)
1. En Coolify: **+ New Resource → Public Repository** (o tu cuenta de GitHub) → `https://github.com/emmanuel61hurtado-coder/juego-2d`, rama `main`.
2. **Build Pack: Dockerfile** (usa el `Dockerfile` de la raíz). **Ports Exposes: 80**.
3. Asigna tu dominio y pulsa **Deploy**. La primera vez tarda varios minutos: el servidor descarga Godot y las plantillas web (~1,1 GB) e importa las texturas.
- El juego corre sin hilos, así que no hacen falta cabeceras especiales (COOP/COEP).
- El guardado queda en el navegador de cada jugador.
- Requisitos del servidor: unos 3 GB libres para construir.
