#version 330

#moj_import <minecraft:globals.glsl>
#moj_import <expansion:view_message.glsl>
#moj_import <expansion:planets.glsl>
#moj_import <minecraft:fog.glsl>
#moj_import <expansion:compare_float.glsl>
#moj_import <expansion:get_dimension.glsl>
#moj_import <expansion:space_sky.glsl>
#moj_import <expansion:pocket_space.glsl>

uniform sampler2D InSampler;

out vec3 direction;
flat out float pixelAngle;
flat out vec2 depthScale; // 1 / distance is x for a depth of 1, and y higher for a depth of 0
flat out float nearest;   // blocks to the closest body, everything that is closer than this is in front of all of them
flat out int world;     // 0 if there is nothing to draw
flat out vec4 things[THINGS]; // what floats around the pocket spaces

float readNumber(int pixel) {
    return colorToNumber(texelFetch(InSampler, ivec2(pixel, 0), 0).rgb);
}
vec3 readVector(int pixel) {
    return vec3(readNumber(pixel), readNumber(pixel + 1), readNumber(pixel + 2));
}

float nearestBody() {
    float least = length(seenFrom(ASTEROIDS)) - ASTEROIDS_SIZE * 1.15;
    for (int i = 0; i < BODIES; i++) least = min(least, length(max(abs(seenFrom(PLACE[i])) - HALF_SIZE[i], 0.0)));
    return least;
}

void main() {
    vec2 corner = vec2((gl_VertexID << 1) & 2, gl_VertexID & 2) * 2.0 - 1.0;
    gl_Position = vec4(corner, 0.0, 1.0);

    // without a message there is nothing to draw, so skip the whole screen
    vec4 head = texelFetch(InSampler, ivec2(0), 0);
    world = abs(head.a - MESSAGE_ALPHA) < 0.01 ? colorToWorld(head.rgb) : 0;
    direction = vec3(0.0);
    pixelAngle = 0.0;
    depthScale = vec2(1.0);
    nearest = 0.0;
    for (int i = 0; i < THINGS; i++) things[i] = world == WORLD_POCKET ? thingAt(i, GameTime) : vec4(0.0);
    if (world == 0) return;

    vec3 up = readVector(7);
    direction = readVector(1) + corner.x * readVector(4) + corner.y * up;
    pixelAngle = length(up) * 2.0 / float(textureSize(InSampler, 0).y);
    depthScale = vec2(readNumber(10) / 1000.0, readNumber(11) * 4.0);
    nearest = nearestBody();
}
