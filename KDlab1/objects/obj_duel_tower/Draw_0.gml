/// obj_duel_tower - Draw: ladders, floor numbers and the flag
var _rail = make_colour_rgb(30, 110, 130), _rung = make_colour_rgb(90, 220, 230);
for (var i = 0; i < array_length(ladders); i++)
{
    var _l = ladders[i];
    draw_set_colour(_rail);
    draw_rectangle(_l[0] - 6, _l[1], _l[0] - 5, _l[2] - 1, false);
    draw_rectangle(_l[0] + 4, _l[1], _l[0] + 5, _l[2] - 1, false);
    draw_set_colour(_rung);
    for (var _y = _l[1] + 4; _y < _l[2]; _y += 6) draw_rectangle(_l[0] - 4, _y, _l[0] + 3, _y, false);
}
kd_vines_draw(vines);
kd_grass_draw(grass);
kd_spawn_warn_draw(spawn_warn);
// floor numbers on the back wall
draw_set_font(KD_FONT_TEXT);
draw_set_halign(fa_center); draw_set_valign(fa_middle);
for (var k = 1; k <= KD_TOWER_TIERS; k++)
{
    var _fy = (KD_TOWER_FLOOR0 - k * KD_TOWER_STEP) * cell;
    draw_set_alpha(0.35);
    draw_set_colour(make_colour_rgb(90, 220, 230));
    draw_text_transformed(room_width / 2, _fy - 70, (k == KD_TOWER_TIERS) ? "FLAG" : "FLOOR " + string(k), 0.5, 0.5, 0);
}
draw_set_alpha(1);
draw_set_halign(fa_left); draw_set_valign(fa_top);
// the flag: pole + a waving red banner + a soft glow
var _fx = flag_x, _fy2 = flag_y;
kd_glow_dot(_fx + 6, _fy2 - 30, 40, make_colour_rgb(255, 90, 120), 0.25 + 0.08 * sin(t / 10));
draw_set_colour(make_colour_rgb(200, 204, 220));
draw_rectangle(_fx - 1, _fy2 - 46, _fx, _fy2 - 1, false);
draw_set_colour(make_colour_rgb(255, 214, 60));
draw_rectangle(_fx - 2, _fy2 - 48, _fx + 1, _fy2 - 46, false);
for (var _i = 0; _i < 16; _i++)
{
    var _wy = sin(t / 6 + _i * 0.5) * 2;
    draw_set_colour((_i mod 4 < 2) ? make_colour_rgb(255, 80, 110) : make_colour_rgb(230, 60, 90));
    draw_rectangle(_fx + 1 + _i, _fy2 - 45 + _wy, _fx + 1 + _i, _fy2 - 33 + _wy - _i * 0.25, false);
}
draw_set_colour(c_white);
