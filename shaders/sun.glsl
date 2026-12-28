// The morning: a low sun, and the wooden blind it comes in through. What a point of
// the table sees of that blind is `Window.through()` of tool/blender/morning.py with
// the numbers of WINDOW in tool/blender/table.py, so that the light that is drawn here
// falls the way the shadows baked in `table_sun` do.
//
// Units of the model, a hundred pixels each, from the middle of the table with y down.
const vec2 PANE = vec2(-0.57358, -0.81915), SLATS = vec2(0.81915, -0.57358);   // the way out to the window, and the way its slats run
const vec2 SHINE = vec2(0.92718, 0.37461);                                       // the way the light goes over the table
const float PITCH = 0.80, FACE = 0.83867, SLANT = 0.64941;                       // cosine and tangent of how far the sun stands off the middle of the window

float ragged(float n) { return fract(sin(n * 12.9898) * 43758.5453); }

// How much of the light slat [k] takes away at [u] along it and [x] slats up: [thin]
// is half of its shadow and [soft] half of the edge of that.
float slat(float k, float x, float u, float thin, float soft) {
  float r = ragged(k + 3.0), s = fract((u + 31.5) / 6.5);
  float at = k + (r - 0.5) * 0.05 - (0.024 + 0.026 * r) * 4.0 * s * (1.0 - s);
  // One of them has slipped out of its rung.
  if (k == 11.0) at -= 0.775 * min(max(-12.0 - u, 0.0) / 6.0, 1.6);
  return 1.0 - smoothstep(thin - soft, thin + soft, abs(x - at) + (r - 0.5) * 0.03);
}

// The light that gets to [p], [z] over the table: 0 none, 1 all there is. [rise] is the
// tangent of how high the sun stands, [open] how far the slats have turned.
float blind(vec2 p, float z, float rise, float open) {
  float v = 15.4 - dot(p, PANE), u = dot(p, SLATS) - v * SLANT, x = (z + v * rise / FACE - 0.35) / PITCH;
  // The sun is as wide as half a degree: the further from the slat, the softer.
  float soft = 0.0082 * v, thin = mix(0.56, 0.5 * (0.74 * rise / FACE + 0.05) / PITCH, open);
  float k = floor(x), dark = max(slat(k, x, u, thin, soft), slat(k + 1.0, x, u, thin, soft));
  if (abs(k - 9.5) < 1.0) dark = max(dark, slat(11.0, x, u, thin, soft));
  // The two tapes of each ladder, before and behind the slats.
  float w = abs(abs(mod(u + 34.75, 6.5) - 3.25) - 0.26);
  dark = max(dark, (1.0 - smoothstep(0.15 - 0.0055 * v, 0.15 + 0.0055 * v, w)) * 0.96);
  return 1.0 - dark;
}

// What a bird that goes by outside leaves of it: [it] says where along the window and how
// high its heart is, how far its wings reach now, and whether there is one at all.
float passing(vec2 p, float z, float rise, vec4 it) {
  float v = 15.4 - dot(p, PANE);
  vec2 w = (vec2(dot(p, SLATS) - v * SLANT, z + v * rise / FACE) - it.xy) * 0.8;
  float k = abs(w.y) / it.z, back = -w.x - 0.62;
  float wing = (1.0 - smoothstep(-0.12, 0.12, abs(w.x + 0.44 * k * k - 0.14) - 0.36 * sqrt(max(1.0 - k, 0.0)))) * (1.0 - smoothstep(0.80, 1.10, k));
  float body = 1.0 - smoothstep(0.60, 1.30, length(w / vec2(0.80, 0.19)));
  float tail = (1.0 - smoothstep(-0.05, 0.09, abs(w.y) - 0.08 - 0.26 * max(back, 0.0))) * smoothstep(-0.10, 0.05, back) * smoothstep(0.80, 0.62, back);
  return 1.0 - it.w * max(max(wing, body), tail);
}
