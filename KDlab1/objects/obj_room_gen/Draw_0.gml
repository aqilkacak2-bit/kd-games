/// obj_room_gen - Draw: ladders (obj_ladder itself is an invisible zone) and torches

// ---------- ladders (cyan in the Dark Future tileset) ----------
var _rail = neon ? make_colour_rgb(30, 110, 130) : make_colour_rgb(36, 150, 72);
var _rung = neon ? make_colour_rgb(90, 220, 230) : make_colour_rgb(64, 226, 110);
for (var i = 0; i < array_length(ladders); i++)
{
    var _l = ladders[i];
    var _x = _l[0], _top = _l[1], _bot = _l[2];
    draw_set_colour(_rail);
    draw_rectangle(_x - 6, _top, _x - 5, _bot - 1, false);
    draw_rectangle(_x + 4, _top, _x + 5, _bot - 1, false);
    draw_set_colour(_rung);
    for (var _y = _top + 4; _y < _bot; _y += 6) draw_rectangle(_x - 4, _y, _x + 3, _y, false);
}

// ---------- the door you came in through (spr_door, origin bottom-centre), behind you at the start ----------
// (the doors are real now: obj_room_door, one per room next to this one)

// ---------- hanging vines (scr_kd_vines): behind the player, in front of the tiles ----------
kd_vines_draw(vines);

// ---------- Dark Future: ceiling spotlight fittings (the light itself is an obj_light) ----------
for (var i = 0; i < array_length(spots); i++)
{
    var _sp = spots[i];
    draw_set_colour(make_colour_rgb(22, 30, 54));
    draw_rectangle(_sp[0] - 5, _sp[1] - 4, _sp[0] + 4, _sp[1] + 1, false);
    draw_set_colour(_sp[2]);
    draw_rectangle(_sp[0] - 3, _sp[1] + 1, _sp[0] + 2, _sp[1] + 2, false);
}
draw_set_colour(c_white);

// ---------- Dark Future: pink grass tufts + orb lamps with a pulsing glow ----------
kd_grass_draw(grass);   // they bend when you walk through them (scr_kd_vines)
for (var i = 0; i < array_length(orbs); i++)
{
    var _ob = orbs[i];
    var _pl = (0.75 + 0.25 * sin((t + _ob[2]) * 0.05)) * _ob[5];     // (no glow until it's lit)
    gpu_set_blendmode(bm_add);
    draw_set_alpha(0.12 * _pl);
    draw_set_colour(make_colour_rgb(190, 70, 240));
    draw_circle(_ob[0], _ob[1] - 22, 40 * _pl, false);
    draw_set_alpha(0.2 * _pl);
    draw_circle(_ob[0], _ob[1] - 22, 16, false);
    draw_set_alpha(1);
    gpu_set_blendmode(bm_normal);
    draw_sprite_ext(spr_df_orb, 0, _ob[0], _ob[1], 1, 1, 0, merge_colour(make_colour_rgb(70, 60, 90), c_white, _ob[5]), 1);   // dim grey-purple when dark
}
draw_set_colour(c_white);

// ---------- torches: iron bracket, flickering flame, warm additive glow ----------
var _iron  = make_colour_rgb(40, 34, 30);
var _wood  = make_colour_rgb(92, 60, 36);
var _hot   = make_colour_rgb(255, 230, 140);
var _flame = make_colour_rgb(255, 150, 40);
var _glowc = make_colour_rgb(255, 120, 40);
if (neon)          // Dark Future: pink neon lamps on a dark bracket
{
    _iron  = make_colour_rgb(22, 30, 54);
    _wood  = make_colour_rgb(40, 58, 96);
    _hot   = make_colour_rgb(255, 220, 255);
    _flame = make_colour_rgb(230, 90, 220);
    _glowc = make_colour_rgb(200, 70, 230);
}
for (var i = 0; i < array_length(torches); i++)
{
    var _tr = torches[i];
    var _x = _tr[0], _y = _tr[1], _ph = _tr[2];
    var _fl = 0.8 + 0.2 * sin((t + _ph) * 0.21) + random(0.12);      // flicker
    // bracket + handle
    draw_set_colour(_iron);
    draw_rectangle(_x - 3, _y + 6, _x + 2, _y + 7, false);
    draw_set_colour(_wood);
    draw_rectangle(_x - 1, _y, _x, _y + 9, false);
    // flame
    var _fh = round(5 + 2 * _fl);
    draw_set_colour(_flame);
    draw_rectangle(_x - 2, _y - _fh + 2, _x + 1, _y, false);
    draw_set_colour(_hot);
    draw_rectangle(_x - 1, _y - _fh, _x, _y - 1, false);
    // glow on the wall
    gpu_set_blendmode(bm_add);
    draw_set_alpha(0.10 * _fl);
    draw_set_colour(_glowc);
    draw_circle(_x, _y - 3, 34 * _fl, false);
    draw_set_alpha(0.16 * _fl);
    draw_circle(_x, _y - 3, 16 * _fl, false);
    draw_set_alpha(1);
    gpu_set_blendmode(bm_normal);
}
draw_set_colour(c_white);

// ---------- spawn WARNINGS: where a robot is about to appear (1.5 s, KD_SPAWN_WARN). A pink RECTANGLE the size of
//            the robot: its outline blinks faster and faster, it fills up from the bottom as the time runs out,
//            corner brackets close in on it, and a "!" sits on top. Then the robot pops out there (obj_room_gen Step) ----------
kd_spawn_warn_draw(spawn_warn);   // (scr_kd_spawnwarn)
draw_set_alpha(1);
draw_set_colour(c_white);
