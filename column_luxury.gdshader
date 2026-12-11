shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

uniform sampler2D albedo_texture : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D noise_texture : filter_linear_mipmap, repeat_enable;

uniform vec4 marble_color : source_color = vec4(0.92, 0.88, 0.80, 1.0);
uniform vec4 gold_color : source_color = vec4(0.96, 0.78, 0.25, 1.0);
uniform vec4 accent_velvet : source_color = vec4(0.45, 0.12, 0.16, 1.0);

uniform float uv_scale = 0.25;
uniform float marble_contrast = 0.30;
uniform float grunge_strength = 0.20;
uniform float flutes_count = 20.0;
uniform float flute_depth = 0.35;
uniform float cylinder_height = 6.0; // Просто впиши сюда Height из инспектора CSGCylinder3D!

varying vec3 world_pos;
varying vec3 world_norm;
varying float local_y;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_norm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	local_y = VERTEX.y; // В локальных координатах CSGCylinder3D центр всегда в 0.0!
}

void fragment() {
	vec3 w_norm = normalize(world_norm);
	float angle = atan(w_norm.z, w_norm.x);
	vec2 col_uv = vec2(angle * 0.5, world_pos.y) * uv_scale;

	float n = texture(noise_texture, col_uv * 0.4).r;
	vec3 raw_tex = texture(albedo_texture, col_uv + vec2(n * 0.04)).rgb;
	vec3 marble = mix(vec3(1.0), raw_tex, marble_contrast) * mix(1.0 - grunge_strength, 1.0 + grunge_strength * 0.3, n);

	// Переводим локальный Y (-Height/2 .. +Height/2) в 0.0 (самый низ) .. 1.0 (самый верх)
	float h = clamp((local_y / max(cylinder_height, 0.1)) + 0.5, 0.0, 1.0);

	if (h < 0.08 || h > 0.92) {
		ALBEDO = gold_color.rgb;
		METALLIC = 0.88;
		ROUGHNESS = 0.20;
	} else if ((h >= 0.08 && h < 0.11) || (h > 0.89 && h <= 0.92)) {
		ALBEDO = accent_velvet.rgb * marble;
		METALLIC = 0.0;
		ROUGHNESS = 0.85;
	} else {
		float wave = cos(angle * flutes_count);
		float d_wave = -sin(angle * flutes_count);

		float cavity = mix(0.78, 1.05, wave * 0.5 + 0.5);
		ALBEDO = marble_color.rgb * marble * cavity;
		METALLIC = 0.0;
		ROUGHNESS = 0.22;

		vec3 world_tangent = normalize(vec3(-w_norm.z, 0.0, w_norm.x) + vec3(0.0001));
		vec3 view_tangent = normalize((VIEW_MATRIX * vec4(world_tangent, 0.0)).xyz);
		NORMAL = normalize(NORMAL + view_tangent * d_wave * flute_depth);
	}
}
