shader_type canvas_item;

uniform float fov_bend : hint_range(-0.3, 0.3) = -0.085;
uniform float edge_stretch : hint_range(0.85, 1.15) = 0.80;
uniform float chromatic_aberration : hint_range(0.0, 0.01) = 0.0025;

void fragment() {
	vec2 centered = (UV - 0.5) * 2.0;
	float r2 = dot(centered, centered);

	vec2 distorted = centered * (1.0 + fov_bend * r2) / edge_stretch;
	vec2 uv = distorted * 0.5 + 0.5;

	if (uv.x < 0.0 || uv.x > 1.0 || uv.y < 0.0 || uv.y > 1.0) {
		COLOR = vec4(0.0);
	} else {
		vec2 ca = centered * r2 * chromatic_aberration;
		float r = texture(TEXTURE, uv + ca).r;
		float g = texture(TEXTURE, uv).g;
		float b = texture(TEXTURE, uv - ca).b;
		float a = texture(TEXTURE, uv).a;
		COLOR = vec4(r, g, b, a);
	}
}
