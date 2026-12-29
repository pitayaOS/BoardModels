// Copyright 2026 Alex Garcia
// SPDX-License-Identifier: Apache-2.0
#include <metal_stdlib>
#include <metal_raytracing>
using namespace metal; using namespace raytracing;
struct Material { float4 color; float4 numbers; float4 extra; };
struct Frame { float4 eye, right, up, forward; float4 board; uint4 size; float4 look; };   // look: exposure, strength of the shadow, strength of the light behind, how high the model is if it lies on its back
static uint next(thread uint &s) { s = s * 747796405u + 2891336453u; uint w = ((s >> ((s >> 28u) + 4u)) ^ s) * 277803737u; return (w >> 22u) ^ w; }
static float rnd(thread uint &s) { return float(next(s) >> 8) / 16777216.0; }
static float hash(float3 p) { p = fract(p * 0.3183099 + 0.1); p *= 17.0; return fract(p.x * p.y * p.z * (p.x + p.y + p.z)); }
static void basis(float3 n, thread float3 &t, thread float3 &b) { float s = n.z >= 0 ? 1 : -1, a = -1 / (s + n.z), c = n.x * n.y * a; t = float3(1 + s * n.x * n.x * a, s * c, -s * n.x); b = float3(c, s + n.y * n.y * a, -n.y); }
static float noise(float3 p) { float3 i = floor(p), f = p - i; f = f * f * (3 - 2 * f);
    #define N(x, y, z) hash(i + float3(x, y, z))
    return mix(mix(mix(N(0,0,0), N(1,0,0), f.x), mix(N(0,1,0), N(1,1,0), f.x), f.y), mix(mix(N(0,0,1), N(1,0,1), f.x), mix(N(0,1,1), N(1,1,1), f.x), f.y), f.z); }
// A dark room with one large soft light above, one behind that the tops of the metal show, and a narrow one at each side. It has a size, so a flat sheet shows a gradient.
static float3 studio(float3 p, float3 d, float3 front, float back) {
    p.y -= 5; float b = dot(p, d), R = 105, c = dot(p, p) - R * R; d = normalize(p + d * (-b + sqrt(max(0.0, b * b - c))));
    float3 side = normalize(cross(float3(0, 1, 0), front));
    float up = d.y, s = dot(d, side), f = dot(d, front);
    float room = mix(0.20, 0.42, smoothstep(-0.2, 0.9, up));
    float behind = smoothstep(0.26, 0.56, up) * (1 - smoothstep(0.60, 0.80, up)) * smoothstep(0.1, -0.35, f) * (1 - 0.65 * smoothstep(0.05, 0.60, abs(s + 0.10)));
    float above = smoothstep(0.70, 0.90, up) * (1 - smoothstep(0.30, 0.62, abs(s)));
    float before = smoothstep(0.15, 0.6, f) * smoothstep(0.05, 0.4, up) * (1 - smoothstep(0.45, 0.9, abs(s)));
    float strip = smoothstep(0.14, 0.0, abs(abs(s) - 0.80)) * smoothstep(0.0, 0.3, up);
    return float3(0.985, 0.995, 1.012) * (room + 0.95 * back * behind + 4.2 * above + 0.75 * before + 0.9 * strip);
}
static float3 ggx(float3 v, float a, thread uint &s) {     // visible normals (Heitz)
    float3 vh = normalize(float3(a * v.x, a * v.y, v.z)); float l = vh.x * vh.x + vh.y * vh.y; float3 t1 = l > 0 ? float3(-vh.y, vh.x, 0) / sqrt(l) : float3(1, 0, 0), t2 = cross(vh, t1);
    float r = sqrt(rnd(s)), p = 2 * M_PI_F * rnd(s), x = r * cos(p), y = r * sin(p), q = 0.5 * (1 + vh.z); y = (1 - q) * sqrt(max(0.0, 1 - x * x)) + q * y;
    float3 n = x * t1 + y * t2 + sqrt(max(0.0, 1 - x * x - y * y)) * vh; return normalize(float3(a * n.x, a * n.y, max(1e-6, n.z)));
}
static float smith(float c, float a) { float t = (1 - c * c) / max(1e-6, c * c); return 2 / (1 + sqrt(1 + a * a * t)); }
kernel void trace(uint2 id [[thread_position_in_grid]], constant Frame &f [[buffer(0)]], device const packed_float3 *normals [[buffer(1)]], device const uint *kinds [[buffer(2)]], constant Material *materials [[buffer(3)]],
                  primitive_acceleration_structure world [[buffer(4)]], device float4 *sum [[buffer(5)]], device float2 *shade [[buffer(6)]], device const packed_float3 *points [[buffer(7)]], texture2d<float> printAbove [[texture(0)]], texture2d<float> raisedAbove [[texture(1)]], texture2d<float> printBelow [[texture(2)]], texture2d<float> raisedBelow [[texture(3)]]) {
    uint s = id.x * 1973u + id.y * 9277u + f.size.z * 26699u + 1u; next(s); next(s);
    float2 q = (float2(id) + float2(rnd(s), rnd(s))) / float2(f.size.xy) * 2 - 1; q.y = -q.y;
    float3 front = normalize(float3(-f.forward.x, 0, -f.forward.z));
    ray r; r.origin = f.eye.xyz; r.direction = normalize(f.forward.xyz + q.x * f.right.xyz + q.y * f.up.xyz); r.min_distance = 0; r.max_distance = 1e6;
    intersector<triangle_data> look; look.assume_geometry_type(geometry_type::triangle);
    float3 light = 0, through = 1; bool first = true; float covered = 0; uint slot = id.y * f.size.x + id.x;
    constexpr sampler smooth(filter::linear, address::clamp_to_edge);
    for (int bounce = 0; bounce < 9; bounce++) {
        auto h = look.intersect(r, world);
        float ground = r.direction.y < 0 ? -r.origin.y / r.direction.y : 1e9;
        bool isHit = h.type != intersection_type::none && h.distance < ground;
        if (!isHit) {
            if (first) {
                if (ground < 1e8) {     // the table is not in the picture, only what is missing of its light
                    float3 p = r.origin + ground * r.direction; float z = sqrt(rnd(s)), a = 2 * M_PI_F * rnd(s), k = sqrt(1 - z * z); ray o; o.origin = p + float3(0, 0.002, 0); o.direction = float3(k * cos(a), z, k * sin(a)); o.min_distance = 0; o.max_distance = 1e6;
                    o.max_distance = 9; float free = 1; auto t = look.intersect(o, world); shade[slot] += float2(free, t.type == intersection_type::none ? free : 0);
                }
                break;
            }
            if (ground > 1e8) { light += through * studio(r.origin, r.direction, front, f.look.z); break; }
            float3 p = r.origin + ground * r.direction, n = float3(0, 1, 0); through *= mix(0.78, 0.26, smoothstep(24.0, 105.0, length(p.xz)));
            float z = sqrt(rnd(s)), a = 2 * M_PI_F * rnd(s), k = sqrt(1 - z * z); r.origin = p + n * 0.002; r.direction = float3(k * cos(a), z, k * sin(a)); r.min_distance = 0; continue;
        }
        uint i = h.primitive_id; float2 u = h.triangle_barycentric_coord; Material m = materials[kinds[i]]; float3 p = r.origin + h.distance * r.direction;
        float3 a0 = points[i*3], a1 = points[i*3+1], a2 = points[i*3+2], g = normalize(cross(a1 - a0, a2 - a0));
        float3 n = normalize(float3(normals[i*3]) * (1 - u.x - u.y) + float3(normals[i*3+1]) * u.x + float3(normals[i*3+2]) * u.y), v = -r.direction;
        if (dot(g, v) < 0) g = -g; if (dot(n, g) < 0) n = -n; if (dot(n, v) < 0.02) n = normalize(n + v * (0.03 - dot(n, v)));
        float3 color = m.color.rgb; float metal = m.color.w, rough = m.numbers.x;
        float3 own = f.look.w > 0 ? float3(-p.x, f.look.w - p.y, p.z) : p;        // the place on the model itself, also when it is turned over
        if (m.numbers.w > 0.5) { bool isBelow = m.numbers.w > 1.5; texture2d<float> print = isBelow ? printBelow : printAbove, raised = isBelow ? raisedBelow : raisedAbove; float side = isBelow ? -1 : 1;
            float2 w = float2((side * own.x + f.board.x / 2) / f.board.x, (own.z + f.board.y / 2) / f.board.y); float4 c = print.sample(smooth, w);
            float2 e = 0.05 / f.board.xy; float hx = raised.sample(smooth, w + float2(e.x, 0)).r - raised.sample(smooth, w - float2(e.x, 0)).r, hz = raised.sample(smooth, w + float2(0, e.y)).r - raised.sample(smooth, w - float2(0, e.y)).r; n = normalize(n - 0.45 * float3(hx * side * (f.look.w > 0 ? -1 : 1), 0, hz)); if (c.a < 0.5) { r.origin = p + r.direction * 0.0005; continue; } color = c.rgb; if (c.r > 0.35 && c.b < 0.3) { metal = 0.45; rough = 0.38; } }
        if (m.extra.z > 0 && abs(n.y) < 0.5) {     // glass fibre between green coats, with thin lines of copper
            float h = (own.y - f.board.z) * 1.4 / f.board.w, core = smoothstep(0.12, 0.20, h) * (1 - smoothstep(1.20, 1.28, h)), line = 0; for (int q = 1; q < 4; q++) line += smoothstep(0.03, 0.01, abs(h - 0.14 - 0.28 * q));
            color = mix(color, float3(0.44, 0.52, 0.10), core * 0.85); color = mix(color, float3(0.30, 0.34, 0.08), core * 0.5 * min(line, 1.0)); }
        if (first) { covered = 1; first = false; }
        if (m.numbers.z > 0) light += through * color * m.numbers.z;
        if (m.extra.x > 0) { float3 w = p * 0.42 + float(kinds[i]) * 7; n = normalize(n + m.extra.x * 2 * float3(noise(w) - 0.5, noise(w + 31) - 0.5, noise(w + 67) - 0.5) + m.extra.x * 0.35 * float3(noise(w * 9) - 0.5, noise(w * 9 + 31) - 0.5, noise(w * 9 + 67) - 0.5)); if (dot(n, v) < 0.02) n = normalize(n + v * (0.03 - dot(n, v))); }
        if (m.extra.y > 0) rough *= 1 + m.extra.y * (noise(p * 0.55) + 0.5 * noise(p * 4) - 0.75);
        if (m.numbers.y > 0) { float x = hash(floor(p * 9)); rough *= 1 + m.numbers.y * 4 * (x - 0.5); }
        float3 t, b; basis(n, t, b); float3 lv = float3(dot(v, t), dot(v, b), dot(v, n)); float a = max(0.002, rough * rough);
        float3 base = mix(float3(0.04), color, metal); float fc = pow(1 - max(0.0, lv.z), 5); float3 fr = base + (1 - base) * fc * (metal > 0.5 ? 1.0 : 0.7);
        float chance = metal > 0.5 ? 1 : clamp(max(fr.x, max(fr.y, fr.z)), 0.08, 0.92); float3 d;
        if (rnd(s) < chance) {
            float3 w = ggx(lv, a, s), l = reflect(-lv, w); if (l.z <= 0) break;
            float c = pow(1 - max(0.0, dot(lv, w)), 5); float3 k = base + (1 - base) * c; through *= k * smith(l.z, a) / chance; d = l.x * t + l.y * b + l.z * n;
        } else {
            float z = sqrt(rnd(s)), q2 = 2 * M_PI_F * rnd(s), k = sqrt(1 - z * z); d = k * cos(q2) * t + k * sin(q2) * b + z * n; through *= color * (1 - metal) * (1 - fr) / (1 - chance);
        }
        if (dot(d, g) <= 0) break;
        r.origin = p + g * 0.0015; r.direction = normalize(d); r.min_distance = 0; r.max_distance = 1e6;
        if (bounce > 3) { float k = min(0.95, max(through.x, max(through.y, through.z))); if (rnd(s) > k) break; through /= k; }
    }
    sum[slot] += float4(min(light, 12.0), covered);
}
