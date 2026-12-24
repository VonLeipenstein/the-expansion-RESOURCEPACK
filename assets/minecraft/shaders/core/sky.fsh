#version 330

#moj_import <minecraft:fog.glsl>
#moj_import <minecraft:dynamictransforms.glsl>
// expansion imports
#moj_import <expansion:compare_float.glsl>
#moj_import <expansion:get_dimension.glsl>

in float sphericalVertexDistance;
in float cylindricalVertexDistance;

out vec4 fragColor;

void main() {
    // below y 63 the game covers the lower half of the sky with a black disc, that would hide the sky from core/stars
    int dimension = getDimension();
    if (dimension == DIM_SPACE || dimension == DIM_ASTEROIDS) discard;
    if (dimension == DIM_JUPITER && ColorModulator.rgb == vec3(0.0)) discard;

    fragColor = apply_fog(ColorModulator, sphericalVertexDistance, cylindricalVertexDistance, 0.0, FogSkyEnd, FogSkyEnd, FogSkyEnd, FogColor);
}
