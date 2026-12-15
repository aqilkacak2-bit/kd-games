/// obj_crate - Draw: its damage picture; shakes and flashes white when hit
var _jx = (hit_flash > 0) ? irandom_range(-1, 1) : 0;
draw_sprite_ext(sprite_index, stage, x + _jx, y, 1, 1, 0, c_white, 1);
if (hit_flash > 0)
{
    gpu_set_fog(true, c_white, 0, 1);
    draw_sprite_ext(sprite_index, stage, x + _jx, y, 1, 1, 0, c_white, 0.7);
    gpu_set_fog(false, c_white, 0, 0);
}
