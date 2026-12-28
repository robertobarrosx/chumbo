#include <flutter/runtime_effect.glsl>
precision highp float;

float hash(vec2 p) {
  p = fract(p * vec2(123.34, 456.21));
  p += dot(p, p + 45.32);
  return fract(p.x * p.y);
}
float vnoise(vec2 p) {
  vec2 i = floor(p), f = fract(p);
  f = f * f * (3.0 - 2.0 * f);
  return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x),
             mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}
float fbm3(vec2 p) {
  float v = 0.5 * vnoise(p); p = p * 2.03 + 17.1;
  v += 0.25 * vnoise(p); p = p * 2.01 + 9.2;
  return v + 0.125 * vnoise(p);
}
// The fire of the house is blue, until the one that ends its night comes up. The light
// of either hangs in the air over the cellar: a beam as wide as the [mouth] it comes
// out of, opening as it rises, in slow streaks away from the fire at [from].
const vec3 COLD = vec3(0.13, 0.38, 1.0), GOLD = vec3(1.0, 0.50, 0.15);
float beam(vec2 c, float mouth, vec2 from, float t) {
  float r = length(c) / max(mouth, 1.0), up = clamp(1.0 - (r - 1.0) / 0.60, 0.0, 1.0);
  if (up <= 0.0) return 0.0;
  vec2 v = c - from;
  float far = length(v);
  vec2 w = v / (far + 1.0);
  float streaks = vnoise(w * 5.0 + vec2(t * 0.21, 3.0)) * vnoise(w * 11.0 - vec2(5.0, t * 0.34));
  // Straight down there is less of that air to look through.
  up *= up * (0.22 + 0.78 * smoothstep(0.10, 1.0, r));
  return up * mix(0.85, 0.35 + 2.0 * streaks, smoothstep(10.0, 130.0, far)) / (1.0 + far * far / 4.0e4);
}
vec3 toLinear(vec3 c) { return c * (c * (c * 0.305306 + 0.682171) + 0.012523); }

// Scene-linear to display. Every lit surface goes through this exact curve, so
// separately drawn sprites stay in the same photographic world as the table.
vec3 develop(vec3 x) {
  x = max(x, 0.0);
  // Bleed very bright channels into the others, as film does: fire goes white.
  float peak = max(x.r, max(x.g, x.b));
  x += max(peak - 1.6, 0.0) * vec3(0.10, 0.075, 0.05);
  vec3 y = clamp((x * (2.51 * x + 0.03)) / (x * (2.43 * x + 0.59) + 0.14), 0.0, 1.0);
  y = pow(y, vec3(1.0 / 2.2));
  float l = dot(y, vec3(0.299, 0.587, 0.114));
  // Teal in the shadows, amber in the highlights.
  y += (1.0 - smoothstep(0.0, 0.42, l)) * vec3(-0.006, 0.004, 0.012);
  y = mix(vec3(l), y, 1.08);
  return clamp(y, 0.0, 1.0);
}
