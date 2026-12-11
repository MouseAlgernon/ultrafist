shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

uniform sampler2D albedo_texture : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D noise_texture : filter_linear_mipmap, repeat_enable;

// Отдельные цвета для пола, стен и потолка в одном материале!
uniform vec4 floor_color : source_color = vec4(0.32, 0.34, 0.38, 1.0);
uniform vec4 wall_color : source_color = vec4(0.82, 0.80, 0.78, 1.0);
uniform vec4 ceiling_color : source_color = vec4(0.22, 0.14, 0.18, 1.0);

uniform float uv_scale = 0.15;
uniform float macro_scale_ratio = 0.23;
uniform float patch_frequency = 0.05;
uniform float layer2_angle = 37.0;
uniform float blend_sharpness : hint_range(0.01, 0.49) = 0.25;

uniform float grunge_strength = 0.2;
uniform float metallic_val : hint_range(0.0, 1.0) = 0.0;
uniform float roughness_val : hint_range(0.0, 1.0) = 0.35;

varying vec3 world_pos;
varying flat vec3 raw_normal;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	raw_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec3 abs_norm = abs(raw_normal);
	vec2 proj = world_pos.xz;
	if (abs_norm.x > abs_norm.y && abs_norm.x > abs_norm.z) {
		proj = world_pos.zy;
	} else if (abs_norm.z > abs_norm.y) {
		proj = world_pos.xy;
	}

	float macro_noise = texture(noise_texture, proj * patch_frequency).r;

	vec2 uv1 = proj * uv_scale;
	vec3 tex1 = texture(albedo_texture, uv1).rgb;

	float rad = radians(layer2_angle);
	float c = cos(rad);
	float s = sin(rad);
	vec2 rot_proj = vec2(proj.x * c - proj.y * s, proj.x * s + proj.y * c);
	vec2 uv2 = rot_proj * (uv_scale * macro_scale_ratio) + vec2(0.37, 0.71);
	vec3 tex2 = texture(albedo_texture, uv2).rgb;

	float blend_mask = smoothstep(0.5 - blend_sharpness, 0.5 + blend_sharpness, macro_noise);
	vec3 tex_col = mix(tex1, tex2, blend_mask);

	// Выбираем цвет в зависимости от того, пол это, потолок или стена
	vec3 surface_tint = wall_color.rgb;
	if (raw_normal.y > 0.6) {
		surface_tint = floor_color.rgb; // Пол (нормаль смотрит вверх)
	} else if (raw_normal.y < -0.6) {
		surface_tint = ceiling_color.rgb; // Потолок (нормаль смотрит вниз)
	} else if (abs_norm.x > abs_norm.z) {
		surface_tint *= 0.85; // Перпендикулярные стены темнее на 15%, чтобы читались все углы!
	}

	float shade = mix(1.0 - grunge_strength, 1.0 + grunge_strength * 0.3, macro_noise);
	ALBEDO = tex_col * surface_tint * shade;

	METALLIC = metallic_val;
	ROUGHNESS = clamp(roughness_val + (macro_noise - 0.5) * 0.1, 0.05, 1.0);
}
