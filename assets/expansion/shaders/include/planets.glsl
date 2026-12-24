// The sun, the planets and the asteroids of the space dimension: huge cubes at a fixed place in the world.
// There are no blocks behind them. The datapack lets you land when you touch the cube of a planet, so the places and sizes
// have to match data/expansion/function/solar_system/transitions/planet_detection.mcfunction.
// needs minecraft:globals.glsl

#define BODY_SUN 0
#define BODY_VENUS 1
#define BODY_EARTH 2
#define BODY_MOON 3
#define BODY_MARS 4
#define BODY_JUPITER 5
#define BODY_EUROPA 6
#define BODIES  7
#define BODY_ROCK 7 // the asteroids are 7 and higher
const int ROCKS = 22;

// middle of every body
const vec3 PLACE[BODIES] = vec3[BODIES](
    vec3(30000.0, 128.0,     0.0),
    vec3(16200.0, 128.0,  5700.0),
    vec3(10000.0, 128.0,     0.0),
    vec3(10800.0, 128.0, -2100.0),
    vec3( 4350.0, 128.0, -8700.0),
    vec3(-7750.0, 128.0, 11200.0),
    vec3(-4750.0, 128.0, 15200.0)
);

// blocks from the middle to a side
const float HALF_SIZE[BODIES] = float[BODIES](2400.0, 370.0, 400.0, 140.0, 240.0, 1500.0, 130.0);

const vec3 ASTEROIDS = vec3(0.0, 128.0, -6000.0);
const float ASTEROIDS_SIZE = 900.0;

// ---- art ----

// textures/effect/solar_system.png, made by tools/make_planet_textures.py in the datapack
const ivec2 ART_IMAGE = ivec2(384, 272);
const int ART_COPIES = 4;
const ivec2 ART_COPY[ART_COPIES] = ivec2[ART_COPIES](ivec2(0, 176), ivec2(192, 176), ivec2(288, 176), ivec2(336, 176));
// top left pixel and the size of one side
const ivec3 ART[BODIES + 1] = ivec3[BODIES + 1](
    ivec3(192, 64, 32), ivec3(0, 96, 32), ivec3(0, 64, 32), ivec3(0, 128, 32),
    ivec3(192, 96, 32), ivec3(0, 0, 64), ivec3(192, 128, 32), ivec3(0, 160, 16)
);

// ---- finding what is in a direction ----

struct Hit {
    int body;      // number of the body, or -1 if there is nothing
    float dist;    // blocks
    vec3 spot;     // place on the cube, one of the axes is 1 or -1
    vec3 normal;   // direction of the side in the world
};

// middle of a body as seen from the camera
vec3 seenFrom(vec3 place) {
    return (place - vec3(CameraBlockPos)) + CameraOffset;
}

// the game turns the sky a quarter, these turn a direction between the sky and the world
vec3 skyToWorld(vec3 dir) {
    return vec3(-dir.z, dir.y, dir.x);
}
vec3 worldToSky(vec3 dir) {
    return vec3(dir.z, dir.y, -dir.x);
}

bool isClose(vec3 middle, vec3 dir, float radius) {
    float along = dot(middle, dir);
    vec3 aside = middle - dir * along;
    return along > -radius && dot(aside, aside) < radius * radius;
}

void hitCube(int body, vec3 middle, vec3 size, mat3 turn, vec3 dir, inout Hit hit) {
    vec3 from = -middle * turn;
    vec3 ray = dir * turn;
    vec3 side = (-from - sign(ray) * size) / ray;
    float near = max(max(side.x, side.y), side.z);
    vec3 far = (-from + sign(ray) * size) / ray;
    if (near <= 0.0 || near > min(min(far.x, far.y), far.z) || near > hit.dist) return;
    vec3 n = vec3(equal(side, vec3(near))) * -sign(ray);
    hit = Hit(body, near, (from + ray * near) / size, turn * n);
}

float randomRock(int rock, int kind) {
    return fract(sin(float(rock) * 12.9898 + float(kind) * 78.233) * 43758.5453);
}

// Rocks in all sizes that slowly tumble around. Their number of turns per 24000 ticks is whole, so there is no jump.
void hitRocks(vec3 dir, inout Hit hit) {
    vec3 cluster = seenFrom(ASTEROIDS);
    if (!isClose(cluster, dir, ASTEROIDS_SIZE * 1.15)) return;
    for (int i = 0; i < ROCKS; i++) {
        vec3 r = vec3(randomRock(i, 0), randomRock(i, 1), randomRock(i, 2));
        float size = ASTEROIDS_SIZE * (i == 0 ? 0.15 : 0.022 + 0.074 * r.x * r.x);
        float angle = r.y * 0.9 + float(i) * 2.3999632;
        float away = i == 0 ? 0.0 : ASTEROIDS_SIZE * mix(0.24, 0.98, sqrt(float(i) / float(ROCKS)));
        vec3 middle = cluster + vec3(cos(angle) * away, (r.z - 0.5) * 0.56 * ASTEROIDS_SIZE, sin(angle) * away);
        if (!isClose(middle, dir, size * 1.75)) continue;
        vec2 a = 6.2831853 * (r.zx + GameTime * vec2(1.0 + floor(r.y * 3.0), i % 2 == 0 ? 1.0 : -1.0));
        vec2 s = sin(a), c = cos(a);
        mat3 turn = mat3(c.x, s.x, 0.0, -s.x, c.x, 0.0, 0.0, 0.0, 1.0) * mat3(c.y, 0.0, -s.y, 0.0, 1.0, 0.0, s.y, 0.0, c.y);
        hitCube(BODY_ROCK + i, middle, size * vec3(1.0, 0.65 + 0.3 * r.y, 0.75 + 0.25 * r.z), turn, dir, hit);
    }
}

// The first body in a direction of the world. The direction must have a length of 1.
Hit findBody(vec3 dir) {
    Hit hit = Hit(-1, 1.0e9, vec3(0.0), vec3(0.0));
    dir += vec3(equal(dir, vec3(0.0))) * 1.0e-7; // a direction exactly along a side can't be divided by
    for (int i = 0; i < BODIES; i++) {
        vec3 middle = seenFrom(PLACE[i]);
        if (isClose(middle, dir, HALF_SIZE[i] * 1.7321)) hitCube(i, middle, vec3(HALF_SIZE[i]), mat3(1.0), dir, hit);
    }
    hitRocks(dir, hit);
    return hit;
}

// ---- colors ----

int axisOf(vec3 p) {
    vec3 a = abs(p);
    return a.x >= a.y && a.x >= a.z ? 0 : a.y >= a.z ? 1 : 2;
}

// a pixel of the art, side is 0 to 5: -x +x -y +y -z +z
vec4 readArt(sampler2D image, ivec2 origin, ivec3 art, int side, vec2 uv, int copy) {
    ivec2 place = art.xy >> copy;
    int size = art.z >> copy;
    if (copy > 0) place += ART_COPY[copy - 1];
    return texelFetch(image, origin + place + ivec2(side * size, 0) + clamp(ivec2(uv * float(size)), ivec2(0), ivec2(size - 1)), 0);
}

// blends two copies, so planets that are far away don't flicker
vec4 readSmooth(sampler2D image, ivec2 origin, ivec3 art, vec3 spot, float copy) {
    int axis = axisOf(spot);
    vec2 uv = (axis == 0 ? vec2(spot.z, -spot.y) : axis == 1 ? spot.xz : vec2(spot.x, -spot.y)) * 0.5 + 0.5;
    int side = axis * 2 + (spot[axis] > 0.0 ? 1 : 0);
    vec4 color = readArt(image, origin, art, side, uv, int(copy));
    return fract(copy) > 0.0 ? mix(color, readArt(image, origin, art, side, uv, int(copy) + 1), fract(copy)) : color;
}

// middle of the pixel at this spot, for changes that have to follow the pixels
vec3 pixelMiddle(vec3 spot, float size) {
    int axis = axisOf(spot);
    vec3 p = (floor((spot * 0.5 + 0.5) * size) + 0.5) / size * 2.0 - 1.0;
    p[axis] = sign(spot[axis]);
    return p;
}

// the side that faces the sun is the brightest, the sides next to it get some light too, the others are dark but never black
vec3 sunlight(vec3 place, vec3 normal) {
    float day = max(dot(normal, normalize(PLACE[BODY_SUN] - place)) * 0.75 + 0.25, 0.0);
    vec3 night = vec3(0.45, 0.48, 0.57) * (1.0 + 0.22 * normal.y + 0.12 * normal.z);
    return night + vec3(0.57, 0.53, 0.41) * sqrt(day);
}

// From far away the sun is only a blinding spot. 0 is far away, 1 is close enough to see its surface.
float sunDetail() {
    return 1.0 - smoothstep(2.5, 5.0, length(seenFrom(PLACE[BODY_SUN])) / HALF_SIZE[BODY_SUN]);
}

// image is the texture, origin its top left pixel in there, pixelAngle the size of a pixel on the screen in radians
vec3 bodyColor(sampler2D image, ivec2 origin, vec3 dir, Hit hit, float pixelAngle) {
    int body = min(hit.body, BODY_ROCK);
    ivec3 art = ART[body];
    float size = body == BODY_ROCK ? 16.0 : HALF_SIZE[body];

    // choose the copy where a pixel of the art is about as big as a pixel on the screen
    float facing = max(-dot(hit.normal, dir), 0.3);
    float copy = clamp(log2(max(hit.dist * pixelAngle * float(art.z) / (2.0 * size * facing), 0.001)) + 0.35, 0.0, float(ART_COPIES));
    vec3 color = readSmooth(image, origin, art, hit.spot, copy).rgb;

    if (body == BODY_SUN) {
        // the surface boils: patches of pixels get a bit lighter and darker
        vec3 p = pixelMiddle(hit.spot, float(art.z));
        float time = GameTime * 6.2831853;
        float boil = sin(dot(p, vec3(7.0, 9.0, 8.0)) + 3.0 * sin(p.y * 6.0 + time * 40.0) + time * 90.0) + sin(dot(p, vec3(-19.0, 13.0, 16.0)) - time * 210.0);
        color *= 1.0 + 0.05 * floor(boil + 0.5);
        return min(mix(vec3(1.0, 0.995, 0.93), color, sunDetail()), 1.0);
    }

    return min(color * sunlight(body == BODY_ROCK ? ASTEROIDS : PLACE[body], hit.normal), 1.0);
}

// ---- light around the bodies ----

// How much bigger the cube would have to be to touch this direction, 0 if it already does.
float missedBy(vec3 middle, float size, vec3 dir) {
    vec3 from = -middle / size;
    vec3 ray = dir + vec3(1.3e-6, 2.9e-6, 5.3e-6); // so there is no division by zero between two equal axes
    // the largest axis is the smallest where two axes are equal or where one of them is zero
    vec3 a = -from / ray;
    vec3 b = (from.yzx - from) / (ray - ray.yzx);
    vec3 c = -(from.yzx + from) / (ray + ray.yzx);
    float least = 1.0e9;
    for (int i = 0; i < 3; i++) {
        vec3 t = max(vec3(a[i], b[i], c[i]), 0.0);
        for (int j = 0; j < 3; j++) {
            vec3 p = abs(from + ray * t[j]);
            least = min(least, max(max(p.x, p.y), p.z));
        }
    }
    return max(least - 1.0, 0.0);
}

// Glare of the sun and a thin layer of air around some planets. blocky is dir rounded to large pixels.
vec3 glowAround(vec3 dir, vec3 blocky) {
    vec3 color = vec3(0.0);

    vec3 middle = seenFrom(PLACE[BODY_SUN]);
    float size = HALF_SIZE[BODY_SUN];
    float along = dot(middle, blocky);
    if (along > 0.0 && isClose(middle, dir, size * 7.0)) {
        float detail = sunDetail();
        float away = missedBy(middle, size, blocky);
        // close to the sun the glow follows its square shape, far away it is a round glare that hides the shape
        float circle = max(length(middle - blocky * along) / along * length(middle) / size - 1.0, 0.0);
        float spread = mix(mix(away, circle, 0.65), away, detail);
        float light = mix(2.10 * exp(-spread * 2.3) + 0.17 * exp(-spread * 0.5), exp(-spread * 3.4), detail);
        light *= 1.0 - smoothstep(mix(2.0, 0.8, detail), mix(5.5, 1.5, detail), spread);
        light *= 1.0 + 0.04 * sin(GameTime * 6.2831853 * 120.0 + away * 9.0);
        light = floor(light * 24.0 + 0.5) / 24.0;
        color += light < 0.4 ? vec3(0.66, 0.27, 0.06) * (light / 0.4)
            : light < 0.8 ? mix(vec3(0.66, 0.27, 0.06), vec3(1.0, 0.80, 0.38), (light - 0.4) / 0.4)
            : mix(vec3(1.0, 0.80, 0.38), vec3(1.0, 0.995, 0.93), min((light - 0.8) / 0.3, 1.0));
    }

    const ivec4 AIR = ivec4(BODY_VENUS, BODY_EARTH, BODY_MARS, BODY_JUPITER);
    const vec3 AIR_COLOR[4] = vec3[4](vec3(0.55, 0.42, 0.20), vec3(0.22, 0.48, 0.90), vec3(0.42, 0.20, 0.12), vec3(0.36, 0.26, 0.18));
    const vec4 AIR_SIZE = vec4(0.09, 0.09, 0.05, 0.035);
    for (int i = 0; i < 4; i++) {
        middle = seenFrom(PLACE[AIR[i]]);
        size = HALF_SIZE[AIR[i]];
        if (!isClose(middle, dir, size * 1.95)) continue;
        float away = missedBy(middle, size, dir) / AIR_SIZE[i];
        if (away >= 1.0) continue;
        color += AIR_COLOR[i] * floor((1.0 - away) * 3.0 + 1.0) / 3.0 * 0.62;
    }
    return color;
}
