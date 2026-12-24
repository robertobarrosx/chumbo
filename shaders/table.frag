#version 460 core
#include "common.glsl"
// Relights the path-traced table: albedo times the sum of baked light passes.
uniform vec2 uSize;
uniform vec3 uLamp;
uniform vec3 uFill;
uniform vec3 uMuzzle;
uniform vec3 uCan1;
uniform vec3 uCan2;
uniform vec3 uRed;
uniform vec2 uSwing;     // lamp centre offset, px
uniform vec4 uSpot;      // free point light: xy px, radius px, intensity
uniform vec3 uSpotColor;
uniform vec2 uDark;      // per-side darkness (top, bottom), 0..1
uniform vec3 uHide;      // leather of the wheel, linear
uniform vec3 uFelt;      // cloth of the trays, linear
uniform sampler2D tAlbedo;
uniform sampler2D tL1;
uniform sampler2D tL2;
out vec4 fragColor;

float cone(vec2 d) { float q = 1.0 + dot(d, d) / 1.21e6; return 1.0 / (q * q); }

void main() {
  vec2 p = FlutterFragCoord().xy;
  vec2 uv = p / uSize;
  vec3 a = toLinear(texture(tAlbedo, uv).rgb);
  vec3 l1 = texture(tL1, uv).rgb; l1 *= l1;
  vec3 l2 = texture(tL2, uv).rgb; l2 *= l2;
  vec2 c = p - uSize * 0.5;
  // Every mode has its own leather and its own cloth. Both are told from the
  // gold, the brass and the wood around them by their hue; grain, stains and
  // seams stay.
  float gold = a.g / max(a.r, 1e-4), green = (a.g - a.r) / max(a.g, 1e-4), far = abs(c.y);
  float hide = (1.0 - smoothstep(0.16, 0.42, gold)) * (1.0 - smoothstep(396.0, 404.0, length(c)));
  float felt = smoothstep(0.05, 0.35, green) * step(430.0, far) * step(far, 890.0);
  a = mix(a, uHide * (a.r / 0.078), hide);
  a = mix(a, uFelt * (a.g / 0.0262), felt);
  // The bake has the lamp at rest: rescale by where it hangs right now.
  float swing = clamp(cone(c - uSwing) / cone(c), 0.25, 2.2);
  vec3 light = uLamp * l1.r * swing + uFill * l1.g + uMuzzle * l1.b
             + uCan1 * l2.r + uCan2 * l2.g + uRed * l2.b;
  vec2 s = p - uSpot.xy;
  light += uSpotColor * uSpot.w / (1.0 + dot(s, s) / (uSpot.z * uSpot.z));
  float side = smoothstep(-0.25, 0.25, c.y / uSize.y);
  light *= 1.0 - mix(uDark.x, uDark.y, side);
  fragColor = vec4(develop(a * light), 1.0);
}
