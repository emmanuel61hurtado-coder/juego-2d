# Carpeta del juego

| Archivo | Qué es |
|---|---|
| `Gladiadores.exe` | Versión de escritorio para Windows. Doble clic para jugar. |
| `web/` | Versión para navegador. |
| `Abrir en el navegador.bat` | Inicia un servidor en tu equipo y abre el juego en **http://localhost:8080**. |
| `URL web local.txt` | La dirección local del juego web. |
| `DOCUMENTACION.md` | Cómo se juega: controles, modos, gladiadores y tienda. |

`Gladiadores.exe` y `web/` no se guardan en Git porque son demasiado grandes (GitHub no admite archivos de más de 100 MB). Se descargan de la última versión publicada:

- https://github.com/emmanuel61hurtado-coder/juego-2d/releases/latest/download/Gladiadores.exe
- https://github.com/emmanuel61hurtado-coder/juego-2d/releases/latest/download/Gladiadores-web.zip (descomprimir en `juego/web`)

La versión web necesita Python instalado, que es lo que usa `Abrir en el navegador.bat` para servir los archivos.
