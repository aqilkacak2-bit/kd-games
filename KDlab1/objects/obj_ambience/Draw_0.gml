/// obj_ambience - Draw: the floor glow, then the pixels
// flicker: a slow pulse plus a small random buzz, like a neon tube, and the odd quick dip
var _pulse = 0.55 + 0.15 * sin(t * 0.05) + random(0.08);
if (irandom(90) == 0) _pulse *= 0.4;

gpu_set_blendmode(bm_add);
var _c = merge_colour(c_black, glow_col, _pulse);
// bright at the floor, fading to nothing upwards (black adds nothing in additive mode)
draw_rectangle_colour(0, floor_y - glow_h, room_width, floor_y, c_black, c_black, _c, _c, false);
draw_rectangle_colour(0, floor_y - 2, room_width, floor_y, _c, _c, _c, _c, false);       // a thin bright line on the floor

// single pixels, on whole world pixels; dimmer the higher they float
for (var _i = 0; _i < array_length(motes); _i++)
{
    var _m = motes[_i];
    if (!_m.on) continue;
    var _px = floor(_m.x + sin(_m.ph) * 2);
    var _py = floor(_m.y);
    var _k  = clamp(1 - (floor_y - _m.y) / 110, 0.25, 1) * min(1, _m.life / 30);
    var _mc = merge_colour(c_black, _m.white ? c_white : glow_col, _k);
    draw_rectangle_colour(_px, _py, _px + 0.99, _py + 0.99, _mc, _mc, _mc, _mc, false);
}
gpu_set_blendmode(bm_normal);
