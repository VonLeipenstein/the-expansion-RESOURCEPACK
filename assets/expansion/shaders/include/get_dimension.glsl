// needs minecraft:fog.glsl and expansion:compare_float.glsl

#define DIM_OTHER     0
#define DIM_ASTEROIDS 1
#define DIM_MOON      2
#define DIM_SPACE     3
#define DIM_EUROPA    4
#define DIM_VENUS     5
#define DIM_STORAGE   6
#define DIM_MARS      7
#define DIM_JUPITER   8

// quick check for shaders that run for every block
bool isSpace() {
    return approxEquals(FogCloudsEnd, 0.0013, 0.00001);
}

// Dimensions are recognised by the visual/cloud_fog_end_distance attribute of their dimension type.
// The game caps that value at the cloud distance setting (chunks * 16), so the tiny ids always arrive unchanged.
int getDimension() {
    float id = FogCloudsEnd;

    if (approxEquals(id, 0.0011, 0.00001)) return DIM_MOON;
    if (approxEquals(id, 0.0012, 0.00001)) return DIM_ASTEROIDS;
    if (isSpace()) return DIM_SPACE;
    if (approxEquals(id, 0.0014, 0.00001)) return DIM_EUROPA;
    if (approxEquals(id, 0.0015, 0.00001)) return DIM_STORAGE;
    if (approxEquals(id, 0.0016, 0.00001)) return DIM_JUPITER;

    // Under water the game replaces the cloud distance with the water fog distance.
    // The water fog of Europa starts at -9 (visual/water_fog_start_distance of its dimension type), everywhere else at -8.
    // Unlike the end and the color the game never changes the start, so every biome can have its own water fog.
    if (approxEquals(id, FogEnvironmentalEnd, 0.001)) {
        if (approxEquals(FogEnvironmentalStart, -9.0, 0.01)) return DIM_EUROPA;
        return DIM_OTHER;
    }

    // Mars and Venus have real clouds. 200 and 1000 are no multiples of 16, so a capped vanilla value can't match them.
    if (approxEquals(id, 200.0, 0.01))  return DIM_MARS;
    if (approxEquals(id, 1000.0, 0.01)) return DIM_VENUS;

    // Venus with a short cloud distance setting: its fog ends at 150, or closer while it rains
    if (FogEnvironmentalStart <= 0.0 && FogEnvironmentalEnd > 96.5 && FogEnvironmentalEnd < 150.5 && FogSkyEnd < 100.5) return DIM_VENUS;

    return DIM_OTHER;
}
