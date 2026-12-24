#version 330

// minecraft:post/entity_sobel, but without the pixels of include/view_message.glsl

uniform sampler2D InSampler;

layout(std140) uniform SamplerInfo {
    vec2 OutSize;
    vec2 InSize;
};

in vec2 texCoord;

out vec4 fragColor;

vec4 read(vec2 coord) {
    vec4 color = texture(InSampler, coord);
    return color.a > 0.75 ? color : vec4(0.0);
}

void main() {
    vec2 oneTexel = 1.0 / InSize;

    vec4 center = read(texCoord);
    vec4 left = read(texCoord - vec2(oneTexel.x, 0.0));
    vec4 right = read(texCoord + vec2(oneTexel.x, 0.0));
    vec4 up = read(texCoord - vec2(0.0, oneTexel.y));
    vec4 down = read(texCoord + vec2(0.0, oneTexel.y));
    float total = clamp(abs(center.a - left.a) + abs(center.a - right.a) + abs(center.a - up.a) + abs(center.a - down.a), 0.0, 1.0);
    vec3 outColor = center.rgb * center.a + left.rgb * left.a + right.rgb * right.a + up.rgb * up.a + down.rgb * down.a;
    fragColor = vec4(outColor * 0.2, total);
}
