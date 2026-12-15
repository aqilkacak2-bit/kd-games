/// obj_room_door - Draw: a PORTAL (spr_fx_wormhole; the boss gate on the way into the boss arena) with a little
/// arrow above it showing which way it leads. Locked: frozen + grey; open: it swirls, teal glow, the arrow bobs.
#macro KD_DOOR_PORTAL_SCALE 0.7
var _sx = (shake_t > 0) ? irandom_range(-1, 1) : 0;
var _col = locked ? make_colour_rgb(120, 120, 140) : c_white;
if (spr == spr_door_boss)
{
    // the BOSS GATE: shut while locked / sealed, then the halves slide apart (kd_gate_draw)
    var _go = !locked && !(needs_key && is_struct(global.kd_floor) && !kd_floor_link_open(global.kd_floor.cur, target));
    if (gate_k < 0) gate_k = _go ? 1 : 0;
    if (_go && gate_k == 0) kd_sfx(snd_door_metal, 0.02, 0.7);
    gate_k = _go ? min(1, gate_k + 1 / 36) : max(0, gate_k - 1 / 20);
    kd_gate_draw(x + _sx - sprite_get_xoffset(spr), y - sprite_get_yoffset(spr), gate_k, _col);
}
else
{
    // a PORTAL to the next room (spr_fx_wormhole, like the floor's exit portal but smaller):
    // locked = frozen, grey and dim with a red glow; open = it swirls with a teal glow
    var _sealed = locked || (needs_key && is_struct(global.kd_floor) && !kd_floor_link_open(global.kd_floor.cur, target));
    if (!_sealed) wh_f = (wh_f + sprite_get_speed(spr_fx_wormhole) / game_get_speed(gamespeed_fps)) mod sprite_get_number(spr_fx_wormhole);
    gpu_set_blendmode(bm_add);
    draw_set_alpha(0.16 * (0.75 + 0.25 * sin(t / 12)));
    draw_circle_colour(x, y - 24, 30, _sealed ? make_colour_rgb(160, 40, 50) : make_colour_rgb(78, 214, 200), c_black, false);
    draw_set_alpha(1);
    gpu_set_blendmode(bm_normal);
    draw_sprite_ext(spr_fx_wormhole, floor(wh_f), x + _sx, y, KD_DOOR_PORTAL_SCALE, KD_DOOR_PORTAL_SCALE, 0, _sealed ? make_colour_rgb(110, 110, 130) : c_white, _sealed ? 0.6 : 1);
}
var _top = (spr == spr_door_boss) ? y - sprite_get_height(spr) : y - round(52 * KD_DOOR_PORTAL_SCALE);
// the arrow: where this door goes (north = up, south = down, west / east = sideways)
var _ac = locked ? make_colour_rgb(120, 126, 146) : make_colour_rgb(78, 214, 200);
var _ax = x, _ay = _top - 10 + (locked ? 0 : round(sin(t / 10) * 1.5));
var _ang = 0;
switch (dir) { case "west": _ang = 180; break; case "north": _ang = 90; break; case "south": _ang = 270; break; }
var _tx = _ax + lengthdir_x(5, _ang), _ty = _ay + lengthdir_y(5, _ang);
var _lx = _ax + lengthdir_x(5, _ang + 130), _ly = _ay + lengthdir_y(5, _ang + 130);
var _rx = _ax + lengthdir_x(5, _ang - 130), _ry = _ay + lengthdir_y(5, _ang - 130);
draw_set_colour(c_black);
draw_triangle(_tx, _ty + 1, _lx, _ly + 1, _rx, _ry + 1, false);
draw_set_colour(_ac);
draw_triangle(_tx, _ty, _lx, _ly, _rx, _ry, false);
draw_set_colour(c_white);
