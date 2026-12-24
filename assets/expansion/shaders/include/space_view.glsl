// Everything you see around you in the space dimension.
// needs minecraft:globals.glsl, expansion:space_sky.glsl and expansion:planets.glsl

// Colors of the space sky are written with this alpha, which is invisible. It tells the post effect that draws space for
// shader packs (post/space_view) that the normal sky shaders still work, so it has nothing to do.
const float SKY_SIGNATURE = 250.0 / 255.0;

vec4 signSky(vec3 color) {
    return vec4(color / SKY_SIGNATURE, SKY_SIGNATURE); // the game multiplies the color with the alpha
}

// true for the signature, also with something half transparent in front of it
bool hasSignature(float alpha) {
    return alpha > 249.5 / 255.0 && alpha < 254.5 / 255.0;
}

// Without a shader pack everything in front of the sky is drawn with an alpha close to 1. With a shader pack the game doesn't
// draw the blocks itself, so the image it has is still empty there.
bool isShaderPack(float alpha) {
    return alpha < 0.5;
}

// The post effect uses the alpha to say where a pixel has to go: over the finished picture, which is the only thing that works
// with a shader pack, or only over the blocks, so the hand and particles stay in front of it
const float SPACE_ON_TOP = 1.0;
const float SPACE_ON_BLOCKS = 0.5;

// stars, nebulas and the glow of the sun and planets
vec3 spaceBackground(vec3 dir, float time) {
    vec3 sun = seenFrom(PLACE[BODY_SUN]);
    float dist = length(sun);
    vec3 sky = worldToSky(dir);
    vec3 color = spaceSky(sky, worldToSky(sun / dist), max(0.55, HALF_SIZE[BODY_SUN] * 2.2 / dist), time);
    return color + glowAround(dir, skyToWorld(pixelate(sky)));
}

// image is the texture with the planets, origin its top left pixel in there, pixelAngle the size of a pixel on the screen in radians
vec3 spaceView(sampler2D image, ivec2 origin, vec3 dir, float pixelAngle, float time) {
    Hit hit = findBody(dir);
    if (hit.body < 0) return min(spaceBackground(dir, time), 1.0);
    return bodyColor(image, origin, dir, hit, pixelAngle);
}
