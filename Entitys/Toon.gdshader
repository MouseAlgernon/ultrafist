shader_type spatial;
render_mode unshaded, fog_disabled, depth_test_disabled, depth_draw_never;

uniform sampler2D screen_tex : hint_screen_texture, filter_nearest;
uniform float color_depth : hint_range(4.0, 32.0) = 14.0;      // Битность цвета (меньше = жестче ретро)
uniform float dither_strength : hint_range(0.0, 1.0) = 0.45;   // Сила PS1-сетки в тенях
uniform float min_visibility : hint_range(0.0, 0.4) = 0.14;    // Подсветка тёмных углов (убирает слепые зоны)
uniform float contrast : hint_range(0.8, 1.6) = 1.18;

// Матрица дизеринга Байера 4x4 (классика PS1 / ULTRAKILL)
float bayer4x4(vec2 pos) {
	int x = int(mod(pos.x, 4.0));
	int y = int(mod(pos.y, 4.0));
	int index = y * 4 + x;
	float m[16] = float[16](
		0.0,  8.0,  2.0, 10.0,
		12.0, 4.0, 14.0,  6.0,
		3.0, 11.0,  1.0,  9.0,
		15.0, 7.0, 13.0,  5.0
	);
	return (m[index] / 16.0) - 0.5;
}

void vertex() {
	POSITION = vec4(VERTEX.xy, 1.0, 1.0);
}

void fragment() {
	vec3 col = texture(screen_tex, SCREEN_UV).rgb;

	// Вытягиваем тёмные углы без пересвета ярких ламп
	col = max(col, vec3(min_visibility) * (0.4 + col * 2.5));
	col = (col - 0.5) * contrast + 0.5;

	// Накладываем дизеринг по экранным пикселям
	float dither = bayer4x4(FRAGCOORD.xy) * (dither_strength / color_depth);
	col = floor((col + dither) * color_depth + 0.5) / color_depth;

	ALBEDO = clamp(col, 0.0, 1.0);
}
