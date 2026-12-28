// Shader packs (Iris) replace the shaders of the sky, the blocks and the entities, but not the one that draws the outline
// of glowing entities. The datapack keeps an invisible glowing item display close to players in space, its outline
// is turned into a few pixels in the corner of the screen that contain the view direction and how to read the depth of blocks.
// post/space_view reads them. It draws space over the sky of the shader pack, and planets over the blocks behind them.

// glow_color_override of the item display, see solar_system/shader_pack/summon.mcfunction in the datapack.
// The green part is the world: 1 for the space dimension, 2 for the pocket spaces.
const int WORLD_SPACE = 1;
const int WORLD_POCKET = 2;
const vec3 MARKER_COLOR = vec3(37.0, 0.0, 203.0) / 255.0;

const float MESSAGE_ALPHA = 128.0 / 255.0; // normal outlines have an alpha of 1
const int MESSAGE_PIXELS = 12;             // the marker color, three vectors with three numbers, and two numbers for the depth

vec3 worldToColor(int world) {
    return MARKER_COLOR + vec3(0.0, float(world) / 255.0, 0.0);
}
// 0 if it isn't the color of a marker
int colorToWorld(vec3 color) {
    int world = int(round(color.g * 255.0));
    bool isMarker = all(lessThan(abs(color.rb - MARKER_COLOR.rb), vec2(0.5 / 255.0)));
    return isMarker && (world == WORLD_SPACE || world == WORLD_POCKET) ? world : 0;
}

// numbers from -8 to 8 as a color with 24 bits
vec3 numberToColor(float number) {
    int bits = int(round(clamp(number / 16.0 + 0.5, 0.0, 1.0) * 16777215.0));
    return vec3(bits >> 16, (bits >> 8) & 255, bits & 255) / 255.0;
}
float colorToNumber(vec3 color) {
    ivec3 bits = ivec3(round(color * 255.0));
    return (float((bits.r << 16) | (bits.g << 8) | bits.b) / 16777215.0 - 0.5) * 16.0;
}

// Colors of the sky in space and the pocket spaces are written with this alpha, which is invisible. It tells the post effect that draws space for
// shader packs (post/space_view) that the normal sky shaders still work, so it has nothing to do.
const float SKY_SIGNATURE = 250.0 / 255.0;

vec4 signSky(vec3 color) {
    return vec4(color / SKY_SIGNATURE, SKY_SIGNATURE); // the game multiplies the color with the alpha
}

// true for the signature, also with something half transparent in front of it
bool hasSignature(float alpha) {
    return alpha > 249.5 / 255.0 && alpha < 254.5 / 255.0;
}
