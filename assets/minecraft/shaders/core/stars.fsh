#version 330
#moj_import <minecraft:dynamictransforms.glsl>
#moj_import <minecraft:globals.glsl>
#moj_import <minecraft:fog.glsl>
// expansion imports
#moj_import <expansion:compare_float.glsl>
#moj_import <expansion:get_dimension.glsl>
#moj_import <expansion:space_sky.glsl>
#moj_import <expansion:pocket_space.glsl>
#moj_import <expansion:view_message.glsl>
#moj_import <expansion:europa_eclipse.glsl>

in vec3 direction;
flat in int dimension;
flat in vec4 things[THINGS];

out vec4 fragColor;

void main() {
    if (dimension == DIM_OTHER) {
        fragColor = ColorModulator;
        return;
    }

    vec3 dir = normalize(direction);
    if (dimension == DIM_STORAGE) {
        fragColor = signSky(pocketSpaceSky(things, dir, GameTime) * ColorModulator.a);
        return;
    }

    // colors are added to the ones behind them, so without this the stars shine through the dark side of Jupiter
    if (dimension == DIM_EUROPA && isJupiter(getJupiterPixel(sunToJupiter(dir, europaSunAngle())))) discard;

    // the star brightness of the dimension, it goes down to 0 while it rains
    float brightness = ColorModulator.a;
    if (dimension == DIM_VENUS) brightness = min(brightness / 0.3, 1.0); // Venus has a star brightness of 0.3

    fragColor = vec4(expansionSky(dimension, dir, GameTime) * brightness, 1.0);
}
