// Everything you see around you in the space dimension.
// needs minecraft:globals.glsl, expansion:view_message.glsl, expansion:space_sky.glsl and expansion:planets.glsl

// Without a shader pack everything in front of the sky is drawn with an alpha close to 1. With a shader pack the game doesn't
// draw the blocks itself, so the image it has is still empty there.
bool isShaderPack(float alpha) {
    return alpha < 0.5;
}

// The post effect uses the alpha to say where a pixel has to go: over the finished picture, which is the only thing that works
// with a shader pack, or only over the blocks, so the hand and particles stay in front of it
const float SPACE_ON_TOP = 1.0;
const float SPACE_ON_BLOCKS = 0.5;

// The color of a hit, or of the sky if nothing was hit, with the glow of the sun and the air of closer planets in front of it.
// image is the texture with the planets, origin its top left pixel in there, pixelAngle the size of a pixel on the screen in radians
vec3 colorOfHit(sampler2D image, ivec2 origin, vec3 dir, Hit hit, float pixelAngle, float time) {
    vec3 glow = glowAround(dir, hit);
    float visible = 1.0 - 1.6 * max(glow.r, glow.b); // nothing shines through the bright parts
    if (visible <= 0.0) return min(glow, 1.0);
    vec3 color = hit.body < 0 ? spaceSky(worldToSky(dir), time) : bodyColor(image, origin, dir, hit, pixelAngle);
    return min(color * visible + glow, 1.0);
}

vec3 spaceView(sampler2D image, ivec2 origin, vec3 dir, float pixelAngle, float time) {
    return colorOfHit(image, origin, dir, findBody(dir), pixelAngle, time);
}
