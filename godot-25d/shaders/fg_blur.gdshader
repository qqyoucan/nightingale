shader_type canvas_item;
// 前景失焦：前景层（车辆/栏杆/电缆/前景人影）单独渲染到 SubViewport，
// 在此做 alpha 加权多点模糊后合成到主画面。Compatibility 无原生 DOF 的移轴式实现。
uniform float radius : hint_range(0.0, 16.0) = 7.0;

void fragment() {
	vec2 px = TEXTURE_PIXEL_SIZE;
	vec4 acc = vec4(0.0);
	float wsum = 0.0;
	// 13 点泊松盘采样
	vec2 taps[13] = vec2[](
		vec2(0.0, 0.0), vec2(0.94, 0.34), vec2(-0.94, 0.34),
		vec2(0.34, 0.94), vec2(-0.34, 0.94), vec2(0.71, -0.71),
		vec2(-0.71, -0.71), vec2(0.0, -1.0), vec2(1.0, 0.0),
		vec2(-1.0, 0.0), vec2(0.45, 0.45), vec2(-0.45, -0.45),
		vec2(0.45, -0.45));
	for (int i = 0; i < 13; i++) {
		vec4 c = texture(TEXTURE, UV + taps[i] * px * radius);
		float w = (i == 0) ? 2.0 : 1.0;
		acc += vec4(c.rgb * c.a, c.a) * w;
		wsum += w;
	}
	acc /= wsum;
	vec3 rgb = acc.a > 0.001 ? acc.rgb / acc.a : vec3(0.0);
	COLOR = vec4(rgb, clamp(acc.a * 1.55, 0.0, 1.0));
}
