#version 330

#moj_import <minecraft:dynamictransforms.glsl>
#moj_import <expansion:view_message.glsl>

uniform sampler2D Sampler0;

in vec4 vertexColor;
in vec2 texCoord0;
flat in int isMessage;
flat in mat3 view;
flat in vec2 depthScale;

out vec4 fragColor;

void main() {
    if (isMessage == 1) {
        int pixel = int(gl_FragCoord.x) - 1;
        float number = pixel < 9 ? view[clamp(pixel / 3, 0, 2)][max(pixel, 0) % 3] : depthScale[min(pixel - 9, 1)];
        fragColor = vec4(pixel < 0 ? MARKER_COLOR : numberToColor(number), MESSAGE_ALPHA);
        return;
    }

    vec4 color = texture(Sampler0, texCoord0);
    if (color.a == 0.0) {
        discard;
    }
    fragColor = vec4(ColorModulator.rgb * vertexColor.rgb, ColorModulator.a);
}
