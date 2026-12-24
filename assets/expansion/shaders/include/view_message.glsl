// Shader packs (Iris) replace the shaders of the sky, the blocks and the entities, but not the one that draws the outline
// of glowing entities. The datapack keeps an invisible glowing item display close to players in space, its outline
// is turned into a few pixels in the corner of the screen that contain the view direction and how to read the depth of blocks.
// post/space_view reads them. It draws space over the sky of the shader pack, and planets over the blocks behind them.

// glow_color_override of the item display, see solar_system/shader_pack/summon.mcfunction in the datapack
const vec3 MARKER_COLOR = vec3(37.0, 1.0, 203.0) / 255.0;

const float MESSAGE_ALPHA = 128.0 / 255.0; // normal outlines have an alpha of 1
const int MESSAGE_PIXELS = 12;             // the marker color, three vectors with three numbers, and two numbers for the depth

bool isMarker(vec3 color) {
    return all(lessThan(abs(color - MARKER_COLOR), vec3(0.5 / 255.0)));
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
