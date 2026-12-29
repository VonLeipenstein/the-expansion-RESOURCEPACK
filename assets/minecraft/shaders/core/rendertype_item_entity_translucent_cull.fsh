#version 330

#moj_import <minecraft:fog.glsl>
#moj_import <minecraft:dynamictransforms.glsl>

uniform sampler2D Sampler0;

in float sphericalVertexDistance;
in float cylindricalVertexDistance;
in vec4 vertexColor;
in vec4 lightColor;
in vec3 lightPosition;
in vec2 texCoord0;
in vec2 texCoord1;

out vec4 fragColor;

// Textures of visual effects have this color, see tools/make_vfx.py in the datapack
const vec3 LIGHT_MARK = vec3(255.0, 254.0, 253.0) / 255.0;
// Glowing parts of an item have this color, see tools/make_railgun.py. The same light, but you still see it in your own hand,
// and it keeps a bit of shadow or it would look flat
const vec3 GLOW_MARK = vec3(255.0, 253.0, 254.0) / 255.0;

bool marked(vec4 texel, vec3 mark) {
    return all(lessThan(abs(texel.rgb - mark), vec3(0.001)));
}

void main() {
    vec4 texel = texture(Sampler0, texCoord0);

    // Light has no shadow and does not take the color of the fog. It gets weaker in fog, like the lightning of the game
    bool glow = marked(texel, GLOW_MARK);
    if (glow || marked(texel, LIGHT_MARK)) {
        float fog = total_fog_value(sphericalVertexDistance, cylindricalVertexDistance, FogEnvironmentalStart, FogEnvironmentalEnd, FogRenderDistanceStart, FogRenderDistanceEnd);
        // and it is not drawn right in front of the eyes, or an arc that hits a player would cover the whole screen
        float near = glow ? 1.0 : smoothstep(0.4, 2.0, length(lightPosition));
        vec4 light = glow ? mix(lightColor, vertexColor, 0.3) : lightColor;
        fragColor = texel * light * ColorModulator * vec4(1.0, 1.0, 1.0, near * (1.0 - fog * fog));
        // an empty pixel, like the middle of a ring, must not hide the light behind it
        if (fragColor.a < 0.004) {
            discard;
        }
        return;
    }

    // the rest is vanilla
    vec4 color = texel * vertexColor * ColorModulator;
    if (color.a < 0.1) {
        discard;
    }
    fragColor = apply_fog(color, sphericalVertexDistance, cylindricalVertexDistance, FogEnvironmentalStart, FogEnvironmentalEnd, FogRenderDistanceStart, FogRenderDistanceEnd, FogColor);
}
