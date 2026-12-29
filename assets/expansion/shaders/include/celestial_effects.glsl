#define FX_NONE       0
#define FX_SUN        1
#define FX_BLACK_HOLE 2
#define FX_JUPITER    3 // drawn by jupiterColor() in europa_eclipse.glsl

// GameTime runs from 0 to 1 in 24000 ticks. Only whole cycles are used, so the loop has no visible jump.
#define TAU 6.28318530718

// slow pulse in the glow around the sun, the bright square itself stays still
float sunEffect(vec2 p, vec3 color, float time) {
    float t = time * TAU * 120.0; // one cycle in 10 seconds
    float pulse = sin(length(p) * 6.0 - t);
    float rays = cos(atan(p.y, p.x) * 4.0) * sin(t * 2.0);
    float glow = 1.0 - smoothstep(0.35, 0.6, max(color.r, max(color.g, color.b)));
    return 1.0 + glow * (0.2 * pulse + 0.1 * rays);
}

// bright waves that circle around the black hole and run along its disk
float blackHoleEffect(vec2 p, float time) {
    float t = time * TAU * 200.0; // one cycle in 6 seconds
    vec2 disk = normalize(vec2(55.0, -47.0)); // direction of the bright streak in the texture
    float along = dot(p, disk);
    float across = dot(p, vec2(-disk.y, disk.x));
    float ring = sin(atan(p.y, p.x) * 2.0 - t);
    float streak = sin(along * 9.0 - t);
    return 0.9 + 0.15 * mix(streak, ring, smoothstep(0.06, 0.16, abs(across)));
}

float celestialEffect(int effect, vec2 p, vec3 color, float time) {
    if (effect == FX_SUN) return sunEffect(p, color, time);
    if (effect == FX_BLACK_HOLE) return blackHoleEffect(p, time);
    return 1.0;
}
