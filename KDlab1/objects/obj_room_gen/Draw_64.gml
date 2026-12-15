/// obj_room_gen - Draw GUI: (dungeon rooms) a heavy dark vignette round the edges, then the room info + goal
if (!neon)
{
    var _vk = 260, _va = 0.88;                              // how far in the shadow reaches, and how dark the edge is
    draw_primitive_begin(pr_trianglelist);
    // left, right, top, bottom: dark at the screen edge, clear toward the middle
    draw_vertex_colour(0, 0, c_black, _va);       draw_vertex_colour(_vk, 0, c_black, 0);       draw_vertex_colour(0, 720, c_black, _va);
    draw_vertex_colour(_vk, 0, c_black, 0);       draw_vertex_colour(_vk, 720, c_black, 0);     draw_vertex_colour(0, 720, c_black, _va);
    draw_vertex_colour(1280, 0, c_black, _va);    draw_vertex_colour(1280 - _vk, 0, c_black, 0); draw_vertex_colour(1280, 720, c_black, _va);
    draw_vertex_colour(1280 - _vk, 0, c_black, 0); draw_vertex_colour(1280 - _vk, 720, c_black, 0); draw_vertex_colour(1280, 720, c_black, _va);
    draw_vertex_colour(0, 0, c_black, _va * 0.8); draw_vertex_colour(1280, 0, c_black, _va * 0.8); draw_vertex_colour(0, 160, c_black, 0);
    draw_vertex_colour(1280, 0, c_black, _va * 0.8); draw_vertex_colour(1280, 160, c_black, 0); draw_vertex_colour(0, 160, c_black, 0);
    draw_vertex_colour(0, 720, c_black, _va * 0.6); draw_vertex_colour(1280, 720, c_black, _va * 0.6); draw_vertex_colour(0, 600, c_black, 0);
    draw_vertex_colour(1280, 720, c_black, _va * 0.6); draw_vertex_colour(1280, 600, c_black, 0); draw_vertex_colour(0, 600, c_black, 0);
    draw_primitive_end();
}
draw_set_font(KD_FONT_TEXT);
draw_set_halign(fa_left);
draw_set_valign(fa_bottom);
// the test info line, bottom left - kept clear of the weapon bar (which starts about x 400); on phones it isn't shown
// (it only lists PC keys - phones have them in the touch MENU's TEST row)
if (!kd_touch_on())
{
    var _txt = "ROOM " + string(global.kd_gen_rooms) + "   seed " + string(seed) + (boss_room ? "   BOSS ROOM" : "") + "   F5 new room   F9 lobby   B boss";
    var _ts = kd_fit_scale(_txt, 0.8, 360);
    draw_set_colour(c_black);
    draw_text_transformed(18, 702, _txt, _ts, _ts, 0);
    draw_set_colour(make_colour_rgb(64, 226, 110));
    draw_text_transformed(16, 700, _txt, _ts, _ts, 0);
}
draw_set_colour(c_white);
draw_set_valign(fa_top);

// ---------- the goal (top centre) in the inventory's look: slate glass, a glowing line on top - PINK while there are
//            robots left, TEAL once the portal is open - white title, a glowing count and a thin glowing bar ----------
var _left = max(0, kill_goal - global.kd_gen_kills);
// phones: bigger text, so the box is laid out from the text's real height (title, bar, count each on their own row)
draw_set_font(KD_FONT_TEXT);
var _tch = kd_touch_on();
var _r1 = string_height("A") * kd_ts(0.72), _r2 = string_height("A") * kd_ts(0.58);
var _barY = _tch ? 8 + _r1 + 4 : 28, _subY = _tch ? _barY + 10 : 36;
var _gw = _tch ? 420 : 320, _gh = _tch ? max(54, _subY + _r2 + 6) : 54, _gx = 640 - _gw / 2, _gy = instance_exists(obj_robot_boss) ? 80 : 12;   // under the boss bar if it is here
var _acc = goal_done ? KD_INV_GREEN : KD_INV_YEL;
draw_set_alpha(0.9);
draw_set_colour(KD_INV_PANEL);
draw_rectangle(_gx, _gy, _gx + _gw, _gy + _gh, false);
draw_set_alpha(1);
kd_glow_line(_gx, _gy, _gx + _gw, _acc);
kd_glow_dot(_gx + 26, _gy + _gh / 2, 22, _acc, 0.3);
kd_hud_icon(spr_walker_bot, 0, _gx + 26, _gy + _gh / 2, 28);                       // a robot icon
draw_set_font(KD_FONT_TEXT);
draw_set_halign(fa_left);
draw_set_valign(fa_top);
if (goal_done)
{
    var _pulse = 0.75 + 0.25 * sin(t * 0.15);
    kd_glow_text(_gx + 52, _gy + 10, "PORTAL OPEN", merge_colour(KD_INV_GREEN, c_white, 0.3 * _pulse), 1, _pulse);
    draw_set_colour(KD_INV_FAINT);
    draw_text_transformed(_gx + 52, _gy + _subY - 4, (layout == "arena") ? "step into the portal for the next floor" : "find the portal for the next room", kd_ts(0.6), kd_ts(0.6), 0);
}
else if (layout == "arena")
{
    // the boss arena: no robot count - just the boss
    draw_set_colour(KD_INV_TITLE);
    draw_text_transformed(_gx + 52, _gy + 8, "DEFEAT TITAN STEEL", kd_ts(0.72), kd_ts(0.72), 0);
    draw_set_colour(KD_INV_FAINT);
    draw_text_transformed(_gx + 52, _gy + _subY - 4, "the doors are sealed - the portal appears when it falls", kd_ts(0.58), kd_ts(0.58), 0);
}
else
{
    draw_set_colour(KD_INV_TITLE);
    draw_text_transformed(_gx + 52, _gy + 8, "DESTROY THE ROBOTS", kd_ts(0.72), kd_ts(0.72), 0);   // (the box is wide enough for the title + the count on phones)
    draw_set_font(KD_FONT_NUM);
    draw_set_halign(fa_right);
    kd_glow_text(_gx + _gw - 12, _gy + 8, string(global.kd_gen_kills) + "/" + string(kill_goal), _acc, 0.6, 0.8);
    draw_set_halign(fa_left);
    draw_set_font(KD_FONT_TEXT);
    kd_inv_bar(_gx + 52, _gy + _barY, _gx + _gw - 12, global.kd_gen_kills / max(1, kill_goal), _acc);
    draw_set_colour(KD_INV_FAINT);
    draw_text_transformed(_gx + 52, _gy + _subY, string(_left) + " left", kd_ts(0.58), kd_ts(0.58), 0);
}
// ---------- keys you carry (next to the goal): the same glass, a yellow line when you have one ----------
if (global.kd_keys > 0 || instance_exists(obj_key_door))
{
    var _kx = _gx + _gw + 8, _has = (global.kd_keys > 0);
    var _kc = _has ? KD_DLG_YELLOW : KD_INV_FAINT;
    draw_set_alpha(0.9);
    draw_set_colour(KD_INV_PANEL);
    draw_rectangle(_kx, _gy, _kx + 90, _gy + _gh, false);
    draw_set_alpha(1);
    kd_glow_line(_kx, _gy, _kx + 90, _kc);
    if (_has) kd_glow_dot(_kx + 28, _gy + _gh / 2, 18, _kc, 0.3);
    kd_key_icon(_kx + 29, _gy + _gh / 2 + 1, 2, c_black);
    kd_key_icon(_kx + 28, _gy + _gh / 2, 2, _kc);
    draw_set_font(KD_FONT_NUM);
    draw_set_halign(fa_left);
    draw_set_valign(fa_top);
    kd_glow_text(_kx + 52, _gy + _gh / 2 - 8, "x" + string(global.kd_keys), _kc, 0.7, _has ? 0.8 : 0);
    draw_set_font(KD_FONT_TEXT);
}
draw_set_colour(c_white);

// ---------- spawn WARNINGS off screen: a pink arrow on the screen edge pointing at where a robot is coming ----------
kd_spawn_warn_gui(spawn_warn);    // (scr_kd_spawnwarn)

// the tag by a dark orb lamp you're standing next to
if (orb_tag_a > 0.02 && orb_tag_i < array_length(orbs))
    kd_tag_draw(orbs[orb_tag_i][0] + 18, orbs[orb_tag_i][1] - 26, "ORB LAMP", orb_tag_a, "E - light it up", true);
