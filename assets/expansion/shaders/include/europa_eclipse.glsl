// The eclipse of Europa: the sun passes behind Jupiter once in every day of 85000 ticks.
// The darkness itself is timeline/europa/eclipse.json in the datapack, the cold is mechanics/temperature/set_biome_temp/europa.
// needs minecraft:fog.glsl, expansion:compare_float.glsl and expansion:get_dimension.glsl

// Changing one of these moves the eclipse, so the ticks in the datapack have to change too (see .claude/research/tools/europa/eclipse.py there).
#define JUPITER_ANGLE 50.0   // visual/sun_angle in dimension_type/europa.json of the datapack
#define JUPITER_SCALE 1.43
#define JUPITER_OFFSET -21.4
#define EUROPA_SUN_SCALE 0.667
#define EUROPA_SUN_OFFSET 0.0 // the sun disappears behind the right half of Jupiter

#define JUPITER_HALO 1.3      // the square is this much bigger than the art, to leave room for the glow around it

const vec2 JUPITER_CENTER = vec2(32.0, 31.5); // of the art, in pixels
const vec2 JUPITER_HALF = vec2(31.0, 31.5);

// The angle of the sun from 0 to 360, the stars turn with it. 0 is straight up.
// timeline/europa/day.json hides it in the fog distances that also tell the dimensions apart,
// because the game has no other way to tell a shader what time it is on Europa.
float europaSunAngle() {
    if (approxEquals(FogCloudsEnd, 0.0014, 0.00001)) return (FogCloudsEnd - 0.0014) / 0.000008 * 360.0;
    return (FogEnvironmentalStart + 9.0) / 0.008 * 360.0; // under water
}

// from a direction that turns with the sun to one in which Jupiter stands still at 0 1 0, apart from its sideways offset
vec3 sunToJupiter(vec3 dir, float sunAngle) {
    float angle = radians(sunAngle - JUPITER_ANGLE);
    return vec3(dir.x, dir.y * cos(angle) - dir.z * sin(angle), dir.y * sin(angle) + dir.z * cos(angle));
}

// the pixel of the art that is drawn in this direction, far outside of it for the other half of the sky
vec2 getJupiterPixel(vec3 dir) {
    if (dir.y < 0.05) return vec2(-1000.0);
    vec2 place = dir.xz / dir.y * 100.0 - vec2(JUPITER_OFFSET, 0.0);
    return (place / (30.0 * JUPITER_SCALE) * 0.5 + 0.5) * 64.0;
}

// the exact outline of the art, a square with rounded corners
bool isJupiter(vec2 place) {
    ivec2 pixel = ivec2(floor(place));
    ivec2 edge = min(pixel - ivec2(1, 0), 62 - pixel);
    if (edge.x < 0 || edge.y < 0) return false;
    int corner = edge.y == 0 ? 4 : edge.y == 1 ? 2 : edge.y < 4 ? 1 : 0;
    return edge.x >= corner;
}

// distance to the outline in pixels, below 0 is inside
float jupiterDistance(vec2 place) {
    vec2 d = abs(place - JUPITER_CENTER) - JUPITER_HALF + 5.0;
    return length(max(d, 0.0)) + min(max(d.x, d.y), 0.0) - 5.0;
}

// Jupiter for one pixel of the art. The night side sweeps over it when the sun comes close,
// and sunlight that bends through the atmosphere glows around it while the sun is hidden.
vec3 jupiterColor(vec2 place, vec3 art, float sunAngle) {
    vec3 sun = sunToJupiter(normalize(vec3(EUROPA_SUN_OFFSET, 100.0, 0.0)), sunAngle);
    vec3 center = normalize(vec3(JUPITER_OFFSET, 100.0, 0.0));
    float apart = degrees(acos(clamp(dot(sun, center), -1.0, 1.0)));
    if (apart > 48.0) return art;

    vec2 pixel = floor(place) + 0.5;
    vec2 p = (pixel - JUPITER_CENTER) / JUPITER_HALF;
    vec2 sunPixel = getJupiterPixel(sun);
    vec2 toSun = (sunPixel - JUPITER_CENTER) / JUPITER_HALF;

    // shade it like a ball with the outline of a square. phase is half a turn when everything is lit and 0 when the sun is behind it
    float amount = pow(clamp((apart - 10.0) / 38.0, 0.0, 1.0), 1.5);
    float phase = radians(180.0) * amount;
    vec2 q = p * p;
    float round2 = min(sqrt(dot(q, q)), 1.0);
    float light = dot(p, normalize(toSun)) * sin(phase) - sqrt(1.0 - round2) * cos(phase);
    float dark = -0.3 * amount;
    vec3 color = art * mix(vec3(0.05, 0.035, 0.04), vec3(1.0), smoothstep(dark, dark + 0.3, light));

    // the glow is the strongest at the edge closest to the sun
    float edge = jupiterDistance(pixel);
    float glow = edge < 0.0 ? exp((edge + 0.5) * 1.1) : 0.6 * exp(-(edge - 0.5) * 0.42);
    glow *= min(2.0 * exp(-1.25 * distance(p, toSun)), 1.0);
    glow *= smoothstep(14.0, -5.0, jupiterDistance(sunPixel));
    glow = floor(glow * 14.0) / 14.0;
    const vec3 RED = vec3(0.50, 0.13, 0.05), ORANGE = vec3(1.0, 0.48, 0.16), WHITE = vec3(1.0, 0.90, 0.70);
    return color + (glow < 0.35 ? RED * (glow / 0.35) : glow < 0.7 ? mix(RED, ORANGE, (glow - 0.35) / 0.35) : mix(ORANGE, WHITE, (glow - 0.7) / 0.3));
}
