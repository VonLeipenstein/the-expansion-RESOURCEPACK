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
const ivec2 ART_IMAGE = ivec2(768, 336);
const int ART_COPIES = 4;
const ivec2 ART_COPY[ART_COPIES] = ivec2[ART_COPIES](ivec2(0, 224), ivec2(384, 224), ivec2(576, 224), ivec2(672, 224));
// top left pixel and the size of one side
const ivec3 ART[BODIES + 1] = ivec3[BODIES + 1](
    ivec3(0, 0, 128), ivec3(576, 128, 32), ivec3(384, 128, 32), ivec3(576, 160, 32),
    ivec3(384, 160, 32), ivec3(0, 128, 64), ivec3(0, 192, 32), ivec3(192, 192, 16)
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

// The rocks: place next to the middle of the asteroids and size. Fixed numbers instead of a random function,
// because every pixel near the asteroids checks all of them and sin() of a large number is different on every graphics card.
const vec4 ROCK[ROCKS] = vec4[ROCKS](
    vec4(0.0000, 133.8750, 0.0000, 135.0000),
    vec4(-270.2555, -172.2656, 234.7765, 70.7906),
    vec4(330.0170, 155.0391, -254.5909, 84.3350),
    vec4(-9.6575, -152.5781, 461.8358, 41.1663),
    vec4(-432.2367, 27.5625, -251.3062, 30.7916),
    vec4(529.7305, -11.8125, 63.3330, 35.6787),
    vec4(-380.4752, 220.5000, 416.0735, 41.1663),
    vec4(-231.3206, 76.7813, -544.5821, 22.7908),
    vec4(230.5813, 138.3047, 572.9557, 57.9485),
    vec4(-639.1161, 218.1621, 60.5185, 82.8076),
    vec4(607.3722, 156.5156, -270.8260, 19.9016),
    vec4(-61.6090, -104.3438, 684.1648, 66.7755),
    vec4(-317.7390, 248.0625, -632.5559, 23.2186),
    vec4(661.5464, -228.3750, 303.7756, 46.6350),
    vec4(-645.7533, -151.5938, 376.0803, 54.0189),
    vec4(43.9867, 67.9219, -764.6673, 50.7003),
    vec4(369.2110, 131.4141, 691.5830, 21.3856),
    vec4(-794.4013, -157.5000, -106.0348, 34.4338),
    vec4(634.0472, 63.0000, -517.4891, 29.9624),
    vec4(-549.0879, -108.2813, 628.9723, 28.4014),
    vec4(-38.3091, 13.7813, -850.1434, 77.8484),
    vec4(596.1593, 153.5625, 629.0799, 64.8296)
);
// random numbers for their shape and rotation
const vec3 ROCK_RANDOM[ROCKS] = vec3[ROCKS](
    vec3(0.0000000, 0.3310547, 0.7656250),
    vec3(0.8750000, 0.0292969, 0.1582031),
    vec3(0.9843750, 0.9179688, 0.8076172),
    vec3(0.5664062, 0.7500000, 0.1972656),
    vec3(0.4062500, 0.3906250, 0.5546875),
    vec3(0.4882812, 0.7617188, 0.4765625),
    vec3(0.5664062, 0.5312500, 0.9375000),
    vec3(0.2119141, 0.0859375, 0.6523438),
    vec3(0.7568359, 0.9311523, 0.7744141),
    vec3(0.9726562, 0.3300781, 0.9328613),
    vec3(0.0390625, 0.7929688, 0.8105469),
    vec3(0.8398438, 0.4375000, 0.2929688),
    vec3(0.2265625, 0.6445312, 0.9921875),
    vec3(0.6347656, 0.7187500, 0.0468750),
    vec3(0.7167969, 0.4785156, 0.1992188),
    vec3(0.6811523, 0.2070312, 0.6347656),
    vec3(0.1542969, 0.4223633, 0.7607422),
    vec3(0.4687500, 0.1933594, 0.1875000),
    vec3(0.3906250, 0.1093750, 0.6250000),
    vec3(0.3593750, 0.7460938, 0.2851562),
    vec3(0.9335938, 0.7226562, 0.5273438),
    vec3(0.8222656, 0.7539062, 0.8046875)
);

// Rocks in all sizes that slowly tumble around. Their number of turns per 24000 ticks is whole, so there is no jump.
void hitRocks(vec3 dir, inout Hit hit) {
    vec3 cluster = seenFrom(ASTEROIDS);
    if (!isClose(cluster, dir, ASTEROIDS_SIZE * 1.15) || dot(cluster, dir) - ASTEROIDS_SIZE * 1.15 > hit.dist) return;
    for (int i = 0; i < ROCKS; i++) {
        vec3 middle = cluster + ROCK[i].xyz;
        float size = ROCK[i].w;
        // most pixels miss most rocks, so the rotation comes after this
        if (!isClose(middle, dir, size * 1.75) || dot(middle, dir) - size * 1.75 > hit.dist) continue;
        vec3 r = ROCK_RANDOM[i];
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

// ---- day and night ----

const vec3 DAYLIGHT = vec3(1.0, 0.99, 0.96);
const vec3 NIGHTLIGHT = vec3(0.17, 0.18, 0.23); // dark but never black, so you can still see where you land
// How round a planet is for the light. With 0 every side has one brightness, with 1 you can't see the edges between the sides.
const float ROUNDNESS = 0.65;
// the evening is between these two, as the cosine of the angle to the sun
const float NIGHT_STARTS = -0.35;
const float DAY_STARTS = 0.8;

// 0 at night and 1 during the day, for something at this place that points in this direction of the world
float daylight(vec3 place, vec3 direction) {
    return smoothstep(NIGHT_STARTS, DAY_STARTS, dot(direction, normalize(PLACE[BODY_SUN] - place)));
}

// the sides differ a bit at night too, so it always looks like a cube
vec3 sunlight(float day, vec3 normal) {
    return mix(NIGHTLIGHT * (1.0 + 0.3 * normal.y + 0.15 * normal.z), DAYLIGHT, day);
}

// From far away the sun is only a bright white block. 0 is far away, 1 is close enough to see its surface.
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
        // from far away it is a white block, with a hint of shade that shows its sides
        vec3 white = vec3(1.0, 0.995, 0.96) * (1.0 - dot(abs(hit.normal), vec3(0.0, 0.03, 0.07)));
        return min(mix(white, color, sunDetail()), 1.0);
    }

    // rocks are small and turn around, so each of their sides has one brightness
    if (body == BODY_ROCK) return min(color * sunlight(daylight(ASTEROIDS, hit.normal), hit.normal), 1.0);

    // the night slowly begins on the sides next to the sunny side, every pixel of the art has one brightness
    vec3 rounded = normalize(mix(hit.normal, normalize(pixelMiddle(hit.spot, float(art.z))), ROUNDNESS));
    return min(color * sunlight(daylight(PLACE[body], rounded), hit.normal), 1.0);
}

// ---- light around the bodies ----

// How much bigger the cube would have to be to touch this direction, 0 if it already does.
float missedBy(vec3 middle, float size, vec3 dir) {
    vec3 from = -middle / size;
    vec3 far = abs(from);
    int axis = far.x >= far.y && far.x >= far.z ? 0 : far.y >= far.z ? 1 : 2;
    // you look away from it, so the camera itself is the closest place
    if (from[axis] * dir[axis] >= 0.0) return max(far[axis] - 1.0, 0.0);
    // Seen along each axis the cube is a square, this is how big that square has to be. The largest one counts.
    vec3 ray = abs(dir) + 1.0e-7;
    vec3 needed = abs(cross(from, dir)) / (ray.yzx + ray.zxy);
    return max(max(max(needed.x, needed.y), needed.z) - 1.0, 0.0);
}

// ---- glow of the sun ----

const int GLOW_STEPS = 9;
const vec3 GLOW[GLOW_STEPS] = vec3[GLOW_STEPS](
    vec3(0.93, 0.80, 0.58), vec3(0.72, 0.54, 0.32), vec3(0.52, 0.34, 0.17), vec3(0.36, 0.21, 0.10), vec3(0.24, 0.13, 0.06),
    vec3(0.155, 0.08, 0.04), vec3(0.095, 0.048, 0.027), vec3(0.052, 0.026, 0.017), vec3(0.024, 0.012, 0.010)
);
const vec3 GLOW_NEAR[GLOW_STEPS] = vec3[GLOW_STEPS](
    vec3(1.0, 0.87, 0.54), vec3(1.0, 0.72, 0.31), vec3(0.95, 0.55, 0.17), vec3(0.81, 0.40, 0.11), vec3(0.62, 0.27, 0.075),
    vec3(0.43, 0.17, 0.055), vec3(0.27, 0.10, 0.04), vec3(0.145, 0.054, 0.03), vec3(0.065, 0.025, 0.018)
);
// where every step ends: how much bigger the sun would have to be to reach it, 1 is twice as big
const float GLOW_END[GLOW_STEPS] = float[GLOW_STEPS](0.025, 0.06, 0.11, 0.18, 0.28, 0.42, 0.60, 0.85, 1.20);

// Flat steps around the sun that get darker quickly, parallel to its sides like the air around the planets.
// The sun is drawn on top of them, so it always stays a clean block.
vec3 sunGlow(vec3 dir) {
    vec3 middle = seenFrom(PLACE[BODY_SUN]);
    float size = HALF_SIZE[BODY_SUN];
    // subtle from far away, the closer you come the wider and brighter it gets
    float near = 1.0 - smoothstep(1.2, 5.0, length(middle) / size);
    float reach = 1.0 + 1.6 * near;
    if (!isClose(middle, dir, size * 1.7321 * (1.0 + GLOW_END[GLOW_STEPS - 1] * reach))) return vec3(0.0);

    // right above the surface it also ends when you look away from the sun
    float ahead = dot(middle, dir) / length(middle);
    float away = missedBy(middle, size, dir) / reach + max(0.35 - ahead, 0.0) * 1.6;
    for (int i = 0; i < GLOW_STEPS; i++) {
        if (away < GLOW_END[i]) return mix(GLOW[i], GLOW_NEAR[i], near);
    }
    return vec3(0.0);
}

// true if the light around a body is in front of what was hit. A body never gets its own light on top of it.
bool isInFront(int body, vec3 dir, Hit hit) {
    return body != hit.body && dot(seenFrom(PLACE[body]), dir) < hit.dist;
}

// Glow of the sun and a thin layer of air around some planets, as far as it is in front of the hit.
// The air is lit by the sun too, a little of it stays visible at night.
vec3 glowAround(vec3 dir, Hit hit) {
    vec3 color = isInFront(BODY_SUN, dir, hit) ? sunGlow(dir) : vec3(0.0);
    vec3 middle;
    float size;

    const ivec4 AIR = ivec4(BODY_VENUS, BODY_EARTH, BODY_MARS, BODY_JUPITER);
    const vec3 AIR_COLOR[4] = vec3[4](vec3(0.55, 0.42, 0.20), vec3(0.22, 0.48, 0.90), vec3(0.42, 0.20, 0.12), vec3(0.36, 0.26, 0.18));
    const vec4 AIR_SIZE = vec4(0.09, 0.09, 0.05, 0.035);
    for (int i = 0; i < 4; i++) {
        middle = seenFrom(PLACE[AIR[i]]);
        size = HALF_SIZE[AIR[i]];
        if (!isInFront(AIR[i], dir, hit) || !isClose(middle, dir, size * 1.95)) continue;
        float away = missedBy(middle, size, dir) / AIR_SIZE[i];
        if (away >= 1.0) continue;
        vec3 closest = dir * max(dot(middle, dir), 0.0) - middle; // where you look closest past the planet, seen from its middle
        float light = mix(0.2, 1.0, daylight(PLACE[AIR[i]], normalize(closest)));
        color += AIR_COLOR[i] * floor((1.0 - away) * 3.0 + 1.0) / 3.0 * 0.62 * light;
    }
    return color;
}
