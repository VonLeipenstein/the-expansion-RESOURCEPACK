// The sun and moon of every world. Edit this table to change a sky.
// needs expansion:get_dimension.glsl, expansion:celestial_effects.glsl and expansion:europa_eclipse.glsl

// frames in textures/environment/celestial/sun.png (64x64 each, top to bottom)
#define SUN_SUN        0
#define SUN_EMPTY      1
#define SUN_BLACK_HOLE 2
#define SUN_JUPITER    3

// frames in textures/environment/celestial/moon/*.png (32x32 each, top to bottom)
#define MOON_MOON      0
#define MOON_EARTH     1
#define MOON_SUN       2
#define MOON_EMPTY     3

#define HIDDEN     -1
#define REAL_PLANETS -2 // draws the sun and planets of the solar system over the whole sky, see planets.glsl

struct Celestial {
    int frame;    // frame in the texture, or HIDDEN
    float scale;  // size compared to the vanilla sun or moon, higher is bigger
    float offset; // sideways shift, so bodies don't overlap on their path. The sky is 100 away, so 10 is about 6 degrees
    float roll;   // degrees turned around its own center
    int fx;       // animation from celestial_effects.glsl
};

Celestial getSun(int dimension) {
    switch (dimension) {
        case DIM_JUPITER:
        case DIM_SPACE:
        case DIM_ASTEROIDS: return Celestial(HIDDEN,         1.0,    0.0, 0.0, FX_NONE);
        case DIM_MOON:      return Celestial(SUN_SUN,        0.667, 10.0, 0.0, FX_SUN);
        case DIM_EUROPA:    return Celestial(SUN_JUPITER, JUPITER_SCALE, JUPITER_OFFSET, 0.0, FX_JUPITER);
        case DIM_VENUS:     return Celestial(SUN_SUN,        2.0,    0.0, 0.0, FX_SUN);
        case DIM_MARS:      return Celestial(SUN_SUN,        0.7,    0.0, 0.0, FX_SUN);
        case DIM_STORAGE:   return Celestial(HIDDEN,         1.0,    0.0, 0.0, FX_NONE);
        default:            return Celestial(SUN_SUN,        1.0,    0.0, 0.0, FX_SUN);
    }
}

Celestial getMoon(int dimension) {
    switch (dimension) {
        case DIM_ASTEROIDS: return Celestial(MOON_SUN,   0.5,    0.0,   0.0, FX_SUN);
        case DIM_MOON:      return Celestial(MOON_EARTH, 0.5,  -15.0, 180.0, FX_NONE);
        case DIM_EUROPA:    return Celestial(MOON_SUN, EUROPA_SUN_SCALE, EUROPA_SUN_OFFSET, 0.0, FX_SUN);
        case DIM_SPACE:     return Celestial(REAL_PLANETS, 1.0, 0.0, 0.0, FX_NONE);
        case DIM_JUPITER:
        case DIM_VENUS:
        case DIM_MARS:
        case DIM_STORAGE:   return Celestial(HIDDEN,     1.0,    0.0,   0.0, FX_NONE);
        default:            return Celestial(MOON_MOON,  1.0,    0.0,   0.0, FX_NONE);
    }
}
