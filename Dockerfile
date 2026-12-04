# Construye la versión web del juego dentro del servidor (Coolify) y la sirve con nginx.
# No necesita nada instalado en el equipo de desarrollo.

# --- 1. Exportar con Godot sin pantalla ---
FROM debian:bookworm-slim AS exportar
ARG GODOT=4.7.2
RUN apt-get update \
 && apt-get install -y --no-install-recommends wget unzip ca-certificates fontconfig libfontconfig1 \
 && rm -rf /var/lib/apt/lists/*
WORKDIR /herramientas
RUN wget -q "https://github.com/godotengine/godot/releases/download/${GODOT}-stable/Godot_v${GODOT}-stable_linux.x86_64.zip" \
 && unzip -q "Godot_v${GODOT}-stable_linux.x86_64.zip" \
 && mv "Godot_v${GODOT}-stable_linux.x86_64" /usr/local/bin/godot \
 && rm "Godot_v${GODOT}-stable_linux.x86_64.zip"
# De las plantillas solo hacen falta las de web.
RUN wget -q "https://github.com/godotengine/godot/releases/download/${GODOT}-stable/Godot_v${GODOT}-stable_export_templates.tpz" -O plantillas.zip \
 && mkdir -p "/root/.local/share/godot/export_templates/${GODOT}.stable" \
 && unzip -q -j plantillas.zip "templates/web_*" "templates/version.txt" -d "/root/.local/share/godot/export_templates/${GODOT}.stable" \
 && rm plantillas.zip
WORKDIR /juego
COPY . .
RUN godot --headless --path . --import \
 && mkdir -p build/web \
 && godot --headless --path . --export-release "Web" build/web/index.html \
 && test -f build/web/index.pck

# --- 2. Servir los archivos estáticos ---
FROM nginx:1.27-alpine
COPY tools/nginx.conf /etc/nginx/conf.d/default.conf
COPY --from=exportar /juego/build/web /usr/share/nginx/html
EXPOSE 80
