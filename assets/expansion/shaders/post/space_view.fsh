#version 330

// Draws what the sky shaders can't do in the space dimension and the pocket spaces, see include/view_message.glsl:
// - planets over the blocks and entities that are behind them
// - everything, if a shader pack replaces the sky

#moj_import <minecraft:globals.glsl>
#moj_import <minecraft:fog.glsl>
#moj_import <expansion:compare_float.glsl>
#moj_import <expansion:get_dimension.glsl>
#moj_import <expansion:space_sky.glsl>
#moj_import <expansion:planets.glsl>
#moj_import <expansion:view_message.glsl>
#moj_import <expansion:space_view.glsl>
#moj_import <expansion:pocket_space.glsl>

uniform sampler2D InSampler;
uniform sampler2D MainSampler;
uniform sampler2D MainDepthSampler;
uniform sampler2D PlanetsSampler;

in vec3 direction;
flat in float pixelAngle;
flat in vec2 depthScale;
flat in float nearest;
flat in int world;
flat in vec4 things[THINGS];

out vec4 fragColor;

void main() {
    fragColor = vec4(0.0);
    if (world == 0) return;

    ivec2 pixel = ivec2(gl_FragCoord.xy);
    float depth = texelFetch(MainDepthSampler, pixel, 0).r;
    float alpha = texelFetch(MainSampler, pixel, 0).a;
    vec3 dir = normalize(direction);

    if (world == WORLD_POCKET) {
        if (depth == 1.0 && !hasSignature(alpha)) fragColor = vec4(pocketSpaceSky(things, dir, GameTime), SPACE_ON_TOP);
        return;
    }

    if (depth < 1.0) {
        // blocks and entities: only draw a planet if it is closer
        float dist = length(direction) / (depthScale.x + depthScale.y * (1.0 - depth));
        if (dist < nearest) return;
        Hit hit = findBody(dir);
        if (hit.body < 0 || hit.dist > dist) return;
        vec3 color = colorOfHit(PlanetsSampler, ivec2(0), dir, hit, pixelAngle, GameTime);
        fragColor = vec4(color, isShaderPack(alpha) ? SPACE_ON_TOP : SPACE_ON_BLOCKS);
        return;
    }

    if (hasSignature(alpha)) return; // no shader pack, the sky shaders did their work
    fragColor = vec4(spaceView(PlanetsSampler, ivec2(0), dir, pixelAngle, GameTime), SPACE_ON_TOP);
}
