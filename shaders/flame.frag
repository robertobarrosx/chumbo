#version 460 core
#include "common.glsl"
// Candle flame with its halo. Output has alpha 0: pure light added to the scene.
uniform vec2 uSize;      // quad, wick at (0.5, 0.72)
uniform float uTime;
uniform float uSeed;
uniform float uPower;    // 0 out .. 1 steady, above 1 flares
uniform float uWind;     // -1..1 sideways bend
uniform float uGain;     // brightness, leaves the shape alone
uniform float uCold;     // 0 wax and wick .. 1 the blue fire of the house; -1 gold down to its foot
out vec4 fragColor;

void main() {
  vec2 q = FlutterFragCoord().xy / uSize;
  vec2 p = vec2((q.x - 0.5) * uSize.x, (0.72 - q.y) * uSize.y) / 100.0;  // units, y up from the wick
  float t = uTime + uSeed * 37.0;
  float h = clamp(p.y / (0.92 * max(uPower, 0.05)), -0.3, 1.5);
  float sway = (vnoise(vec2(t * 1.7, uSeed * 9.0)) - 0.5) * 0.16
             + (vnoise(vec2(t * 6.5, p.y * 2.2 - t * 5.0)) - 0.5) * 0.10;
  float hh = max(h, 0.0);
  p.x -= (sway + uWind * 0.75) * hh * hh * 0.9 + uWind * 0.10 * hh;
  // Teardrop: round at the wick, long tapering tip.
  float w = 0.150 * sqrt(clamp(hh + 0.12, 0.0, 1.0)) * pow(clamp(1.02 - hh, 0.0, 1.0), 0.72) * 1.55;
  w *= 0.55 + 0.45 * min(uPower, 1.3);
  float d = abs(p.x) / max(w, 0.002);
  float body = smoothstep(1.0, 0.45, d) * smoothstep(-0.10, 0.03, h) * smoothstep(1.02, 0.80, h);
  float core = smoothstep(0.75, 0.05, d) * smoothstep(0.02, 0.24, h) * smoothstep(0.92, 0.45, h);
  float cold = max(uCold, 0.0), blue = smoothstep(1.1, 0.5, d) * smoothstep(-0.12, 0.0, h) * smoothstep(0.30, 0.04, h) * (1.0 + min(uCold, 0.0));
  vec3 skin = mix(vec3(1.0, 0.42, 0.07), vec3(0.05, 0.19, 1.0), cold), heart = mix(vec3(1.0, 0.70, 0.24), vec3(0.20, 0.58, 1.0), cold);
  vec3 c = body * mix(skin, heart, core) + core * mix(vec3(0.75, 0.62, 0.42), vec3(0.40, 0.66, 0.92), cold);
  c = mix(c, mix(vec3(0.10, 0.22, 0.75), vec3(0.22, 0.08, 0.60), cold), blue * 0.62);
  float r = length((p - vec2(0.0, 0.30)) * vec2(1.0, 0.88));
  float flick = 0.86 + 0.14 * vnoise(vec2(t * 8.0, uSeed));
  float edge = smoothstep(1.0, 0.55, length(q - vec2(0.5, 0.56)) * 2.0);
  c += flick * edge * (0.150 / (0.16 + r * r * 5.0) - 0.022) * mix(vec3(1.0, 0.46, 0.13), vec3(0.10, 0.32, 1.0), cold) * 0.62;
  fragColor = vec4(max(c, 0.0) * clamp(uPower, 0.0, 1.0) * uGain, 0.0);
}
