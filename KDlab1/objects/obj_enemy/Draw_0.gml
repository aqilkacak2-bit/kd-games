/// obj_enemy - Draw: the character art with a neon outline (flyers are drones)
var _tm = kd_tumble_draw_begin(id);      // blast tumble: turn the whole drawing
var _st = (abs(hsp) > 0.1 && on_ground) ? "walk" : "idle";
var _fr = anim_t div 6;
var _cy = y - 14 * scale;

// glow
gpu_set_blendmode(bm_add);
draw_circle_colour(x, _cy, 18 * scale, merge_colour(c_black, neon, 0.3), c_black, false);
gpu_set_blendmode(bm_normal);

if (kind == "flyer")
{
    var _bob = sin(anim_t / 8) * 1.5;
    draw_set_colour(make_colour_rgb(30, 24, 50));
    draw_circle(x, _cy + _bob, 7, false);
    draw_set_colour(neon);
    draw_circle(x, _cy + _bob, 7, true);
    draw_line(x - 11, _cy + _bob - 6, x + 11, _cy + _bob - 6);               // rotor
    draw_line(x, _cy + _bob - 7, x, _cy + _bob - 6);
    draw_set_colour(c_white);
    draw_circle(x + facing * 2, _cy + _bob, 3, false);                        // eye
    draw_set_colour(make_colour_rgb(255, 50, 70));
    draw_circle(x + facing * 3, _cy + _bob, 1.5, false);
    if (hit_flash > 0) { draw_set_alpha(0.7); draw_set_colour(c_white); draw_circle(x, _cy + _bob, 7, false); draw_set_alpha(1); }
}
else if (kind == "copter")
{
    // the propeller robot (spr_copter_bot, 32x32, centred): bobs and leans into its flight. Drawn in two parts so
    // the PROPELLER (rows 2-5) spins: its width swings through cos(), flipping over, like a blade seen side-on.
    // FROZEN: the propeller stops dead, no bob or lean - it just drops (kd_enemy_ai) in its block of ice, tinted icy blue
    var _frz = (freeze > 0);
    var _bob = _frz ? 0 : sin(anim_t / 7) * 1.5;
    var _lean = _frz ? 0 : clamp(-hsp * 8, -14, 14);
    var _ccy = _cy + _bob;
    var _ca = dcos(_lean), _sa = dsin(_lean);
    var _spin = _frz ? 1 : cos(anim_t * 0.75);               // -1..1: the blade's apparent width (and which way round)
    if (abs(_spin) < 0.12) _spin = 0.12 * sign(_spin + 0.0001);   // never vanishes completely
    // draw one horizontal strip of the sprite, its top-left at offset (_ox, _oy) from the centre, turned with the lean
    // (_fog = -1: normal, else a solid colour wash at alpha _fa - the hit flash / the ice)
    var _part = function(_top, _h, _ox, _oy, _xs, _cx, _cy2, _ca, _sa, _lean, _fog, _fa)
    {
        var _px = _cx + _ox * _ca + _oy * _sa;
        var _py = _cy2 - _ox * _sa + _oy * _ca;
        if (_fog != -1) gpu_set_fog(true, _fog, 0, 1);
        draw_sprite_general(spr_copter_bot, 0, 0, _top, 32, _h, _px, _py, _xs, 1, _lean, c_white, c_white, c_white, c_white, (_fog != -1) ? _fa : 1);
        if (_fog != -1) gpu_set_fog(false, c_white, 0, 0);
    };
    for (var _pass = 0; _pass < 3; _pass++)
    {
        if (_pass == 1 && !_frz) continue;
        if (_pass == 2 && hit_flash <= 0) continue;
        var _fog = (_pass == 0) ? -1 : ((_pass == 1) ? make_colour_rgb(150, 220, 255) : c_white);
        var _fa  = (_pass == 1) ? 0.55 : 0.8;
        _part(6, 26, 16 * facing, -10, -facing, x, _ccy, _ca, _sa, _lean, _fog, _fa);              // body + mast (the art faces LEFT: flipped to face you)
        var _bs = _spin * facing;
        _part(2, 4, -16 * _bs, -14, _bs, x, _ccy, _ca, _sa, _lean, _fog, _fa);                      // the spinning blade
    }
    // a faint blur where the blade sweeps (not while frozen)
    draw_set_alpha(_frz ? 0 : 0.18);
    draw_set_colour(c_white);
    var _bx = x + (-12.5) * _sa, _by = _ccy - 12.5 * _ca;
    draw_line(_bx - 13 * _ca, _by + 13 * _sa, _bx + 13 * _ca, _by - 13 * _sa);
    draw_set_alpha(1);
    kd_enemy_hpbar(x, _ccy - 21);                                      // its health, over the propeller
}
else if (kind == "robot")
{
    kd_robot_e_draw();      // the flying robot, put together from its parts (scr_kd_robot_enemy)
}
else if (kind == "walker")
{
    // the spider robot: frame 0 = standing, frames 1-4 = the walk cycle (legs step in pairs, body bobs).
    // The art faces right; it flips to face the way it walks.
    var _wf = 0;
    if (abs(hsp) > 0.1 && on_ground) _wf = 1 + (anim_t div 7) mod 4;
    draw_sprite_ext(spr_walker_bot, _wf, x, y, facing, 1, 0, c_white, 1);
    if (hit_flash > 0)
    {
        gpu_set_fog(true, c_white, 0, 1);
        draw_sprite_ext(spr_walker_bot, _wf, x, y, facing, 1, 0, c_white, 0.7);
        gpu_set_fog(false, c_white, 0, 0);
    }
    kd_enemy_hpbar(x, y - sprite_get_yoffset(spr_walker_bot) + sprite_get_bbox_top(spr_walker_bot) - 5);   // its health, over its head
}
else
{
    // neon outline
    gpu_set_fog(true, neon, 0, 1);
    kd_draw(x - 1, y, facing, _st, _fr, look, scale, c_white, 0.9, false);
    kd_draw(x + 1, y, facing, _st, _fr, look, scale, c_white, 0.9, false);
    kd_draw(x, y - 1, facing, _st, _fr, look, scale, c_white, 0.9, false);
    gpu_set_fog(false, c_white, 0, 0);
    var _rl = kd_light_rim_begin(x, y - 14 * scale);          // directional light (scr_kd_light)
    if (_rl.k > 0) { kd_draw(x + _rl.dx, y + _rl.dy, facing, _st, _fr, look, scale, c_white, kd_light_rim_alpha(_rl), false); kd_light_rim_end(); }
    kd_draw(x, y, facing, _st, _fr, look, scale, merge_colour(c_white, neon, 0.35), 1, true);
    if (kd_light_tint_begin(_rl)) { kd_draw(x, y, facing, _st, _fr, look, scale, c_white, kd_light_tint_alpha(_rl), false); kd_light_rim_end(); }
    if (hit_flash > 0 || (fuse > 0 && (fuse div 4) mod 2 == 0))
    {
        gpu_set_fog(true, c_white, 0, 1);
        kd_draw(x, y, facing, _st, _fr, look, scale, c_white, 0.8, false);
        gpu_set_fog(false, c_white, 0, 0);
    }
    // glowing eyes
    draw_set_colour(neon);
    draw_rectangle(x + facing * 2 * scale, y - 22 * scale, x + facing * 2 * scale + scale, y - 22 * scale + scale, false);
}

// shooter aims before it fires
if (kind == "shooter" && atk_t < 20 && instance_exists(obj_player))
{
    draw_set_alpha(0.25 + 0.25 * sin(atk_t));
    draw_set_colour(neon);
    draw_line(x, y - 16, obj_player.x, obj_player.y - 13);
    draw_set_alpha(1);
}
kd_npc_status_draw(_st, _fr);
draw_set_colour(c_white);
if (_tm) kd_tumble_draw_end();
