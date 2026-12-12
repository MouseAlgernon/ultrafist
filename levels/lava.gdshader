shader_type spatial;
render_mode unshaded, fog_disabled;

uniform sampler2D noise_tex : repeat_enable, filter_linear;
uniform vec3 color_crust : source_color = vec3(0.18, 0.03, 0.01);  // Тёмная остывшая корка
uniform vec3 color_lava : source_color = vec3(0.95, 0.22, 0.02);   // Раскалённая магма
uniform vec3 color_bright : source_color = vec3(1.0, 0.78, 0.15);  // Ярко-жёлтые трещины
uniform float tiling : hint_range(1.0, 20.0) = 6.0;
uniform float speed : hint_range(0.01, 0.5) = 0.05;

void fragment() {
	vec2 uv = UV * tiling;
	// Два слоя шума плывут навстречу друг другу — лава "бурлит" без швов
	float n1 = texture(noise_tex, uv + vec2(TIME * speed, TIME * speed * 0.6)).r;
	float n2 = texture(noise_tex, uv * 1.4 - vec2(TIME * speed * 0.8, TIME * speed * 0.4)).r;
	float heat = (n1 + n2) * 0.5;

	// Градиент: тёмная корка -> красная лава -> ярко-жёлтые прожилки
	vec3 col = mix(color_crust, color_lava, smoothstep(0.28, 0.58, heat));
	col = mix(col, color_bright, smoothstep(0.58, 0.78, heat));

	ALBEDO = col * 1.35;
}
