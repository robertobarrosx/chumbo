#version 460 core
#include "common.glsl"
// Only mounted for the moments after a blast: lens shock, double vision, washed colour.
uniform vec2 uSize;
uniform float uShock;    // chromatic split and radial smear
uniform float uSway;     // drunken double image
uniform float uGrey;
uniform float uTime;
uniform vec2 uCenter;    // 0..1
uniform sampler2D tScene;
out vec4 fragColor;

// No vertical flip for OpenGL, whatever the docs of ImageFilter.shader say: this
// engine already stores the layer top row first (flutter/flutter#186554).
vec3 at(vec2 uv) {
  return texture(tScene, clamp(uv, 0.001, 0.999)).rgb;
}

void main() {
  vec2 uv = FlutterFragCoord().xy / uSize;
  vec2 d = uv - uCenter;
  float k = uShock * 0.030;
  vec3 c;
  c.r = at(uv + d * k).r * 0.6 + at(uv + d * k * 2.0).r * 0.4;
  c.g = at(uv).g * 0.6 + at(uv + d * k * 0.9).g * 0.4;
  c.b = at(uv - d * k).b * 0.6 + at(uv - d * k * 1.9).b * 0.4;
  vec2 s = vec2(sin(uTime * 1.9), cos(uTime * 1.4)) * 0.012 * uSway;
  c = mix(c, at(uv + s), 0.45 * clamp(uSway, 0.0, 1.0));
  float l = dot(c, vec3(0.299, 0.587, 0.114));
  c = mix(c, vec3(l) * vec3(1.02, 0.98, 0.94), uGrey);
  fragColor = vec4(c, 1.0);
}
