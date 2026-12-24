#version 330

// planets over the blocks that are behind them, see post/space_view

uniform sampler2D SpaceSampler;

out vec4 fragColor;

void main() {
    vec4 space = texelFetch(SpaceSampler, ivec2(gl_FragCoord.xy), 0);
    if (abs(space.a - 0.5) > 0.1) discard;
    fragColor = vec4(space.rgb, 1.0);
}
