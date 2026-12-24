#version 330

// the outlines of glowing entities on top of space

uniform sampler2D InSampler;
uniform sampler2D SpaceSampler;

in vec2 texCoord;

out vec4 fragColor;

void main() {
    vec4 outline = texture(InSampler, texCoord);
    vec4 space = texture(SpaceSampler, texCoord);
    fragColor = space.a > 0.75 ? vec4(mix(space.rgb, outline.rgb, outline.a), 1.0) : outline;
}
