#version 460 core
#include "common.glsl"
// The stairs to the cellar, seen from above. `lib/stage/well_view.dart` says what
// goes in; the pictures come from `tool/blender/well.py`.
uniform vec2 uSize;
uniform float uRoom;     // the light of the bar that falls in
uniform vec4 uNear;      // how strong the flames of steps 1 to 4 are
uniform vec4 uDeep;      // and those of steps 5 to 8
uniform vec4 uRise;      // the light in the air, as `table.frag` has it
uniform float uMouth;    // how wide the leather over it has opened, in the units of uSize
uniform float uGold;     // the colour of the fire, as `table.frag` has it
uniform sampler2D tColor;
uniform sampler2D tLight; // nine tiles, three to a row: the room, and then each flame
out vec4 fragColor;

float layer(vec2 q, float i) {
  vec2 cell = vec2(mod(i, 3.0), floor(i / 3.0));
  float v = texture(tLight, (cell + clamp(q, 0.004, 0.996)) / 3.0).r;
  return v * v;
}

void main() {
  vec2 q = FlutterFragCoord().xy / uSize;
  vec4 c = texture(tColor, q);
  vec3 base = toLinear(c.rgb / max(c.a, 0.004));
  float fire = layer(q, 1.0) * uNear.x + layer(q, 2.0) * uNear.y + layer(q, 3.0) * uNear.z + layer(q, 4.0) * uNear.w
             + layer(q, 5.0) * uDeep.x + layer(q, 6.0) * uDeep.y + layer(q, 7.0) * uDeep.z + layer(q, 8.0) * uDeep.w;
  vec3 x = base * (vec3(1.0, 0.72, 0.44) * layer(q, 0.0) * uRoom + mix(vec3(0.28, 0.56, 1.0), vec3(1.0, 0.60, 0.24), uGold) * fire);
  x += beam((q - 0.5) * uSize, uMouth, uRise.xy, uRise.w) * uRise.z * mix(COLD, GOLD, uGold);
  fragColor = vec4(develop(x) * c.a, c.a);
}
