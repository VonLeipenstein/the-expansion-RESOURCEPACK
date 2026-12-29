#version 330
#moj_import <minecraft:dynamictransforms.glsl>
#moj_import <minecraft:globals.glsl>

#moj_import <expansion:celestial_effects.glsl>
#moj_import <minecraft:fog.glsl>
#moj_import <expansion:compare_float.glsl>
#moj_import <expansion:get_dimension.glsl>
#moj_import <expansion:space_sky.glsl>
#moj_import <expansion:planets.glsl>
#moj_import <expansion:view_message.glsl>
#moj_import <expansion:space_view.glsl>
#moj_import <expansion:europa_eclipse.glsl>

in vec2 texCoord0;
in vec2 framePos;
flat in ivec2 frameOrigin;
flat in int frameSize;
flat in int effect;
in vec3 direction;
flat in int drawsSpace;
flat in int behindJupiter;

uniform sampler2D Sampler0;

out vec4 fragColor;

void main() {
    vec4 color;

    if (drawsSpace == 1) {
        vec3 dir = normalize(direction);
        float pixelAngle = length(dFdy(direction)) / length(direction);
        fragColor = signSky(spaceView(Sampler0, frameOrigin, dir, pixelAngle, GameTime) * ColorModulator.a);
        return;
    }

    if (behindJupiter == 1 && isJupiter(getJupiterPixel(direction))) discard;

    if (effect == FX_JUPITER) {
        vec3 art = isJupiter(framePos) ? texelFetch(Sampler0, frameOrigin + ivec2(floor(framePos)), 0).rgb : vec3(0.0);
        fragColor = vec4(jupiterColor(framePos, art, europaSunAngle()), 1.0) * ColorModulator;
        return;
    }

    if (frameSize > 0) {
        // read the exact pixel, so neighbouring frames and textures can't bleed in
        ivec2 pixel = clamp(ivec2(floor(framePos)), ivec2(0), ivec2(frameSize - 1));
        color = texelFetch(Sampler0, frameOrigin + pixel, 0);

        // the effects work per pixel of the texture to stay in style
        vec2 fromCenter = (vec2(pixel) + 0.5) / float(frameSize) * 2.0 - 1.0;
        color.rgb *= celestialEffect(effect, fromCenter, color.rgb, GameTime);
    } else {
        color = texture(Sampler0, texCoord0);
    }

    if (color.a == 0.0) {
        discard;
    }
    fragColor = color * ColorModulator;
}
