#version 460 core
#include "common.glsl"
// The glass of the phone, broken where a shot landed. Every fracture has a dark
// side and a bright one, and only shines where a flame is near enough to catch.
uniform vec2 uSize;
uniform vec3 uFlame1;    // place in the picture (0..1), strength
uniform vec3 uFlame2;
uniform vec3 uFlame3;
uniform vec3 uFlame4;
uniform vec3 uRoom;      // what the lamp and the blast send it
uniform vec2 uShade;     // one fracture's width away from the light
uniform float uGrown;    // how far the fractures have run from the hole
uniform float uAlpha;
uniform sampler2D tGlass;
out vec4 fragColor;

float caught(vec3 flame, vec2 q) {
  vec2 d = q - flame.xy;
  return flame.z / (1.0 + dot(d, d) * 26.0);
}

void main() {
  vec2 q = FlutterFragCoord().xy / uSize;
  float run = 1.0 - smoothstep(uGrown - 0.10, uGrown, length(q - 0.5) * 1.42);
  vec4 c = texture(tGlass, q) * run;
  float under = texture(tGlass, q - uShade).a * run;
  // Where the shot went through there is no glass left to shine.
  float bright = max(c.r, max(c.g, c.b)), hole = max(c.a - bright * 1.3, 0.0);
  float fire = caught(uFlame1, q) + caught(uFlame2, q) + caught(uFlame3, q) + caught(uFlame4, q);
  vec3 shine = c.rgb * (uRoom + vec3(1.0, 0.76, 0.44) * fire);
  float dark = max(under * 0.55 * (1.0 - c.a), hole * 0.9);
  fragColor = clamp(vec4(shine, dark) * uAlpha, 0.0, 1.0);
}
