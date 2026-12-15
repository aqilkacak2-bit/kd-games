/// obj_room_barrier - Draw: the door art (spr_door, 30x63), standing on the tunnel floor;
/// while it opens only its bottom part shows, rising into the roof
var _sw = sprite_get_width(spr), _sh = sprite_get_height(spr);
var _bot = y + image_yscale;                          // the tunnel floor
var _rise = round(_sh * open_k * open_k * (3 - 2 * open_k));   // smooth ease
var _vis = _sh - _rise;
if (spr == spr_door_boss) kd_gate_draw(x + floor((image_xscale - _sw) / 2), _bot - _sh, open_k, c_white);   // the boss GATE splits open sideways
else if (_vis > 0) draw_sprite_part(spr, 0, 0, _rise, _sw, _vis, x + floor((image_xscale - _sw) / 2), _bot - _sh);   // (its top stays at the roof: the bottom edge rises)
