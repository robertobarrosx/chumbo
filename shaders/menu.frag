#version 460 core
#include "common.glsl"
// Hero scene: additive light layers, depth parallax, drifting haze.
uniform vec2 uSize;
uniform vec4 uSrc;       // uv rect for cover fit
uniform vec4 uGain;      // lamp, near candles, far candles, red
uniform vec4 uScale;     // linear scale of each layer
uniform vec2 uTilt;      // parallax, uv units
uniform float uTime;
uniform float uHaze;
uniform sampler2D tLamp;
uniform sampler2D tNear;
uniform sampler2D tFar;
uniform sampler2D tRed;
uniform sampler2D tDepth;
out vec4 fragColor;

void main() {
  vec2 q = FlutterFragCoord().xy / uSize;
  vec2 uv = uSrc.xy + q * uSrc.zw;
  // Two refinement steps are enough for these tiny offsets.
  float z = texture(tDepth, uv).r;
  vec2 u = uv + uTilt * (z - 0.45);
  z = mix(z, texture(tDepth, u).r, 0.5);
  u = uv + uTilt * (z - 0.45);
  vec3 x = toLinear(texture(tLamp, u).rgb) * uScale.x * uGain.x
         + toLinear(texture(tNear, u).rgb) * uScale.y * uGain.y
         + toLinear(texture(tFar, u).rgb) * uScale.z * uGain.z
         + toLinear(texture(tRed, u).rgb) * uScale.w * uGain.w;
  float h = fbm3(vec2(q.x * 2.2 + uTime * 0.035, q.y * 3.4 - uTime * 0.05) + z)
          * fbm3(vec2(q.x * 4.0 - uTime * 0.05, q.y * 5.0));
  x += uHaze * h * (1.0 - z * 0.8) * (vec3(0.16, 0.10, 0.055) * uGain.x + vec3(0.10, 0.04, 0.012) * (uGain.y + uGain.z));
  fragColor = vec4(develop(x), 1.0);
}
