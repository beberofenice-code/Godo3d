// Works out how much lamplight, moonlight and sky reaches points in Craben Hospital, thrown back by the walls too.
// light.py compiles and calls it. Everything is triangles; lamps are short lines that shine mostly downward.
#include <math.h>
#include <stdint.h>
#include <stdlib.h>
#include <string.h>

typedef struct { float x, y, z; } V;
static inline V v(float x, float y, float z) { V a = {x, y, z}; return a; }
static inline V add(V a, V b) { return v(a.x + b.x, a.y + b.y, a.z + b.z); }
static inline V sub(V a, V b) { return v(a.x - b.x, a.y - b.y, a.z - b.z); }
static inline V mul(V a, float s) { return v(a.x * s, a.y * s, a.z * s); }
static inline V tim(V a, V b) { return v(a.x * b.x, a.y * b.y, a.z * b.z); }
static inline float dot(V a, V b) { return a.x * b.x + a.y * b.y + a.z * b.z; }
static inline V cross(V a, V b) { return v(a.y * b.z - a.z * b.y, a.z * b.x - a.x * b.z, a.x * b.y - a.y * b.x); }
static inline V unit(V a) { return mul(a, 1.0f / sqrtf(dot(a, a) + 1e-20f)); }

typedef struct { V a, e1, e2, n; V albedo; } Tri;
typedef struct { float lo[3], hi[3]; int left, count; } Node;      // count 0: children at left and left + 1
typedef struct { V p, q, color; float up; } Lamp;

static Tri *T; static Node *N; static int *order, nodes;
static Lamp *L; static int lamps;
static V moon, moonlight, sky_low, sky_high;

static float center(int t, int k) { const float *a = &T[t].a.x, *b = &T[t].e1.x, *c = &T[t].e2.x; return a[k] + (b[k] + c[k]) / 3; }
static void fit(Node *n, int from, int count) {
    for (int k = 0; k < 3; k++) { n->lo[k] = 1e9f; n->hi[k] = -1e9f; }
    for (int i = from; i < from + count; i++) { Tri *t = &T[order[i]]; for (int c = 0; c < 3; c++) { V p = c == 0 ? t->a : add(t->a, c == 1 ? t->e1 : t->e2); const float *q = &p.x;
        for (int k = 0; k < 3; k++) { if (q[k] < n->lo[k]) n->lo[k] = q[k]; if (q[k] > n->hi[k]) n->hi[k] = q[k]; } } }
}
static int axis; static int by_center(const void *a, const void *b) { float d = center(*(int *)a, axis) - center(*(int *)b, axis); return d < 0 ? -1 : d > 0; }
static void split(int at, int from, int count) {
    Node *n = &N[at]; fit(n, from, count);
    if (count <= 4) { n->left = from; n->count = count; return; }
    axis = 0; float w = 0; for (int k = 0; k < 3; k++) if (n->hi[k] - n->lo[k] > w) { w = n->hi[k] - n->lo[k]; axis = k; }
    qsort(order + from, count, sizeof(int), by_center);
    int l = nodes; nodes += 2; n->left = l; n->count = 0;
    split(l, from, count / 2); split(l + 1, from + count / 2, count - count / 2);
}

// The nearest triangle from o along d, or -1. any: any one nearer than far will do.
static int hit(V o, V d, float far, int any, float *dist) {
    float inv[3] = {1 / (fabsf(d.x) < 1e-9f ? 1e-9f : d.x), 1 / (fabsf(d.y) < 1e-9f ? 1e-9f : d.y), 1 / (fabsf(d.z) < 1e-9f ? 1e-9f : d.z)}; const float *q = &o.x;
    int stack[64], top = 0, best = -1; stack[top++] = 0;
    while (top) {
        Node *n = &N[stack[--top]]; float a = 0, b = far;
        for (int k = 0; k < 3; k++) { float s = (n->lo[k] - q[k]) * inv[k], t = (n->hi[k] - q[k]) * inv[k]; if (s > t) { float u = s; s = t; t = u; } if (s > a) a = s; if (t < b) b = t; }
        if (a > b) continue;
        if (!n->count) { stack[top++] = n->left; stack[top++] = n->left + 1; continue; }
        for (int i = n->left; i < n->left + n->count; i++) {
            Tri *t = &T[order[i]]; V p = cross(d, t->e2); float det = dot(t->e1, p); if (fabsf(det) < 1e-12f) continue;
            float f = 1 / det; V s = sub(o, t->a); float u = dot(s, p) * f; if (u < 0 || u > 1) continue;
            V r = cross(s, t->e1); float w = dot(d, r) * f; if (w < 0 || u + w > 1) continue;
            float l = dot(t->e2, r) * f; if (l > 1e-4f && l < far) { if (any) return order[i]; far = l; best = order[i]; }
        }
    }
    *dist = far; return best;
}

static inline uint32_t next(uint32_t *s) { uint32_t x = *s; x ^= x << 13; x ^= x >> 17; x ^= x << 5; return *s = x; }
static inline float rnd(uint32_t *s) { return (next(s) >> 8) * (1.0f / 16777216.0f); }

// For each square meter the lamps that count there, so that few rays are wasted on others.
#define X0 -34
#define Z0 -44
#define W 68
#define H 48
#define KEEP 24
static struct { int n, id[KEEP]; float sum[KEEP]; } G[W * H];
static float strength(Lamp *l) { return l->color.x + l->color.y + l->color.z; }
static void sort_lamps(void) {
    for (int c = 0; c < W * H; c++) {
        float x = X0 + c % W + .5f, z = Z0 + c / W + .5f, w[KEEP]; G[c].n = 0;
        for (int i = 0; i < lamps; i++) {
            float dx = (L[i].p.x + L[i].q.x) / 2 - x, dz = (L[i].p.z + L[i].q.z) / 2 - z, s = strength(&L[i]) / (dx * dx + dz * dz + 2); int k = G[c].n;
            if (k == KEEP) { if (s <= w[KEEP - 1]) continue; k--; } else G[c].n++;
            while (k > 0 && w[k - 1] < s) { w[k] = w[k - 1]; G[c].id[k] = G[c].id[k - 1]; k--; }
            w[k] = s; G[c].id[k] = i;
        }
        float t = 0; for (int k = 0; k < G[c].n; k++) { t += w[k]; G[c].sum[k] = t; } for (int k = 0; k < G[c].n; k++) G[c].sum[k] /= t;
    }
}

static V direct(V p, V n, uint32_t *s, int tries) {
    V out = v(0, 0, 0); float d; int cx = (int)floorf(p.x) - X0, cz = (int)floorf(p.z) - Z0;
    if (cx >= 0 && cx < W && cz >= 0 && cz < H && G[cz * W + cx].n) {
        int c = cz * W + cx;
        for (int t = 0; t < tries; t++) {
            float r = rnd(s); int k = 0; while (k < G[c].n - 1 && G[c].sum[k] < r) k++;
            float chance = G[c].sum[k] - (k ? G[c].sum[k - 1] : 0); Lamp *l = &L[G[c].id[k]];
            V at = add(l->p, mul(sub(l->q, l->p), rnd(s))); at.x += (rnd(s) - .5f) * .14f; at.z += (rnd(s) - .5f) * .14f; V w = sub(at, p); float d2 = dot(w, w), len = sqrtf(d2); w = mul(w, 1 / len);
            float c1 = dot(w, n); if (c1 <= 0) continue;
            float down = w.y > 0 ? 1 : l->up; if (hit(p, w, len - .03f, 1, &d) >= 0) continue;
            out = add(out, mul(l->color, c1 * down / (d2 + .05f) / chance / tries));
        }
    }
    float m = dot(moon, n);
    if (m > 0) { V w = unit(add(moon, mul(v(rnd(s) - .5f, rnd(s) - .5f, rnd(s) - .5f), .03f))); if (hit(p, w, 200, 1, &d) < 0) out = add(out, mul(moonlight, m)); }
    return out;
}

static V around(V n, uint32_t *s) {
    float a = rnd(s) * 6.2831853f, r = rnd(s), q = sqrtf(r); V t = unit(fabsf(n.y) < .9f ? cross(n, v(0, 1, 0)) : cross(n, v(1, 0, 0))), b = cross(n, t);
    return unit(add(add(mul(t, cosf(a) * q), mul(b, sinf(a) * q)), mul(n, sqrtf(1 - r))));
}

void light_up(const float *tris, const float *albedo, int count, const float *lamp, int lamp_count, const float *night, const float *points, const float *normals, int m, int rays, int bounces, float *out) {
    T = malloc(sizeof(Tri) * count); order = malloc(sizeof(int) * count); N = malloc(sizeof(Node) * (2 * count + 2)); nodes = 1;
    for (int i = 0; i < count; i++) {
        const float *q = tris + i * 9; Tri *t = &T[i]; t->a = v(q[0], q[1], q[2]); t->e1 = sub(v(q[3], q[4], q[5]), t->a); t->e2 = sub(v(q[6], q[7], q[8]), t->a); t->n = unit(cross(t->e1, t->e2)); t->albedo = v(albedo[i * 3], albedo[i * 3 + 1], albedo[i * 3 + 2]); order[i] = i;
    }
    split(0, 0, count);
    L = malloc(sizeof(Lamp) * (lamp_count + 1)); lamps = lamp_count;
    for (int i = 0; i < lamp_count; i++) { const float *q = lamp + i * 10; L[i].p = v(q[0], q[1], q[2]); L[i].q = v(q[3], q[4], q[5]); L[i].color = v(q[6], q[7], q[8]); L[i].up = q[9]; }
    sort_lamps();
    moon = unit(v(night[0], night[1], night[2])); moonlight = v(night[3], night[4], night[5]); sky_low = v(night[6], night[7], night[8]); sky_high = v(night[9], night[10], night[11]);
    #pragma omp parallel for schedule(dynamic, 256)
    for (int i = 0; i < m; i++) {
        V p0 = v(points[i * 3], points[i * 3 + 1], points[i * 3 + 2]), n0 = v(normals[i * 3], normals[i * 3 + 1], normals[i * 3 + 2]), sum = v(0, 0, 0); uint32_t s = (uint32_t)i * 2654435761u + 12345u; next(&s); next(&s);
        for (int k = 0; k < rays; k++) {
            V p = p0, n = n0, part = v(1, 1, 1); sum = add(sum, direct(p, n, &s, 2));
            for (int b = 0; b < bounces; b++) {
                V d = around(n, &s); float dist; int t = hit(p, d, 200, 0, &dist);
                if (t < 0) { sum = add(sum, tim(part, add(mul(sky_low, 1 - fabsf(d.y)), mul(sky_high, d.y > 0 ? d.y : 0)))); break; }
                V tn = T[t].n; if (dot(tn, d) > 0) tn = mul(tn, -1);
                part = tim(part, T[t].albedo); p = add(add(p, mul(d, dist)), mul(tn, .002f)); n = tn; sum = add(sum, tim(part, direct(p, n, &s, 1)));
            }
        }
        out[i * 3] = sum.x / rays; out[i * 3 + 1] = sum.y / rays; out[i * 3 + 2] = sum.z / rays;
    }
    free(T); free(order); free(N); free(L);
}
