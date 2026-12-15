/// obj_grapple_point - Draw: the grappling hook holder (spr_grapple_holder). Its origin is the inside of the
/// hook's curve = the exact point the grappling hook holds. Glows when in reach, brightest while hooked.
var _pulse = 0.5 + 0.5 * sin(t / 12);
var _k     = hooked ? 1 : lit;

// a white highlight outline, always on (like weapons on the ground); brighter when in reach / hooked
{
    gpu_set_fog(true, c_white, 0, 1);
    var _a = 0.55 + 0.25 * _pulse + 0.2 * _k;
    draw_sprite_ext(spr_grapple_holder, 0, x - 1, y, 1, 1, 0, c_white, _a);
    draw_sprite_ext(spr_grapple_holder, 0, x + 1, y, 1, 1, 0, c_white, _a);
    draw_sprite_ext(spr_grapple_holder, 0, x, y - 1, 1, 1, 0, c_white, _a);
    draw_sprite_ext(spr_grapple_holder, 0, x, y + 1, 1, 1, 0, c_white, _a);
    gpu_set_fog(false, c_white, 0, 0);
}
// drawn straight (no sway: rotating the pixel art left gray / black fringes on it)
draw_sprite_ext(spr_grapple_holder, 0, x, y, 1, 1, 0, c_white, 1);
