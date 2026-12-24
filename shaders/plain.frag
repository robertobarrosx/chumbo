#version 460 core
#include "common.glsl"
// Same photographic treatment for sheets and sprites without a normal map.
uniform vec2 uSize;
uniform vec4 uSrc;
uniform vec3 uAmb;
uniform float uAlpha;
uniform float uAdd;      // 1: additive light layer, 0: normal sprite
uniform sampler2D tColor;
out vec4 fragColor;

void main() {
  vec2 q = FlutterFragCoord().xy / uSize;
  vec4 c = texture(tColor, uSrc.xy + q * uSrc.zw);
  vec3 x = develop(toLinear(c.rgb / max(c.a, 0.004)) * uAmb);
  fragColor = vec4(x * c.a, c.a * (1.0 - uAdd)) * uAlpha;
}
