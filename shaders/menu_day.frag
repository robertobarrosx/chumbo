#version 460 core
#include "common.glsl"
// The bar behind the menus on the morning after: `menu.frag`, with the sun for one more
// layer. The lights of the night are still in it for as long as they take to go out.
uniform vec2 uSize;
uniform vec4 uSrc;       // uv rect for cover fit
uniform vec4 uGain;      // lamp, near candles, far candles, red
uniform vec4 uScale;     // linear scale of each layer
uniform vec2 uTilt;      // parallax, uv units
uniform float uTime;
uniform float uHaze;
uniform float uSun;      // how much of the day is in, with the scale of its layer
uniform sampler2D tLamp;
uniform sampler2D tNear;
uniform sampler2D tFar;
uniform sampler2D tRed;
uniform sampler2D tDepth;
uniform sampler2D tSun;
out vec4 fragColor;

void main() {
  vec2 q = FlutterFragCoord().xy / uSize;
  vec2 uv = uSrc.xy + q * uSrc.zw;
  float z = texture(tDepth, uv).r;
  vec2 u = uv + uTilt * (z - 0.45);
  z = mix(z, texture(tDepth, u).r, 0.5);
  u = uv + uTilt * (z - 0.45);
  // The sheets of light have the title before them. The table is where the sun ends up, and
  // the eye goes.
  vec3 x = toLinear(texture(tSun, u).rgb) * uSun * vec3(1.07, 1.0, 0.86) * mix(1.12, 1.62, smoothstep(0.24, 0.44, q.y));
  // The sheets of light were rendered through still air. What hangs in it moves, and the
  // further it is to the wall, the more of it there is to look through.
  float h = fbm3(vec2(q.x * 2.2 + uTime * 0.035, q.y * 3.4 - uTime * 0.05) + z)
          * fbm3(vec2(q.x * 4.0 - uTime * 0.05, q.y * 5.0));
  x *= 1.0 + uHaze * (1.0 - smoothstep(0.1, 0.6, z)) * (h * 4.2 - 0.80);
  if (uGain.x + uGain.y + uGain.z + uGain.w > 0.004) {
    x += toLinear(texture(tLamp, u).rgb) * uScale.x * uGain.x
       + toLinear(texture(tNear, u).rgb) * uScale.y * uGain.y
       + toLinear(texture(tFar, u).rgb) * uScale.z * uGain.z
       + toLinear(texture(tRed, u).rgb) * uScale.w * uGain.w;
    x += uHaze * h * (1.0 - z * 0.8) * (vec3(0.16, 0.10, 0.055) * uGain.x + vec3(0.10, 0.04, 0.012) * (uGain.y + uGain.z));
  }
  fragColor = vec4(develop(x), 1.0);
}
