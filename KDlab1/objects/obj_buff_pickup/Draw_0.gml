/// obj_buff_pickup - Draw: the buff icon floating over the ground, white outline + glow, gentle bob and squash
var _bob = sin(t / 12) * 2;
var _cx = x, _cy = y - 9 + _bob;
var _s = 0.6;                                                      // small in the world (the HUD icon is the big one)
gpu_set_blendmode(bm_add);
draw_set_alpha(0.25 + 0.1 * sin(t / 8));
draw_circle_colour(_cx, _cy, 10, make_colour_rgb(120, 255, 140), c_black, false);
draw_set_alpha(1);
gpu_set_blendmode(bm_normal);
var _xs = _s * (2 - sq), _ys = _s * sq;
draw_sprite_ext(spr_buff_icons, bid, _cx, _cy, _xs, _ys, 0, c_white, 1);