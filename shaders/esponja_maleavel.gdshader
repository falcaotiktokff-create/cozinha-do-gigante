shader_type canvas_item;

uniform float impact_x : hint_range(0.0, 1.0) = 0.5;
uniform float dent_amount : hint_range(0.0, 1.0) = 0.0;
uniform float wobble_amount : hint_range(0.0, 1.0) = 0.0;
uniform float wobble_time = 0.0;

void fragment() {
	float top_factor = pow(clamp(1.0 - UV.y, 0.0, 1.0), 1.45);

	float dist_x = abs(UV.x - impact_x);
	float dent = exp(-dist_x * dist_x * 13.0) * dent_amount * 0.24 * top_factor;
	float tilt = (UV.x - 0.5) * (impact_x - 0.5) * dent_amount * 0.16 * top_factor;

	float wave_x = sin(wobble_time * 24.0 + UV.y * 5.0) * wobble_amount * 0.045 * top_factor;
	float wave_y = cos(wobble_time * 20.0 + UV.x * 6.0) * wobble_amount * 0.035 * top_factor;

	vec2 warped_uv = vec2(UV.x - wave_x, UV.y - dent - tilt - wave_y);

	if (warped_uv.x < 0.0 || warped_uv.x > 1.0 || warped_uv.y < 0.0 || warped_uv.y > 1.0) {
		COLOR = vec4(0.0);
	} else {
		COLOR = texture(TEXTURE, warped_uv) * COLOR;
	}
}
