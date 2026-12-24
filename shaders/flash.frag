#version 460 core
#include "common.glsl"
// Muzzle blast, pointing to +x from (0.3, 0.5). Pure light (alpha 0).
uniform vec2 uSize;
uniform float uAge;
uniform float uSeed;
uniform float uPower;
out vec4 fragColor;

void main() {
  vec2 p = (FlutterFragCoord().xy / uSize - vec2(0.30, 0.5)) * vec2(2.0, 2.0 * uSize.y / uSize.x);
  float r = length(p), a = atan(p.y, p.x);
  float open = 1.0 - pow(1.0 - clamp(uAge * 5.0, 0.0, 1.0), 3.0);
  float decay = pow(max(1.0 - uAge, 0.0), 2.4);
  // Uneven petals of burning gas.
  float pet = vnoise(vec2(a * 3.2 + uSeed * 20.0, uSeed * 7.0)) * 0.65
            + vnoise(vec2(a * 9.0 - uSeed * 11.0, 3.0 + uSeed)) * 0.35;
  float fwd = pow(max(cos(a), 0.0), 2.2);
  float reach = open * (0.16 + 0.34 * pet + 1.15 * fwd * (0.55 + 0.45 * pet));
  float turb = fbm3(p * 9.0 + vec2(-uAge * 9.0, uSeed * 50.0));
  float fire = smoothstep(reach, reach * 0.25, r + (turb - 0.42) * 0.30);
  float core = smoothstep(reach * 0.62, 0.0, r + (turb - 0.42) * 0.14);
  // Hot streaks of unburnt powder.
  float rays = pow(vnoise(vec2(a * 26.0 + uSeed * 90.0, 1.0)), 7.0) * fwd * smoothstep(1.35 * open, 0.1, r) * 2.2;
  vec3 c = fire * vec3(1.0, 0.36, 0.07) * 1.5 + core * vec3(1.0, 0.86, 0.62) * 2.2 + rays * vec3(1.0, 0.62, 0.25);
  c += vec3(1.0, 0.50, 0.18) * 0.060 / (0.05 + r * r) * smoothstep(1.15, 0.2, r);
  vec2 e = abs(FlutterFragCoord().xy / uSize - 0.5) * 2.0;
  c *= smoothstep(1.0, 0.78, max(e.x, e.y));
  c = c * decay * uPower;
  fragColor = vec4(1.0 - exp(-c), 0.0);
}
