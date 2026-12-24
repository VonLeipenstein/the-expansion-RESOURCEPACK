#version 330
#moj_import <minecraft:dynamictransforms.glsl>
#moj_import <minecraft:globals.glsl>
#moj_import <minecraft:fog.glsl>
// expansion imports
#moj_import <expansion:compare_float.glsl>
#moj_import <expansion:get_dimension.glsl>
#moj_import <expansion:space_sky.glsl>

in vec3 direction;
flat in int dimension;

out vec4 fragColor;

void main() {
    if (dimension == DIM_OTHER) {
        fragColor = ColorModulator;
        return;
    }

    vec3 dir = normalize(direction);
    // the star brightness of the dimension, it goes down to 0 while it rains
    float brightness = ColorModulator.a;
    if (dimension == DIM_VENUS) brightness = min(brightness / 0.3, 1.0); // Venus has a star brightness of 0.3

    fragColor = vec4(expansionSky(dimension, dir, GameTime) * brightness, 1.0);
}
