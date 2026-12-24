shader_type spatial;
// 湿沥青：Hao 提供真实 PBR 材质（Poly Haven CC0 street_asphalt 512）。
// 基础粗糙度偏高，积水 mask（低频平滑）内压低粗糙度并呈现真实平面反射：
// 镜像相机渲染场景纹理投影采样 + 弱法线扰动，霓虹闪烁同步。
// 法线 OpenGL Y+，低强度避免噪点黑斑与每帧抖动。
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D normal_tex : filter_linear_mipmap_anisotropic, repeat_enable, hint_normal;
uniform sampler2D rough_tex : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D puddle_tex : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D refl_tex : filter_linear, repeat_disable;
uniform mat4 refl_vp;
uniform vec3 cam_pos;
uniform float refl_strength : hint_range(0.0, 2.0) = 1.1;
uniform float alb_lift : hint_range(0.5, 3.0) = 1.0; // 昼夜: 白天抬沥青, 夜晚1.0原样
uniform float wetness : hint_range(0.0, 1.0) = 1.0; // 地面湿润度: 雨中升/雨停后缓降/晴天干
uniform float rain_f : hint_range(0.0, 1.0) = 0.0; // 正在下雨强度(涟漪扰动)
// 晴天阳光反光(Hao 2026-12-24): 白天晴干地面的暖色太阳镜面泛光, 必须虚化柔和
// (低频模糊带+骨料细闪, 非锐利倒影/非水坑/非整片发白); 阴天/雨天/夜晚由
// main 按昼夜天气把 sun_gloss 收掉, 雨后仍走湿润度水坑倒影, 两者不混。
uniform float sun_gloss : hint_range(0.0, 1.5) = 0.0;
uniform vec3 sun_color : source_color = vec3(1.0, 0.92, 0.78);
uniform float sun_side : hint_range(-1.0, 1.0) = 0.0; // +东(右) -西(左)
uniform float sun_low : hint_range(0.0, 1.0) = 0.0; // 清晨/黄昏低角度: 反光带更长更暖

varying vec3 wp;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float hash21(vec2 q) {
	return fract(sin(dot(q, vec2(127.1, 311.7))) * 43758.5453);
}

float vnoise(vec2 q) {
	vec2 i = floor(q);
	vec2 f = fract(q);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash21(i), hash21(i + vec2(1.0, 0.0)), f.x),
		mix(hash21(i + vec2(0.0, 1.0)), hash21(i + vec2(1.0, 1.0)), f.x), f.y);
}

void fragment() {
	// 深灰旧沥青(Hao 2026-12-24): 细颗粒(3.2m一铺)+大尺度变化层打散重复,
	// 裂缝降对比变细微, 修补块/柏油填缝/井盖/路缘积尘排水污渍
	// 摩尔纹根修(Hao 2026-12-24 判太夸张): 根因是沥青贴图导入未生成
	// mipmap, 各向异性与 LOD bias 全部失效, 掠射角高频颗粒混叠成波纹。
	// 现贴图已开 mipmap + 项目各向异性 16x; shader 再按相机距离把细
	// 颗粒/法线淡出到低频层: 近景保留沥青质感, 远景只剩大尺度明暗,
	// 移动时不闪烁爬行。bias 只留小量, 不再靠大 bias 糊掉近景。
	vec2 uv = wp.xz / 3.2;
	float cam_dist = distance(cam_pos, wp);
	float detail_fade = smoothstep(10.0, 22.0, cam_dist);
	vec3 alb_detail = texture(albedo_tex, uv,
		0.0 + clamp(sun_gloss, 0.0, 1.0) * 0.30).rgb;
	vec3 alb_low = texture(albedo_tex, uv, 3.4).rgb;
	vec3 alb = mix(alb_detail, alb_low, detail_fade * 0.75);
	float alb_mean = dot(alb, vec3(0.333));
	alb = mix(vec3(alb_mean), alb, 0.85); // 裂缝/颗粒对比收细微
	// 世界尺度骨料细颗粒: 贴图在掠射角被 mipmap 抹平后靠它保留近景
	// 沥青质感; 双倍频值噪声, 随距离淡出不产生新的混叠
	float grain = vnoise(wp.xz * 26.0) * 0.62 + vnoise(wp.xz * 61.0) * 0.38;
	alb *= 1.0 + (grain - 0.5) * 0.30 * (1.0 - detail_fade * 0.75);
	float large_var = texture(puddle_tex, wp.xz / 13.0 + vec2(0.13, 0.71)).r;
	alb *= 0.82 + 0.36 * large_var; // 大尺度明暗变化, 破平铺感
	// 修补块: 4.5m 网格随机子集, 深色补丁+边缘柏油填缝线
	vec2 cell = floor(wp.xz / vec2(4.5, 3.2));
	float cell_h = hash21(cell);
	vec2 cell_uv = fract(wp.xz / vec2(4.5, 3.2));
	float patch_on = step(0.72, cell_h);
	// 解析硬边(填缝线/井盖环)按屏幕像素足迹加宽过渡, 远处自动柔化不爬行
	float px = length(fwidth(wp.xz));
	float patch_edge = patch_on * (1.0 - smoothstep(0.0, 0.035 + px * 1.5,
		min(min(cell_uv.x, 1.0 - cell_uv.x) * 4.5,
			min(cell_uv.y, 1.0 - cell_uv.y) * 3.2)));
	alb *= 1.0 - patch_on * 0.16;
	alb *= 1.0 - patch_edge * 0.35 * (1.0 - detail_fade * 0.55); // 填缝黑线
	// 井盖: 每 13m 一个, 深色圆+边缘环
	vec2 mh_c = vec2(floor(wp.x / 13.0) * 13.0 + 6.5, 1.4);
	float mh_d = length(wp.xz - mh_c);
	alb *= 1.0 - smoothstep(0.42 + px, 0.38 - px, mh_d) * 0.38;
	alb *= 1.0 - smoothstep(0.05 + px * 1.5, 0.0, abs(mh_d - 0.40)) * 0.30
		* (1.0 - detail_fade * 0.55);
	// 路缘积尘(建筑侧 z~-2.6 与前景 z~4.6)+排水沟污渍条
	float curb = smoothstep(0.55, 0.0, abs(wp.z + 2.65))
		+ smoothstep(0.7, 0.0, abs(wp.z - 4.7));
	float drain = smoothstep(0.22, 0.0, abs(wp.z + 2.15))
		* (0.5 + 0.5 * texture(puddle_tex, wp.xz / 5.0).r);
	alb = mix(alb, alb * vec3(1.18, 1.10, 0.92) + vec3(0.012, 0.010, 0.006),
		clamp(curb, 0.0, 1.0) * 0.55);
	alb *= 1.0 - drain * 0.30;
	// 深灰基调: 整体压暗去白(夜晚靠 alb_lift=1 保持原夜观感由下式系数平衡)
	alb *= vec3(0.92, 0.93, 0.97);
	float rough_t = mix(texture(rough_tex, uv, 0.4).r,
		texture(rough_tex, uv, 3.0).r, detail_fade);
	vec3 nrm = texture(normal_tex, uv,
		0.3 + clamp(sun_gloss, 0.0, 1.0) * 0.4).rgb;
	nrm = mix(nrm, vec3(0.5, 0.5, 1.0), detail_fade * 0.72); // 远景法线淡出
	// 水坑不固定常驻: 低洼 mask 固定, 显隐/面积由湿润度驱动;
	// 干时阈值抬到 mask 之上=完全消失, 越湿水坑越大; 雨停后随湿润度缩小干涸
	float mask = texture(puddle_tex, wp.xz / 11.0).r;
	float puddle = smoothstep(mix(0.96, 0.58, wetness), mix(1.08, 0.76, wetness), mask)
		* smoothstep(0.04, 0.30, wetness);
	// 干路面相对干净明亮(保留沥青质感), 湿润压暗, 积水处更暗
	alb *= mix(mix(0.40, 0.29, wetness), 0.20, puddle) * alb_lift;
	// 前景地面轻微景深虚化感: 近镜头处对比/饱和柔化(接触阴影是独立贴片不受影响)
	float fg_soft = smoothstep(2.2, 6.0, wp.z) * clamp(sun_gloss, 0.0, 1.0) * 0.30;
	float alb_lum = dot(alb, vec3(0.333));
	alb = mix(alb, vec3(alb_lum) * vec3(1.04, 0.99, 0.90), fg_soft);
	ALBEDO = alb;
	NORMAL_MAP = nrm;
	NORMAL_MAP_DEPTH = mix(0.22, 0.08, puddle)
		* (1.0 - clamp(sun_gloss, 0.0, 1.0) * 0.65)
		* (1.0 - detail_fade * 0.6);
	// 晴天干地面粗糙度压低一档: 方向光打出宽而柔的镜面泛光(虚化, 非镜面)
	float dry_gloss = clamp(sun_gloss, 0.0, 1.0) * (1.0 - puddle) * (1.0 - wetness * 0.8);
	ROUGHNESS = mix(clamp(mix(0.88, 0.72, wetness) + rough_t * 0.25
		- dry_gloss * 0.30, 0.35, 1.0), 0.07, puddle);
	METALLIC = 0.0;
	SPECULAR = mix(0.5, 0.72, dry_gloss);

	vec4 clip = refl_vp * vec4(wp, 1.0);
	vec2 ruv = clip.xy / max(clip.w, 0.001) * 0.5 + 0.5;
	ruv.x = 1.0 - ruv.x;
	// 涟漪扰动只在下雨时明显, 雨停后平静水面倒影(扰动回落)
	vec2 distort = (nrm.xy - 0.5) * (0.0008 + puddle * (0.0012 + rain_f * 0.0035));
	vec3 refl = texture(refl_tex, clamp(ruv + distort, vec2(0.002), vec2(0.998))).rgb;

	vec3 view_dir = normalize(cam_pos - wp);
	float fres = pow(1.0 - clamp(view_dir.y, 0.0, 1.0), 3.0);
	float amt = puddle * mix(0.38, 0.68, fres)
		+ (1.0 - puddle) * mix(0.008, 0.03, wetness) * fres;
	vec3 lifted = alb * 0.16 + vec3(0.007, 0.009, 0.014);
	// 阳光反光带: 低频模糊(两层大尺度 mask 采样, 无锐边), 随太阳方位横移、
	// 低角度时带更长更靠前景; 掠射角(fres)更亮, 正午收窄。骨料细闪只点缀。
	float low_a = texture(puddle_tex, wp.xz / 9.0 + vec2(0.37, 0.11)).r;
	float low_b = texture(puddle_tex, wp.xz / 3.7 + vec2(0.73, 0.41)).r;
	float gloss_noise = 0.25 + 0.95 * smoothstep(0.30, 0.85, low_a * 0.65 + low_b * 0.35);
	float band_c = mix(1.0, 2.4, sun_low);
	float band_w = mix(2.6, 3.8, sun_low);
	float band = exp(-pow((wp.z - band_c) / band_w, 2.0));
	float side_grad = 0.72 + 0.28 * clamp(sun_side * wp.x / 14.0, -1.0, 1.0);
	float sheen = dry_gloss * band * side_grad * gloss_noise
		* mix(0.30, 1.0, fres);
	float sparkle = dry_gloss * band * pow(clamp(rough_t, 0.0, 1.0), 3.0) * 0.10;
	vec3 sun_refl = sun_color * vec3(1.06, 0.88, 0.64) * (sheen * 0.42 + sparkle);
	EMISSION = refl * amt * refl_strength + lifted * (1.0 - puddle * 0.55) + sun_refl;
}
