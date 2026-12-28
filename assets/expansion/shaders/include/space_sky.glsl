// Pixel art skies for the Expansion dimensions, drawn over the whole screen by core/stars.
// needs minecraft:fog.glsl and expansion:get_dimension.glsl
// All colors are added to the sky behind them, so black is invisible.

#define TAU 6.28318530718

const float CLOUD_PIXELS = 90.0;  // higher makes the pixels of the clouds smaller
const float STAR_SIZE = 0.0039;   // size of a star pixel
const float STAR_CELLS = 50.0;        // a side of the sky has 50 x 50 cells with at most one star
const float SMALL_STAR_CELLS = 100.0; // for the small stars of the milky way
const vec3 STARS_UP = vec3(0.02, 1.0, 0.03);

// The skies cover the whole screen, also behind the terrain, so every layer of clouds counts.
// Always calculate the masks first and skip the clouds that end up black.
const float BLACK = 0.069;        // palette() turns everything below this into black
const float CLOUD_MAX = 1.14;     // clouds() never gets higher than this

// ---- noise ----

uint hashUint(uvec3 v) {
    v = v * 1664525u + 1013904223u;
    v.x += v.y * v.z; v.y += v.z * v.x; v.z += v.x * v.y;
    v ^= v >> 16u;
    v.x += v.y * v.z; v.y += v.z * v.x; v.z += v.x * v.y;
    return v.x ^ v.z;
}

float hash1(ivec3 p) {
    return float(hashUint(uvec3(p + 4096)) >> 8u) / 16777216.0;
}

// three random numbers at once, with only 1024 different values
vec3 hash3(ivec3 p) {
    uint h = hashUint(uvec3(p + 4096));
    return vec3(uvec3(h, h >> 10u, h >> 20u) & 1023u) / 1024.0;
}

// Clouds from about 0 to 1. Made of rotated waves instead of random numbers,
// because this runs for every pixel on the screen and random noise is several times slower.
float wave(vec3 p) {
    return dot(sin(p), cos(p.yzx * 1.37 + 0.7));
}

float clouds(vec3 p) {
    const mat3 TURN = mat3(0.36, 0.48, -0.80, -0.80, 0.60, 0.0, 0.48, 0.64, 0.60);
    p = TURN * p * 2.6;
    float value = wave(p);
    p = TURN * p * 2.03 + value * 0.5;
    value += wave(p) * 0.55;
    p = TURN * p * 2.01 + value * 0.4;
    value += wave(p) * 0.3;
    return 0.5 + value * 0.115;
}

// ---- helpers ----

// Rounds a direction to a grid of small cubes, like a sphere built out of blocks.
// A flat grid would need the six sides of a skybox, and their corners are visible.
vec3 pixelate(vec3 dir) {
    return normalize(floor(dir * CLOUD_PIXELS) + 0.5);
}

vec3 turnAround(vec3 dir, vec3 axis, float angle) {
    return dir * cos(angle) + cross(axis, dir) * sin(angle) + axis * dot(axis, dir) * (1.0 - cos(angle));
}

// flat steps from black over three colors, very bright values are squeezed so they keep some detail
vec3 palette(float value, vec3 dark, vec3 middle, vec3 light) {
    float v = floor((1.0 - exp(-max(value, 0.0) * 1.25)) * 12.0) / 12.0;
    return v < 0.35 ? dark * (v / 0.35) : v < 0.7 ? mix(dark, middle, (v - 0.35) / 0.35) : mix(middle, light, (v - 0.7) / 0.3);
}

// keeps the clouds away from the sun, they are added to its color and would turn it white
float awayFromSun(vec3 p, vec3 sun, float radius) {
    return smoothstep(radius * 0.25, radius, distance(p, sun));
}

// The sky has six sides like a skybox, but stretched so that everything on them is about the same size.
// Returns the place on the side from 0 to 1, and the number of the side.
vec3 getPlace(vec3 dir) {
    vec3 a = abs(dir);
    int face = a.x >= a.y && a.x >= a.z ? 0 : a.y >= a.z ? 1 : 2;
    vec3 side = face == 0 ? dir.yzx : face == 1 ? dir.xzy : dir.xyz;
    return vec3((atan(side.xy / abs(side.z)) * 8.0 / TAU + 1.0) * 0.5, face * 2 + (side.z > 0.0 ? 1 : 0));
}

vec3 placeToDir(vec2 place, int side) {
    vec2 uv = tan((place * 2.0 - 1.0) * TAU / 8.0);
    float s = side % 2 == 1 ? 1.0 : -1.0;
    return normalize(side < 2 ? vec3(s, uv) : side < 4 ? vec3(uv.x, s, uv.y) : vec3(uv, s));
}

// Splits the sky into cells for stars and rocks. Returns the cell that contains dir.
ivec3 getCell(vec3 dir, float cells) {
    vec3 place = getPlace(dir);
    return ivec3(floor(place.xy * cells), place.z);
}

// Random spot inside of a cell, from 0 to 1. Most cells are empty, so check that first.
vec2 spotInCell(ivec3 cell) {
    return 0.22 + 0.56 * vec2(hash1(cell + ivec3(0, 0, 10)), hash1(cell + ivec3(0, 0, 20)));
}

vec3 getSpot(ivec3 cell, float cells) {
    return placeToDir((vec2(cell.xy) + spotInCell(cell)) / cells, cell.z);
}

// Quick check to skip the pixels that can't be on a star, offset is the distance to the star in cells
bool isFar(vec2 offset) {
    return max(abs(offset.x), abs(offset.y)) > 0.32;
}

// position next to a spot in star pixels, level with the given axis so everything stays a clean square
vec2 pixelsFrom(vec3 dir, vec3 spot, vec3 axis) {
    vec3 right = normalize(cross(axis, spot));
    return vec2(dot(dir, right), dot(dir, cross(spot, right))) / STAR_SIZE;
}

// The star of a cell, black next to it. place comes from getPlace(dir).
vec3 starOf(ivec3 cell, vec3 place, vec3 dir, float time) {
    vec2 at = spotInCell(cell);
    if (isFar(place.xy * STAR_CELLS - vec2(cell.xy) - at)) return vec3(0.0);
    ivec2 d = abs(ivec2(floor(pixelsFrom(dir, placeToDir((vec2(cell.xy) + at) / STAR_CELLS, cell.z), STARS_UP) + 0.5)));
    if (d.x + d.y > 1) return vec3(0.0);
    float kind = hash1(cell + ivec3(0, 0, 30));
    float tint = hash1(cell + ivec3(0, 0, 40));

    // most stars are small and dim, a few are bright with four short arms
    float light = d.x + d.y == 0 ? mix(0.25, 0.8, kind * kind) : 0.0;
    if (kind > 0.94) light = d.x + d.y == 0 ? 1.0 : 0.35;

    // whole cycles per 24000 ticks, so there is no jump when the time starts over
    light *= 0.85 + 0.15 * sin(time * TAU * floor(150.0 + tint * 200.0) + kind * TAU);

    vec3 color = tint < 0.6 ? vec3(1.0) : tint < 0.82 ? vec3(0.65, 0.8, 1.0) : tint < 0.94 ? vec3(1.0, 0.85, 0.6) : vec3(1.0, 0.65, 0.6);
    return color * light;
}

// chance goes from 0 to 1
vec3 stars(vec3 dir, float chance, float time) {
    vec3 place = getPlace(dir);
    ivec3 cell = ivec3(floor(place.xy * STAR_CELLS), place.z);
    return hash1(cell) > chance ? vec3(0.0) : starOf(cell, place, dir, time);
}

// ---- milky way ----

// The milky way is a river of small stars around the whole sky, there are no clouds in it.
// axis is the direction it turns around, so it is a quarter turn away from it. core is where it is the widest and has the most stars.
mat3 milkyWay(vec3 axis, vec3 core) {
    vec3 across = normalize(cross(axis, core));
    return mat3(across, normalize(axis), cross(across, normalize(axis)));
}

// How many stars there are around a spot in the sky, from 0 to 1
float starsInRiver(vec3 p, mat3 river) {
    vec3 q = p * river;
    float along = abs(atan(q.x, q.z)); // 0 at the core, half a turn on the other side
    float beside = asin(clamp(q.y, -1.0, 1.0)) + 0.2 * (clouds(p * 1.6 + 5.0) - 0.5);
    float near = exp(-along * along * 1.78);

    float width = 0.11 + 0.08 * near;
    float rough = clouds(p * 3.2 + 11.0) - 0.5;
    float amount = exp(-beside * beside / (width * width)) * (0.4 + 0.4 * near + 1.5 * rough);
    amount += 0.55 * exp(-along * along * 6.9 - beside * beside * 51.0);

    // a dark lane of dust runs through the middle, except on the other side
    float middle = 0.015 + 0.22 * (clouds(p * 2.3 + 31.0) - 0.5);
    float lane = (beside - middle) / (0.026 + 0.022 * near);
    amount *= 1.0 - 0.97 * exp(-lane * lane) * smoothstep(2.4, 1.3, along);
    return clamp(amount, 0.0, 1.0);
}

// Stars with a milky way. amount goes from 0, which is the same as stars(), to 1.
// The river is only calculated for the few pixels that are on a star, and in the middle of that star, so stars are never cut in half.
vec3 starRiver(vec3 dir, mat3 river, float amount, float time) {
    const float CHANCE = 0.16; // of a star in the rest of the sky
    vec3 place = getPlace(dir);
    ivec3 cell = ivec3(floor(place.xy * STAR_CELLS), place.z);
    float random = hash1(cell);
    if (random <= CHANCE + 0.5 * amount) {
        vec3 color = starOf(cell, place, dir, time);
        if (color != vec3(0.0)) return random <= CHANCE || random <= CHANCE + 0.5 * amount * starsInRiver(getSpot(cell, STAR_CELLS), river) ? color : vec3(0.0);
    }

    // the many small stars, they are all close to the river
    if (amount == 0.0 || abs(dot(dir, river[1])) > 0.5) return vec3(0.0);
    place.xy *= SMALL_STAR_CELLS;
    cell = ivec3(floor(place.xy), place.z + 200.0);
    vec3 randoms = hash3(cell);
    if (randoms.z > 0.8 * amount) return vec3(0.0);
    vec2 at = 0.14 + 0.72 * randoms.xy;
    if (isFar(place.xy - vec2(cell.xy) - at)) return vec3(0.0);
    vec3 spot = placeToDir((vec2(cell.xy) + at) / SMALL_STAR_CELLS, int(place.z));
    if (ivec2(floor(pixelsFrom(dir, spot, STARS_UP) + 0.5)) != ivec2(0)) return vec3(0.0);
    float chance = amount * starsInRiver(spot, river);
    if (randoms.z > 0.8 * chance) return vec3(0.0);

    float kind = hash1(cell + ivec3(0, 0, 30));
    float tint = hash1(cell + ivec3(0, 0, 40));
    float light = mix(0.10, 0.75, kind * kind * kind) * (0.6 + 0.6 * chance);
    return light * (tint < 0.6 ? vec3(1.0) : tint < 0.85 ? vec3(0.7, 0.82, 1.0) : vec3(1.0, 0.87, 0.68));
}

// ---- skies ----

vec3 spaceSky(vec3 dir, float time) {
    return starRiver(dir, milkyWay(vec3(0.45, 0.85, -0.45), vec3(0.35, 0.6, 0.9)), 1.0, time);
}

// brown dust belt in the plane of the sun, with small rocks slowly passing by
vec3 asteroidsSky(vec3 dir, float time) {
    // where visual/moon_angle 90 of the dimension type puts the sun, the belt runs through it
    const vec3 SUN = vec3(0.0, 0.0, 1.0);
    const vec3 AXIS = vec3(0.330, 0.944, 0.0);

    vec3 p = pixelate(dir);
    float height = dot(p, AXIS);
    vec3 along = p - AXIS * height;
    float bend = clouds(p * 2.0 + 5.0) - 0.5;
    float belt = exp(-pow(height + bend * 0.12, 2.0) * 30.0);

    vec3 color = vec3(0.0);

    // stretched along the belt, so it looks like streaks of dust
    float dust = belt * awayFromSun(p, SUN, 0.28);
    if (dust * (0.65 + 1.25 * CLOUD_MAX) > BLACK) {
        vec3 streaks = along * 3.0 + AXIS * height * 14.0;
        float shape = smoothstep(0.3, 0.75, clouds(streaks + 17.0));
        if (shape > 0.0) shape *= 0.45 + 1.25 * clouds(streaks * 2.7 + 37.0);
        color = palette(dust * (0.2 + shape), vec3(0.06, 0.04, 0.03), vec3(0.20, 0.13, 0.08), vec3(0.42, 0.31, 0.20));
    }

    // faint cold haze in the rest of the sky
    float haze = 1.0 - belt;
    if (haze * (0.4 + 1.1 * CLOUD_MAX) > BLACK) haze *= smoothstep(0.42, 0.9, clouds(p * 2.4 + bend * 2.0 + 71.0));
    if (haze * (0.4 + 1.1 * CLOUD_MAX) > BLACK) {
        haze *= 0.4 + 1.1 * clouds(p * 8.0 + 81.0);
        color += palette(haze, vec3(0.015, 0.04, 0.05), vec3(0.03, 0.10, 0.12), vec3(0.07, 0.17, 0.19));
    }

    // the rocks turn around the belt axis, once in 24000 ticks
    vec3 moved = turnAround(dir, AXIS, time * TAU);
    ivec3 cell = getCell(moved, 40.0) + ivec3(0, 0, 60);
    if (hash1(cell) < 0.3 * exp(-height * height * 70.0)) {
        vec3 spot = getSpot(cell - ivec3(0, 0, 60), 40.0);
        float size = hash1(cell + ivec3(0, 0, 30));
        ivec2 rock = size > 0.93 ? ivec2(4, 3) : size > 0.65 ? ivec2(3, 2) : ivec2(2, 2);
        ivec2 d = ivec2(floor(pixelsFrom(moved, spot, AXIS) + vec2(rock) * 0.5));
        bool inside = d.x >= 0 && d.y >= 0 && d.x < rock.x && d.y < rock.y;
        bool corner = rock.x > 2 && d == ivec2(rock.x - 1, 0);
        if (inside && !corner) return d.x + (rock.y - 1 - d.y) < rock.x - 1 ? vec3(0.56, 0.50, 0.43) : vec3(0.25, 0.21, 0.18);
    }

    return color + stars(dir, 0.22 * (1.0 - 0.6 * belt), time);
}

// On the Moon and Mars the sky turns with the sun, which is always at 0 1 0. The core is on the other side of the sky,
// so it is up all night, and the river stays away from the sun.

// clear black sky with a milky way
vec3 moonSky(vec3 dir, float time) {
    return starRiver(dir, milkyWay(vec3(0.62, 0.66, 0.42), vec3(0.78, -0.59, -0.22)), 1.0, time);
}

// The same through a bit of red dust. The milky way is only there at night because the daylight outshines it.
vec3 marsSky(vec3 dir, float time) {
    float night = 1.0 - smoothstep(0.1, 0.5, FogColor.r);
    return starRiver(dir, milkyWay(vec3(-0.55, 0.68, 0.48), vec3(-0.81, -0.58, -0.11)), 0.85 * night, time) * mix(vec3(1.0), vec3(1.0, 0.84, 0.70), night);
}

// thin icy veils
vec3 europaSky(vec3 dir, float time) {
    vec3 p = pixelate(dir);
    vec3 color = stars(dir, 0.2, time);
    float amount = 1.3 * awayFromSun(p, vec3(0.0, 1.0, 0.0), 0.9);
    if (amount > BLACK) amount *= smoothstep(0.35, 0.65, clouds(p * 1.5 + 77.0));
    if (amount < BLACK) return color;

    float bend = clouds(p * 1.7 + 9.0) - 0.5;
    amount *= smoothstep(0.48, 0.85, clouds(vec3(p.x * 6.0, p.y * 1.5, p.z * 2.5) + bend * 4.0 + 33.0));
    return color + palette(amount, vec3(0.008, 0.035, 0.045), vec3(0.02, 0.10, 0.13), vec3(0.08, 0.21, 0.24));
}

// layers of sulphur haze drifting by, no stars get through
vec3 venusSky(vec3 dir, float time) {
    vec3 p = pixelate(dir);
    if (p.y <= 0.03) return vec3(0.0); // fades out at the horizon, where the land fades into the fog
    vec3 moved = turnAround(p, vec3(0.0, 1.0, 0.0), time * TAU * 2.0);
    float bend = clouds(moved * 1.5 + 3.0) - 0.5;
    float haze = smoothstep(0.38, 0.8, clouds(vec3(moved.x * 2.0, p.y * 7.0 + bend * 3.0, moved.z * 2.0) + 13.0));
    return palette(haze, vec3(0.05, 0.035, 0.01), vec3(0.13, 0.10, 0.04), vec3(0.24, 0.20, 0.10)) * smoothstep(0.03, 0.3, p.y);
}

// bands of storm clouds around the whole planet
vec3 jupiterSky(vec3 dir, float time) {
    vec3 p = pixelate(dir);
    vec3 moved = turnAround(p, vec3(0.0, 1.0, 0.0), time * TAU * 3.0);
    float bend = clouds(vec3(moved.x * 2.5, p.y * 4.0, moved.z * 2.5) + 5.0) - 0.5;
    float bands = 0.5 + 0.5 * sin(p.y * 13.0 + bend * 7.0);
    float amount = bands * (0.35 + 0.9 * clouds(vec3(moved.x * 3.0, p.y * 11.0 + bend * 4.0, moved.z * 3.0) + 19.0));
    return palette(amount, vec3(0.03, 0.03, 0.02), vec3(0.06, 0.10, 0.09), vec3(0.09, 0.20, 0.20)) * smoothstep(0.04, 0.3, abs(p.y));
}

// the space dimension is drawn by space_view.glsl, and the pocket spaces by pocket_space.glsl
vec3 expansionSky(int dimension, vec3 dir, float time) {
    switch (dimension) {
        case DIM_ASTEROIDS: return asteroidsSky(dir, time);
        case DIM_MOON:      return moonSky(dir, time);
        case DIM_MARS:      return marsSky(dir, time);
        case DIM_EUROPA:    return europaSky(dir, time);
        case DIM_VENUS:     return venusSky(dir, time);
        case DIM_JUPITER:   return jupiterSky(dir, time);
        default:            return vec3(0.0);
    }
}
