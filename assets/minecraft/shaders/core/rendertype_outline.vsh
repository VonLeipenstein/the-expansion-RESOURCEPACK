#version 330

#moj_import <minecraft:dynamictransforms.glsl>
#moj_import <minecraft:projection.glsl>
#moj_import <minecraft:globals.glsl>
#moj_import <expansion:view_message.glsl>

in vec3 Position;
in vec4 Color;
in vec2 UV0;

out vec4 vertexColor;
out vec2 texCoord0;
flat out int world; // of the message, 0 for a normal outline
flat out mat3 view; // direction in the middle of the screen, and the change to its right and top edge
flat out vec2 depthScale; // 1 / distance is x for a depth of 1, and y higher for a depth of 0. Scaled to fit in the message

vec3 viewDirection(mat4 toView, vec2 screen) {
    vec4 far = toView * vec4(screen, 1.0, 1.0);
    return transpose(mat3(ModelViewMat)) * (far.xyz / far.w);
}

void main() {
    gl_Position = ProjMat * ModelViewMat * vec4(Position, 1.0);

    vertexColor = Color;
    texCoord0 = UV0;
    world = colorToWorld(Color.rgb);
    view = mat3(0.0);
    depthScale = vec2(0.0);

    if (world != 0) {
        int id = gl_VertexID & 3;
        vec2 corner = vec2(id == 1 || id == 2 ? MESSAGE_PIXELS : 0, id > 1 ? 1 : 0);
        gl_Position = vec4(corner / ScreenSize * 2.0 - 1.0, 0.0, 1.0);

        mat4 toView = inverse(ProjMat);
        vec3 middle = viewDirection(toView, vec2(0.0));
        float size = length(middle);
        view = mat3(middle, viewDirection(toView, vec2(1.0, 0.0)) - middle, viewDirection(toView, vec2(0.0, 1.0)) - middle) / size;
        depthScale = vec2((toView[2].w + toView[3].w) * 1000.0, toView[2].w * -0.5);
    }
}
