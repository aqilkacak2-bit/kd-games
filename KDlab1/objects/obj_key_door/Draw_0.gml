/// obj_key_door - Draw: the door art (spr_door); the SEALED tag says it needs a key
var _w = image_xscale, _h = image_yscale;
var _x1 = x, _y1 = y, _x2 = x + _w - 1, _y2 = y + _h - 1;
// the door art (spr_door, 30x63): only its bottom part shows while it rises into the roof
var _sh = sprite_get_height(spr_door), _sw = sprite_get_width(spr_door);
var _vis = min(_sh, _h);
draw_sprite_part(spr_door, 0, 0, _sh - _vis, _sw, _vis, x + floor((_w - _sw) / 2), _y2 + 1 - _vis);
draw_set_colour(c_white);
