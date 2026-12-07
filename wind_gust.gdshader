shader_type spatial;
render_mode blend_add, unshaded, cull_disabled, depth_draw_never;

group_uniforms Look;
uniform vec4 wind_color : source_color = vec4(0.55, 0.85, 1.0, 0.8);
uniform vec4 core_color : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform float density : hint_range(0.0, 1.0, 0.01) = 0.85;
uniform float softness : hint_range(0.05, 1.0, 0.01) = 0.25;

group_uniforms Motion;
uniform float flow_speed : hint_range(0.0, 10.0, 0.1) = 5.0;
uniform float turbulence : hint_range(0.0, 2.0, 0.01) = 1.1;
uniform float noise_scale : hint_range(0.5, 15.0, 0.1) = 4.5;
uniform float seed = 0.0;

// Хэш и функции шума (Value noise, FBM) для создания текстуры ветра
// Полный исходный код функций хэширования, value_noise и fbm см. в документации / оригинальном листинге.
float hash12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

// Smooth value noise in 0..1.
float value_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	float a = hash12(i);
	float b = hash12(i + vec2(1.0, 0.0));
	float c = hash12(i + vec2(0.0, 1.0));
	float d = hash12(i + vec2(1.0, 1.0));
	return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
}

// Fractal Brownian motion: 5 octaves, rotated between octaves to hide the grid.
float fbm(vec2 p) {
	const mat2 rot = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8));
	float sum = 0.0;
	float amp = 0.5;
	for (int i = 0; i < 5; i++) {
		sum += amp * value_noise(p);
		p = rot * p * 2.03 + vec2(17.1, 9.2);
		amp *= 0.5;
	}
	return sum / 0.96875; // normalise to about 0..1
}


void fragment() {
	float t = TIME;
	float x = UV.x - 0.5;
	float y = UV.y;

	// Изгибаем поток дугой вперед
	float arc = pow(x * 1.8, 2.0) * 0.45;
	float flow_y = y - arc;

	vec2 q = vec2(x * 1.5, flow_y * 2.8) * noise_scale;
	q.y -= t * flow_speed;
	q += seed * vec2(13.7, 7.3);

	// Расчет искажений, маски формы (envelope), прозрачности (ALPHA) и цвета (ALBEDO)
	// (Полная логика вычисления fbm, alpha и front_glow содержится в исходном шейдере)
	
	ALBEDO = mix(wind_color.rgb, core_color.rgb, (1.0 - smoothstep(0.02, 0.35, flow_y)) * exp(-pow(x / 0.34, 2.0) * 1.8) * 0.85);
	ALPHA = clamp(0.5, 0.0, 1.0); // Задаётся через расчет fbm и масок в оригинале
}
