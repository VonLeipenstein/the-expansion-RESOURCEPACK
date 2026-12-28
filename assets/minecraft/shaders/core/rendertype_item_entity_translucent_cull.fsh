#version 330

#moj_import <minecraft:fog.glsl>
#moj_import <minecraft:dynamictransforms.glsl>

uniform sampler2D Sampler0;

in float sphericalVertexDistance;
in float cylindricalVertexDistance;
in vec4 vertexColor;
in vec4 lightColor;
in vec2 texCoord0;
in vec2 texCoord1;

out vec4 fragColor;

// Textures of visual effects have this color, see tools/make_vfx.py in the datapack
const vec3 LIGHT_MARK = vec3(255.0, 254.0, 253.0) / 255.0;

void main() {
    vec4 texel = texture(Sampler0, texCoord0);

    // Light has no shadow and does not take the color of the fog. It gets weaker in fog, like the lightning of the game
    if (all(lessThan(abs(texel.rgb - LIGHT_MARK), vec3(0.001)))) {
        float fog = total_fog_value(sphericalVertexDistance, cylindricalVertexDistance, FogEnvironmentalStart, FogEnvironmentalEnd, FogRenderDistanceStart, FogRenderDistanceEnd);
        fragColor = texel * lightColor * ColorModulator * vec4(1.0, 1.0, 1.0, 1.0 - fog * fog);
        return;
    }

    // the rest is vanilla
    vec4 color = texel * vertexColor * ColorModulator;
    if (color.a < 0.1) {
        discard;
    }
    fragColor = apply_fog(color, sphericalVertexDistance, cylindricalVertexDistance, FogEnvironmentalStart, FogEnvironmentalEnd, FogRenderDistanceStart, FogRenderDistanceEnd, FogColor);
}
