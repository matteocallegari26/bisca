-- Sorgenti GLSL (linguaggio shader di LÖVE).
local S = {}

-- Sfondo a vortice, disegnato dentro il canvas 480x270 (quindi già pixelato).
S.SWIRL = [[
extern float time;
extern vec3 colA;
extern vec3 colB;
extern vec3 colC;

vec4 effect(vec4 color, Image tex, vec2 uv, vec2 sc) {
  vec2 p = (uv - 0.5) * vec2(480.0 / 270.0, 1.0) * 2.0;
  float r = length(p);
  float a = atan(p.y, p.x);
  float sw = a + r * 2.4 - time * 0.22;
  float v = sin(sw * 3.0 + sin(r * 3.5 - time * 0.55) * 1.6);
  float w = sin(p.x * 2.3 + time * 0.31) * cos(p.y * 3.1 - time * 0.23);
  float t = 0.5 + 0.5 * v;
  vec3 col = mix(colA, colB, smoothstep(0.15, 0.85, t));
  col = mix(col, colC, smoothstep(0.55, 1.0, 0.5 + 0.5 * w) * 0.55);
  col *= 1.0 - 0.25 * smoothstep(0.6, 1.6, r);
  col = floor(col * 14.0 + 0.5) / 14.0;
  return vec4(col, 1.0);
}
]]

-- Filtro CRT applicato al canvas mentre viene ingrandito a schermo.
-- La curvatura usa la stessa formula di Display.barrel.
S.CRT = [[
extern float curvature;
extern float intensity;
extern float time;

vec2 barrel(vec2 uv, float k) {
  vec2 c = uv - 0.5;
  return uv + c * dot(c, c) * k * 4.0;
}

float hash(vec2 p) {
  return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

vec4 effect(vec4 color, Image tex, vec2 uv, vec2 sc) {
  vec2 q = barrel(uv, curvature);
  if (q.x < 0.0 || q.x > 1.0 || q.y < 0.0 || q.y > 1.0) {
    return vec4(0.0, 0.0, 0.0, 1.0);
  }
  vec2 px = vec2(1.0 / 480.0, 1.0 / 270.0);
  float ab = 0.6 * intensity;
  vec3 col;
  col.r = Texel(tex, q + vec2(px.x * ab, 0.0)).r;
  col.g = Texel(tex, q).g;
  col.b = Texel(tex, q - vec2(px.x * ab, 0.0)).b;

  vec3 b = Texel(tex, q + vec2(px.x * 1.5, 0.0)).rgb
         + Texel(tex, q - vec2(px.x * 1.5, 0.0)).rgb
         + Texel(tex, q + vec2(0.0, px.y * 1.5)).rgb
         + Texel(tex, q - vec2(0.0, px.y * 1.5)).rgb;
  b = max(b * 0.25 - 0.55, 0.0);
  col += b * 0.7 * intensity;

  float line = 0.5 + 0.5 * cos(q.y * 270.0 * 6.2831853);
  col *= 1.0 - intensity * 0.22 * line * line;

  vec2 c = q - 0.5;
  col *= clamp(1.0 - dot(c, c) * 1.25 * intensity, 0.0, 1.0);

  col += (hash(sc + vec2(time * 61.0, time * 37.0)) - 0.5) * 0.03 * intensity;
  col *= 1.0 - 0.012 * intensity * (0.5 + 0.5 * sin(time * 47.0));

  float edge = smoothstep(0.0, 0.004, q.x) * smoothstep(0.0, 0.004, 1.0 - q.x)
             * smoothstep(0.0, 0.006, q.y) * smoothstep(0.0, 0.006, 1.0 - q.y);
  return vec4(col * edge, 1.0) * color;
}
]]

return S
