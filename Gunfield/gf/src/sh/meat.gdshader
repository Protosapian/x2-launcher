shader_type spatial;
render_mode cull_disabled;
#include "man.gdshaderinc"
void vertex() {
	bp = CUSTOM0.xyz;
	headw = CUSTOM0.w;
	limb = COLOR;
	lt = UV2.x;
	bn = NORMAL;
	VERTEX -= NORMAL * (.008 + .022 * textureLod(noise_t, bp.xy * 7. + bp.z * 5., 0.).g * step(.5, headw) + .003);
}
void fragment() {
	vec3 nz = tri_noise(bp * 5.);
	vec3 nf = tri_noise(bp * 17.);
	if (gone(nz)) {
		discard;
	}
	float near = 0.;
	float deep = 0.;
	for (int i = 0; i < nw; i++) {
		float R = wound[i].w;
		float d = length(bp - wound[i].xyz) + ((nz.g - .5) * .9 + (nf.b - .5) * .5) * R;
		if (winfo[i].y > .5) {
			float e = winfo[i].y > 1.5 ? 1.2 : 1.5;
			near = max(near, 1. - smoothstep(R * e, R * (e + .2), d));
			deep = max(deep, 1. - smoothstep(R * .25, R * .8, d));
			if (winfo[i].y > 1.5 && d < R * .86) {
				discard;
			}
		}
	}
	for (int k = 0; k < 5; k++) {
		if (cuts[k] < 9. && weight(k) > .3) {
			near = max(near, step(abs(lt - cuts[k]), .06));
		}
	}
	if (near < .01) {
		discard;
	}
	vec3 c = tri_flesh(bp * 8.) * vec3(.5, .32, .32);
	c = mix(c, c * .28, deep);
	if (!FRONT_FACING) {
		c = c * .3 + vec3(.03, .0, .0);
	}
	ALBEDO = c;
	ROUGHNESS = .34 + .3 * nf.g;
	SPECULAR = .4;
}
