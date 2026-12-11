shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

uniform sampler2D albedo_texture : source_color, filter_linear_mipmap, repeat_enable;

uniform vec4 tread_marble_color : source_color = vec4(0.92, 0.90, 0.85, 1.0); // Светлый мрамор верха ступеньки
uniform vec4 riser_velvet_color : source_color = vec4(0.45, 0.08, 0.12, 1.0); // Бордовый бархат спереди
uniform vec4 side_panel_color : source_color = vec4(0.22, 0.24, 0.26, 1.0);   // Тёмный мрамор сбоку
uniform vec4 gold_color : source_color = vec4(0.96, 0.78, 0.25, 1.0);         // Золотая окантовка

uniform float border_width : hint_range(0.01, 0.2) = 0.05; // Толщина золотой рамки по краям
uniform float tiles_across = 4.0;                          // Сколько плиток помещается по ширине ступеньки

varying flat vec3 flat_normal;

void vertex() {
	flat_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec3 f_norm = normalize(flat_normal);
	vec2 uv = fract(UV);
	vec3 marble = mix(vec3(1.0), texture(albedo_texture, UV * 2.0).rgb, 0.25);

	// Расстояние до ближайшего края грани (0.0 на самом краю, 0.5 в центре)
	vec2 dist_to_edge = min(uv, 1.0 - uv);
	float min_edge = min(dist_to_edge.x, dist_to_edge.y);
	float is_gold_border = 1.0 - step(border_width, min_edge);

	vec3 final_col = tread_marble_color.rgb;
	float final_met = 0.0;
	float final_rough = 0.25;

	// 1. ВЕРХ СТУПЕНЬКИ (куда наступает игрок) -> Плитка ровно в размер + золотая рамка
	if (f_norm.y > 0.6) {
		float tile_seam = 1.0 - step(0.02, fract(uv.x * tiles_across));
		float gold_mask = max(is_gold_border, tile_seam);
		final_col = mix(tread_marble_color.rgb * marble, gold_color.rgb, gold_mask);
		final_met = gold_mask * 0.88;
		final_rough = mix(0.15, 0.22, gold_mask);
	}
	// 2. ПЕРЕДНЯЯ ИЛИ БОКОВАЯ ГРАНЬ -> Различаем по ширине (подступенок vs боковина)
	else {
		// На боковой грани лестницы делаем мраморную панель в золотой рамке
		// На переднем торце ступеньки — бордовый бархат с золотым порогом
		bool is_side = (abs(f_norm.x) > 0.6); // Если лестница идет вдоль оси Z; поменяйте на f_norm.z, если вдоль X
		if (is_side) {
			final_col = mix(side_panel_color.rgb * marble, gold_color.rgb, is_gold_border);
			final_met = is_gold_border * 0.88;
			final_rough = mix(0.30, 0.22, is_gold_border);
		} else {
			final_col = mix(riser_velvet_color.rgb * marble, gold_color.rgb, is_gold_border);
			final_met = is_gold_border * 0.88;
			final_rough = mix(0.85, 0.22, is_gold_border);
		}
	}

	ALBEDO = final_col;
	METALLIC = final_met;
	ROUGHNESS = final_rough;
}
