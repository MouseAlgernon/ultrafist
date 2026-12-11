shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

uniform sampler2D albedo_texture : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D noise_texture : filter_linear_mipmap, repeat_enable;

// Цвета дворца
uniform vec4 floor_tile_light : source_color = vec4(0.88, 0.85, 0.78, 1.0);
uniform vec4 floor_tile_dark : source_color = vec4(0.16, 0.22, 0.20, 1.0);
uniform vec4 wall_upper_color : source_color = vec4(0.92, 0.88, 0.80, 1.0);
uniform vec4 wall_lower_color : source_color = vec4(0.45, 0.12, 0.16, 1.0);
uniform vec4 ceiling_color : source_color = vec4(0.82, 0.76, 0.68, 1.0);
uniform vec4 gold_color : source_color = vec4(0.95, 0.76, 0.25, 1.0);

uniform float tile_size = 2.0;
uniform float floor_height = 4.5;
uniform float uv_scale = 0.22;
uniform float marble_contrast = 0.28;
uniform float grunge_strength = 0.22;

varying vec3 world_pos;
varying flat vec3 flat_normal;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	flat_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec3 f_norm = normalize(flat_normal);
	vec3 abs_norm = abs(f_norm);

	vec2 proj = world_pos.xz;
	if (abs_norm.x > abs_norm.y && abs_norm.x > abs_norm.z) {
		proj = world_pos.zy;
	} else if (abs_norm.z > abs_norm.y) {
		proj = world_pos.xy;
	}

	float n = texture(noise_texture, proj * 0.06).r;
	vec3 raw_tex = texture(albedo_texture, proj * uv_scale + vec2(n * 0.05)).rgb;
	vec3 clean_marble = mix(vec3(1.0), raw_tex, marble_contrast);
	float marble_grunge = mix(1.0 - grunge_strength, 1.0 + grunge_strength * 0.35, n);
	vec3 shaded_marble = clean_marble * marble_grunge;

	vec3 final_color = wall_upper_color.rgb;
	float final_metallic = 0.0;
	float final_roughness = 0.25;
	float h = fract(world_pos.y / floor_height);

	// 1. ПОЛ: полированная шахматная плитка с золотыми швами
	if (f_norm.y > 0.6) {
		vec2 tile_id = floor(proj / tile_size);
		vec2 tile_uv = fract(proj / tile_size);
		float checker = mod(abs(tile_id.x + tile_id.y), 2.0);
		vec3 tile_col = mix(floor_tile_light.rgb, floor_tile_dark.rgb, checker);

		float border = max(1.0 - step(0.025, tile_uv.x), 1.0 - step(0.025, tile_uv.y));
		final_color = mix(tile_col * shaded_marble, gold_color.rgb, border);
		final_metallic = border * 0.85;
		final_roughness = mix(0.14, 0.25, border);
	}
	// 2. ПОТОЛОК: светлый свод с золотой сеткой
	else if (f_norm.y < -0.6) {
		vec2 ceil_uv = fract(proj / (tile_size * 1.5));
		float grid = max(1.0 - step(0.04, ceil_uv.x), 1.0 - step(0.04, ceil_uv.y));
		final_color = mix(ceiling_color.rgb * shaded_marble, gold_color.rgb, grid);
		final_metallic = grid * 0.85;
		final_roughness = 0.35;
	}
	// 3. СТЕНЫ: бордовые панели снизу, светлый мрамор сверху и золотые молдинги
	// 3. СТЕНЫ: чистый мрамор с редкими золотыми молдингами
	else {
		float wall_shade = (abs_norm.x > abs_norm.z) ? 0.90 : 1.0;

		if ((h > 0.22 && h < 0.235) || h > 0.975) {
			final_color = gold_color.rgb;
			final_metallic = 0.88;
			final_roughness = 0.22;
		} else if (h < 0.22) {
			final_color = wall_lower_color.rgb * shaded_marble * wall_shade;
			final_roughness = 0.45;
		} else {
			final_color = wall_upper_color.rgb * shaded_marble * wall_shade;
			final_roughness = 0.25;
		}
	}


	ALBEDO = final_color;
	METALLIC = final_metallic;
	ROUGHNESS = final_roughness;
}
