// The sky of the pocket spaces: every room floats next to the same black hole.
// needs minecraft:globals.glsl and expansion:space_sky.glsl
// Directions and positions are those of the world, 0 0 0 is where the player arrives in a room.

const float HOLE_PIXELS = 440.0; // pixels of the black hole in a full circle around the player, a whole number

// The colors of the disk, from its faint edge to the hot inside
const int DISK_STEPS = 8;
const vec3 DISK_COLOR[DISK_STEPS] = vec3[DISK_STEPS](
    vec3(0.063, 0.047, 0.110), vec3(0.153, 0.118, 0.239), vec3(0.231, 0.153, 0.329), vec3(0.329, 0.239, 0.443),
    vec3(0.416, 0.294, 0.451), vec3(0.635, 0.486, 0.671), vec3(0.859, 0.792, 0.808), vec3(1.0, 0.973, 0.965)
);

// ---- the room ----

// The rooms are 1000 blocks apart, see items/transporter/transport and first_transport/generate_room in the datapack
const int ROOM_DISTANCE = 1000;
const ivec3 ROOM = ivec3(0, 129, 0);
const vec3 ROOM_MIN = vec3(-10.0, 0.0, -10.0); // the inside of the walls
const vec3 ROOM_MAX = vec3(11.0, 21.0, 11.0);

vec3 placeInRoom() {
    ivec3 block = CameraBlockPos - ROOM;
    int half = ROOM_DISTANCE / 2;
    block.x = (((block.x + half) % ROOM_DISTANCE) + ROOM_DISTANCE) % ROOM_DISTANCE - half;
    return vec3(block) - CameraOffset;
}

// The walls are invisible barriers. This draws thin lines along the edges of the room.
vec3 roomEdges(vec3 place, vec3 dir, float time) {
    if (any(lessThan(place, ROOM_MIN)) || any(greaterThan(place, ROOM_MAX))) return vec3(0.0);

    vec3 toWall = (mix(ROOM_MIN, ROOM_MAX, greaterThan(dir, vec3(0.0))) - place) / dir;
    float dist = min(toWall.x, min(toWall.y, toWall.z));
    int axis = dist == toWall.x ? 0 : dist == toWall.y ? 1 : 2;
    vec3 hit = place + dir * dist - ROOM_MIN;
    vec2 wall = axis == 0 ? hit.zy : axis == 1 ? hit.xz : hit.xy;

    ivec2 pixel = clamp(ivec2(floor(wall * 16.0)), 0, 21 * 16 - 1);
    ivec2 fromEdge = min(pixel, 21 * 16 - 1 - pixel);
    int nearest = min(fromEdge.x, fromEdge.y);
    if (nearest > 0) return vec3(0.0);

    // the corners of the room have bright brackets
    float light = max(fromEdge.x, fromEdge.y) < 32 ? 0.9 : 0.28;

    // now and then a wave runs along the lines, away from the black hole
    vec3 block = floor(hit);
    float wave = fract(time * 40.0) * 180.0 - 12.0 - (block.z + 0.45 * abs(block.x - 10.0) + 0.3 * block.y);
    light = max(light, floor(smoothstep(4.0, 0.0, abs(wave)) * 5.0) / 5.0 * 0.7);
    return light * vec3(0.72, 0.55, 0.95);
}

// ---- the black hole ----

// The middle of the hole, a bit below the horizon of the room. The room is right above the edge of the disk.
const vec3 HOLE = vec3(0.0, -23.0, -109.0);
const float HOLE_SIZE = 8.0; // blocks, the distances below are in this size
const float DISK_INSIDE = 3.0;
const float DISK_OUTSIDE = 13.0;
const float RING = 0.9; // width of the rings in the disk

// The direction the disk turns around, and two directions along the disk
const vec3 DISK_UP = vec3(0.1961, 0.9805, 0.0098);
const vec3 DISK_X = vec3(0.9806, -0.1961, 0.0);
const vec3 DISK_Z = vec3(0.0019, 0.0096, -1.0);

// Brightness of a spot in the disk
float diskLight(vec3 p, vec3 toPlayer, float time) {
    float r = length(p);
    if (r < DISK_INSIDE || r > DISK_OUTSIDE) return 0.0;
    float heat = 1.0 - (r - DISK_INSIDE) / (DISK_OUTSIDE - DISK_INSIDE);

    // The disk is made of rings that turn at their own speed, the inner ones are the fastest. They are wider than
    // the pixels, or else neighboring pixels would flicker. Only whole turns in 24000 ticks, so there is no jump when
    // the time starts over.
    float turn = atan(dot(p, DISK_Z), dot(p, DISK_X)) / TAU;
    float ring = floor(r / RING);
    float middle = (ring + 0.5) * RING;
    float parts = floor(5.0 + middle);
    float part = fract(turn + time * floor(110.0 / pow(middle, 1.5) + 0.5) + hash1(ivec3(ring, 0, 310))) * parts;
    float here = hash1(ivec3(part, ring, 300));
    float next = hash1(ivec3(mod(floor(part) + 1.0, parts), ring, 300));
    float streaks = mix(here, next, smoothstep(0.0, 1.0, fract(part)));

    // the side that comes towards the player is brighter
    float towards = dot(cross(p / r, DISK_UP), toPlayer);
    float light = heat * (0.44 + 0.78 * streaks) + 0.35 * smoothstep(0.80, 1.0, heat);
    return light * smoothstep(0.0, 0.15, heat) * (1.0 + 0.35 * towards);
}

// The black hole is always drawn as it looks from the place of arrival. If it followed every step of the player, its edges
// would jump from pixel to pixel all the time.
const vec3 HOLE_VIEW = vec3(0.5, 1.62, 0.5);

// Upright square pixels, like on a round wall around the player. They get smaller towards straight up and down.
vec3 holePixel(vec3 dir) {
    const float SIZE = TAU / HOLE_PIXELS;
    float around = (floor(atan(dir.x, -dir.z) / SIZE) + 0.5) * SIZE;
    float height = (floor(asinh(dir.y / max(length(dir.xz), 0.001)) / SIZE) + 0.5) * SIZE;
    return normalize(vec3(sin(around), sinh(height), -cos(around)));
}

struct Sky {
    vec3 color;
    vec3 dir;   // where the light came from
    float dist; // blocks to the disk or the hole, everything behind that is hidden
};

// The hole bends the light. This follows the light back from the player, in the plane through the player and the hole.
Sky blackHole(vec3 dir, float time) {
    Sky sky = Sky(vec3(0.0), dir, 1e6);
    vec3 from = (HOLE_VIEW - HOLE) / HOLE_SIZE;
    float r = length(from);
    vec3 up = from / r;
    float outwards = dot(dir, up);
    float sideways = sqrt(max(1.0 - outwards * outwards, 1e-6));
    vec3 along = (dir - up * outwards) / sideways;

    // u is 1 / distance to the hole, for every angle around the hole that the light has passed
    const float STEP = 0.21;
    const vec2 TURN = vec2(cos(STEP), sin(STEP));
    float u = 1.0 / r;
    float change = -u * outwards / sideways;
    float angle = 0.0;
    float atDisk = atan(-dot(up, DISK_UP), dot(along, DISK_UP)); // angle where the light goes through the disk
    if (atDisk < 0.0) atDisk += TAU / 2.0;

    float light = 0.0;
    for (int i = 0; i < 32; i++) {
        // without gravity it would only turn, gravity pulls before and after that
        float before = u;
        change += 0.75 * u * u * STEP;
        u = before * TURN.x + change * TURN.y;
        change = change * TURN.x - before * TURN.y + 0.75 * u * u * STEP;
        angle += STEP;
        if (angle >= atDisk && atDisk < TAU) {
            // Light that goes through the disk again after another half turn is left out, it only makes a few loose pixels.
            float there = mix(u, before, (angle - atDisk) / STEP);
            if (there > 0.0) {
                vec3 p = (up * cos(atDisk) + along * sin(atDisk)) / there;
                float found = diskLight(p, up, time);
                light = found;
                if (found > 0.1) { // the front hides everything behind it
                    sky.dist = distance(p, from) * HOLE_SIZE;
                    break;
                }
            }
            atDisk = TAU;
        }
        if (u >= 1.0) {
            sky.dist = min(sky.dist, r * HOLE_SIZE);
            sky.dir = vec3(0.0);
            break;
        }
        if (u <= 0.0) {
            angle -= STEP * u / (u - before);
            sky.dir = up * cos(angle) + along * sin(angle);
            break;
        }
    }

    // light that went around the hole a few times makes a thin ring
    float miss = r * sideways / sqrt(1.0 - 1.0 / r); // the light would pass the hole at this distance without its gravity
    if (outwards < 0.0 && abs(miss - 2.66) < 0.09 && light < 0.045) light = 0.62;

    if (light > 0.045) sky.color = DISK_COLOR[min(int(light * 7.5), DISK_STEPS - 1)];
    return sky;
}

// ---- things around the black hole ----

// Other pocket spaces, and blocks that were lost in one. They go around the hole, far enough from the room of the player.
const int ROOMS = 5;
const int THINGS = 13; // some graphics cards only pass 60 numbers to the fragment shader, this uses 52 of them

// The place of a thing seen from the player, and the distance from its middle to a side.
// The vertex shaders do this, because it's the same for every pixel.
vec4 thingAt(int i, float time) {
    bool isRoom = i < ROOMS;
    vec3 random = hash3(ivec3(i, 0, 330));
    // half of the blocks is between the room and the hole, above the disk
    float away = isRoom ? 190.0 + 300.0 * random.x : i % 2 == 0 ? 62.0 + 26.0 * random.x : 142.0 + 60.0 * random.x;
    float height = isRoom ? 30.0 + 170.0 * random.y * random.y : 14.0 + 40.0 * random.y;
    float size = isRoom ? 10.5 : 1.2 + 1.3 * fract(random.z * 7.0);
    float turn = TAU * (random.z - time * floor(5000.0 / pow(away, 1.5) + 1.5));
    return vec4(HOLE + DISK_UP * height + away * (DISK_X * cos(turn) + DISK_Z * sin(turn)) - placeInRoom(), size);
}

// Colors of the lost blocks: the top and the sides
const int KINDS = 6;
const vec3 TOP[KINDS] = vec3[KINDS](
    vec3(0.42, 0.62, 0.28), vec3(0.50, 0.50, 0.52), vec3(0.68, 0.53, 0.32), vec3(0.72, 0.36, 0.22), vec3(0.86, 0.84, 0.62), vec3(0.62, 0.78, 0.92)
);
const vec3 SIDE[KINDS] = vec3[KINDS](
    vec3(0.47, 0.33, 0.23), vec3(0.46, 0.46, 0.48), vec3(0.62, 0.48, 0.29), vec3(0.62, 0.29, 0.18), vec3(0.80, 0.78, 0.56), vec3(0.54, 0.70, 0.87)
);

vec3 lostBlock(int kind, vec3 normal, ivec2 pixel, float light) {
    bool top = normal.y > 0.5;
    vec3 color = top ? TOP[kind] : SIDE[kind];
    if (kind == 0 && abs(normal.y) < 0.5 && pixel.y > 5 - int(hash1(ivec3(pixel.x, 7, 320)) * 2.0)) color = TOP[0]; // grass
    if (kind == 2 && !top) color *= pixel.y % 2 == 0 ? 0.82 : 1.0;                                                   // planks
    return color * (0.82 + 0.10 * floor(hash1(ivec3(pixel, 321 + kind)) * 3.0)) * light;
}

vec3 thingsAround(vec4 things[THINGS], vec3 place, vec3 dir, Sky sky, float time) {
    // Most pixels miss everything. The graphics card is slow at reading an array with a changing index,
    // a small loop like the first one is written out by the compiler and has none.
    int hits = 0;
    for (int i = 0; i < THINGS; i++) {
        float ahead = dot(things[i].xyz, dir);
        float radius = things[i].w * 1.7321;
        if (ahead > 0.0 && dot(things[i].xyz, things[i].xyz) - ahead * ahead < radius * radius) hits |= 1 << i;
    }

    vec3 color = sky.color;
    float nearest = sky.dist;
    for (int i = 0; i < THINGS && hits >> i != 0; i++) {
        if ((hits >> i & 1) == 0) continue;
        vec3 middle = things[i].xyz;
        float size = things[i].w;
        float dist = dot(middle, dir);

        // turn the light instead of the block
        bool isRoom = i < ROOMS;
        vec3 axis = normalize(hash3(ivec3(i, 1, 331)) - 0.5);
        float tumble = TAU * (hash1(ivec3(i, 2, 331)) + time * (isRoom ? 3.0 : 40.0 + 6.0 * float(i)));
        vec3 d = turnAround(dir, axis, tumble);
        vec3 o = -turnAround(middle, axis, tumble);
        vec3 a = (-size * sign(d) - o) / d;
        vec3 b = (size * sign(d) - o) / d;
        float enter = max(a.x, max(a.y, a.z));
        float leave = min(b.x, min(b.y, b.z));
        if (enter > leave || enter < 0.0 || enter > nearest) continue;

        if (isRoom) {
            // a glass cube with glowing edges, the back shows through the front. In some of them somebody left the lights on.
            for (int back = 0; back < 2; back++) {
                vec3 p = abs(o + d * (back == 0 ? enter : leave)) / size;
                float edge = p.x + p.y + p.z - max(p.x, max(p.y, p.z)) - min(p.x, min(p.y, p.z)); // the second largest
                color += (edge > 0.86 ? 0.42 : 0.05) * (back == 0 ? 1.0 : 0.45) * vec3(0.72, 0.55, 0.95) * clamp(330.0 / dist, 0.4, 1.0);
            }
            vec3 lamp = abs(o + d * dot(-o, d)) / size;
            if (i % 3 == 0 && max(lamp.x, max(lamp.y, lamp.z)) < 0.24) color += vec3(0.95, 0.70, 0.35) * 0.7;
        } else {
            vec3 hit = o + d * enter;
            vec3 normal = -sign(d) * vec3(equal(a, vec3(enter)));
            vec2 side = normal.x != 0.0 ? hit.zy : normal.y != 0.0 ? hit.xz : hit.xy;
            ivec2 pixel = clamp(ivec2(floor((side / size * 0.5 + 0.5) * 8.0)), 0, 7);
            // lit by the disk
            float light = 0.30 + 0.75 * max(dot(turnAround(normal, axis, -tumble), normalize(HOLE - place - dir * enter)), 0.0);
            color = lostBlock(i % KINDS, normal, pixel, floor(light * 6.0 + 0.5) / 6.0) * vec3(0.95, 0.86, 1.0);
            nearest = enter;
        }
    }
    return color;
}

// things comes from thingAt()
vec3 pocketSpaceSky(vec4 things[THINGS], vec3 dir, float time) {
    vec3 place = placeInRoom();
    vec3 pixel = holePixel(dir);
    Sky sky = blackHole(pixel, time);
    // the stars have smaller pixels, so the bend is added to the exact direction
    if (sky.color == vec3(0.0) && sky.dir != vec3(0.0)) sky.color = stars(normalize(dir + sky.dir - pixel), 0.2, time);
    vec3 color = thingsAround(things, place, dir, sky, time);
    return min(color + roomEdges(place, dir, time), 1.0);
}
