@echo off
rem Sirve la version web del juego en este equipo y la abre en el navegador.
rem Deja esta ventana abierta mientras juegas; cierrala para apagar el servidor.
cd /d "%~dp0web"
if not exist index.html (
  echo Falta la carpeta web. Descarga Gladiadores-web.zip de Releases y descomprimela en juego\web.
  pause
  exit /b 1
)
start "" http://localhost:8080
python -m http.server 8080
