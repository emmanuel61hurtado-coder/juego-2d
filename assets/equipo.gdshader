shader_type canvas_item;
// Recolorea arma, armadura y escudo según el equipo comprado.
// La máscara marca cada pieza: rojo arma, verde armadura, azul escudo.

uniform sampler2D mascara : filter_nearest;
uniform vec4 arma : source_color = vec4(1.0, 1.0, 1.0, 0.0);      // rgb tono, a intensidad
uniform vec4 armadura : source_color = vec4(1.0, 1.0, 1.0, 0.0);
uniform vec4 escudo : source_color = vec4(1.0, 1.0, 1.0, 0.0);
uniform float brillo : hint_range(0.0, 1.0) = 0.0;                // destello en el filo

vec3 tenir(vec3 c, vec4 t) {
	float luz = dot(c, vec3(0.299, 0.587, 0.114));
	// Conserva luces y sombras del dibujo y cambia el material.
	vec3 nuevo = t.rgb * (0.35 + luz * 1.25);
	return mix(c, nuevo, t.a);
}

void fragment() {
	vec4 c = texture(TEXTURE, UV);
	vec3 m = texture(mascara, UV).rgb;
	if (m.r > 0.5) {
		c.rgb = tenir(c.rgb, arma);
		c.rgb += brillo * smoothstep(0.65, 0.95, dot(c.rgb, vec3(0.333))) * 0.35;
	} else if (m.g > 0.5) {
		c.rgb = tenir(c.rgb, armadura);
	} else if (m.b > 0.5) {
		c.rgb = tenir(c.rgb, escudo);
	}
	COLOR = c * COLOR;
}
