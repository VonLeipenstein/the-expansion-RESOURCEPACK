#version 330
#moj_import <minecraft:dynamictransforms.glsl>
#moj_import <minecraft:projection.glsl>
#moj_import <minecraft:fog.glsl>
#moj_import <minecraft:globals.glsl>
// expansion imports
#moj_import <expansion:compare_float.glsl>
#moj_import <expansion:get_dimension.glsl>
#moj_import <expansion:celestial_effects.glsl>
#moj_import <expansion:europa_eclipse.glsl>
#moj_import <expansion:celestials.glsl>
#moj_import <expansion:planets.glsl>

in vec3 Position;
in vec2 UV0;

uniform sampler2D Sampler0;

out vec2 texCoord0;
out vec2 framePos;            // position inside the frame in pixels
flat out ivec2 frameOrigin;   // top left pixel of the frame in the atlas
flat out int frameSize;       // width and height of the frame, 0 for everything that isn't a sun or moon
flat out int effect;
out vec3 direction;           // direction in the world for the space dimension, on Europa the one from sunToJupiter()
flat out int drawsSpace;      // 1 for the quad that draws the sun and planets of the space dimension
flat out int behindJupiter;   // 1 for the sun of Europa

// visual/moon_angle in dimension_type/space.json of the datapack. Shader packs draw the texture of the moon,
// so it is below the player there.
const float SPACE_MOON_ANGLE = 180.0;

// vanilla draws both as a flat square at a distance of 100, with these sizes from center to edge
const float SUN_SIZE = 30.0;
const float MOON_SIZE = 20.0;

// the top left pixel of the textures is a marker, other packs without it keep the vanilla behaviour
const float SUN_MARKER = 1.0;
const float MOON_MARKER = 3.0;

bool hasMarker(ivec2 pixel, float marker) {
    return all(lessThan(abs(texelFetch(Sampler0, pixel, 0).rgb * 255.0 - marker), vec3(0.5)));
}

vec2 rotate(vec2 v, float degrees) {
    float s = sin(radians(degrees));
    float c = cos(radians(degrees));
    return vec2(v.x * c + v.y * s, v.y * c - v.x * s);
}

mat3 rotateX(float degrees) {
    float s = sin(radians(degrees));
    float c = cos(radians(degrees));
    return mat3(1.0, 0.0, 0.0, 0.0, c, s, 0.0, -s, c);
}

// The game puts the biggest texture in the top left corner of the atlas, with a small border.
// The last pixel of the art is a marker to be sure.
ivec2 findArt() {
    for (int border = 0; border <= 32; border++) {
        ivec4 last = ivec4(round(texelFetch(Sampler0, ivec2(border) + ART_IMAGE - 1, 0) * 255.0));
        if (last == ivec4(7, 11, 13, 255)) return ivec2(border);
    }
    return ivec2(-1);
}

void main() {
    gl_Position = ProjMat * ModelViewMat * vec4(Position, 1.0);
    texCoord0 = UV0;
    framePos = vec2(0.0);
    frameOrigin = ivec2(0);
    frameSize = 0;
    effect = FX_NONE;
    direction = vec3(0.0);
    drawsSpace = 0;
    behindJupiter = 0;

    // the sun and moon are told apart by the scale the game gives them
    float size = length(ModelViewMat[0].xyz);
    bool isSun = approxEquals(size, SUN_SIZE, 0.5);
    bool isMoon = approxEquals(size, MOON_SIZE, 0.5);
    if (!isSun && !isMoon) return;

    // corner of the texture this vertex belongs to, the game draws the moon turned by 180 degrees
    vec2 corner = Position.xz * 0.5 + 0.5;
    if (isMoon) corner = 1.0 - corner;

    int pixels = isSun ? 64 : 32;
    vec2 atlasPos = UV0 * vec2(textureSize(Sampler0, 0));
    ivec2 origin = ivec2(round(atlasPos - corner * vec2(pixels, pixels * 4)));
    if (!hasMarker(origin, isSun ? SUN_MARKER : MOON_MARKER)) return;

    int dimension = getDimension();
    Celestial body = isSun ? getSun(dimension) : getMoon(dimension);
    if (body.frame == REAL_PLANETS) {
        // stretch the moon over the whole screen, the fragment shader draws all of space on it
        gl_Position = vec4(Position.xz, 0.0, 1.0);
        vec4 view = inverse(ProjMat) * vec4(Position.xz, 1.0, 1.0);
        mat3 turn = mat3(normalize(ModelViewMat[0].xyz), normalize(ModelViewMat[1].xyz), normalize(ModelViewMat[2].xyz));
        direction = skyToWorld(rotateX(SPACE_MOON_ANGLE) * (transpose(turn) * (view.xyz / view.w)));
        frameOrigin = findArt();
        drawsSpace = 1;
        if (frameOrigin.x < 0) gl_Position = vec4(2.0, 2.0, 2.0, 1.0);
        return;
    }
    if (body.frame < 0) {
        gl_Position = vec4(2.0, 2.0, 2.0, 1.0); // all corners on one point outside of the screen
        return;
    }

    framePos = corner * float(pixels);
    frameOrigin = origin + ivec2(0, body.frame * pixels);
    frameSize = pixels;
    effect = body.fx;

    // Slide it over the flat plane the game draws it on. That keeps the edges level with the horizon,
    // turning it towards the player makes big bodies like Jupiter look tilted.
    vec3 pos = Position;
    if (effect == FX_JUPITER) {
        pos.xz *= JUPITER_HALO;
        framePos = (framePos - 32.0) * JUPITER_HALO + 32.0;
    }
    pos.xz = rotate(pos.xz, body.roll) * body.scale;
    pos.x += body.offset / size;
    if (isMoon && dimension == DIM_EUROPA) {
        behindJupiter = 1;
        direction = sunToJupiter(vec3(pos.x * size, 100.0, pos.z * size), europaSunAngle());
    }
    gl_Position = ProjMat * ModelViewMat * vec4(pos, 1.0);
}
