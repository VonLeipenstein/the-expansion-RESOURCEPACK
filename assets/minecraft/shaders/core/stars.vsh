#version 330
#moj_import <minecraft:dynamictransforms.glsl>
#moj_import <minecraft:projection.glsl>
#moj_import <minecraft:fog.glsl>
#moj_import <minecraft:globals.glsl>
// expansion imports
#moj_import <expansion:compare_float.glsl>
#moj_import <expansion:get_dimension.glsl>
#moj_import <expansion:space_sky.glsl>
#moj_import <expansion:pocket_space.glsl>

in vec3 Position;

out vec3 direction;
flat out int dimension;
flat out vec4 things[THINGS]; // what floats around the pocket spaces

void main() {
    gl_Position = ProjMat * ModelViewMat * vec4(Position, 1.0);
    direction = Position;
    dimension = getDimension();
    for (int i = 0; i < THINGS; i++) things[i] = vec4(0.0);

    // The Expansion dimensions draw a full sky instead of single stars:
    // the first star is stretched over the whole screen, all others are moved out of view
    // The space dimension is drawn by core/position_tex, together with the planets.
    if (dimension != DIM_OTHER) {
        if (gl_VertexID > 3 || dimension == DIM_SPACE) {
            gl_Position = vec4(2.0, 2.0, 2.0, 1.0);
            return;
        }
        vec2 corner = vec2(gl_VertexID == 1 || gl_VertexID == 2 ? 1.0 : -1.0, gl_VertexID > 1 ? 1.0 : -1.0);
        gl_Position = vec4(corner, 0.0, 1.0);

        // direction the player looks at in this corner
        vec4 view = inverse(ProjMat) * vec4(corner, 1.0, 1.0);
        direction = transpose(mat3(ModelViewMat)) * (view.xyz / view.w);

        if (dimension == DIM_STORAGE) {
            direction = vec3(-direction.z, direction.y, direction.x); // the game turns the sky a quarter
            for (int i = 0; i < THINGS; i++) things[i] = thingAt(i, GameTime);
        }
    }
}
