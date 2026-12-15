/// TAMAN NEON - the pond outside the KD Lobby (walk out of the lobby's LEFT edge; walk out of the pond's RIGHT edge
/// to go back). rm_pond, 640x240. The still art (spr_pond_bg) was rendered with pixelcore (lit, layered pixel art);
/// on top, live: moving water + lamp reflections, the pool's caustics, fireflies, a drone, and a robot fishing off
/// the pier. You can fish off the pier too (scr_kd_fish).
///   ground: the pier x90-432 (top y196, you can jump up through it), the plaza x430-640 (y196), the bank x<70 (y196)

#macro KD_POND_WY 206          // the pond's surface
#macro KD_POND_BOT_X 118       // the fishing robot (stands on the pier)
#macro KD_POND_BOT_BX 158      // where its bobber floats

/// obj_game Room Start
function kd_pond_build()
{
    if (room != rm_pond) return;
    var _bl = layer_get_id("Background");
    if (_bl != -1) { layer_script_begin(_bl, kd_pond_draw); var _be = layer_background_get_id(_bl); if (_be != -1) layer_background_visible(_be, false); }   // (hide the copied room's old picture)
    with (obj_solid) instance_destroy();
    with (obj_station) instance_destroy();
    with (obj_kd_npc) instance_destroy();
    with (obj_kd_girl_npc) instance_destroy();
    var _solid = function(_x1, _y1, _x2, _y2) { var _o = instance_create_depth(_x1, _y1, 0, obj_solid); _o.image_xscale = _x2 - _x1; _o.image_yscale = _y2 - _y1; };
    var _floor = function(_x1, _x2, _y)        { var _o = instance_create_depth(_x1, _y, 0, obj_oneway); _o.image_xscale = _x2 - _x1; _o.image_yscale = 6; _o.visible = false; };
    _solid(430, 196, room_width + 40, room_height + 40);    // the plaza (same height as the pier)
    _solid(-40, 196, 70, room_height + 40);                 // the left bank (rocks)
    _solid(-40, 262, room_width + 40, room_height + 40);    // the pond floor (fall in: you wade out)
    _solid(-40, -200, 6, room_height);                      // far left
    _floor(70, 432, 196);                                   // the pier
    with (obj_player) { x = 604; y = 196; xstart = x; ystart = y; facing = -1; }
    global.kd_to_pond = false;
}

/// obj_game Step: the doorways between the lobby and the pond
function kd_pond_step()
{
    if (!instance_exists(obj_player)) return;
    // (testing only: F7 jumps to the pond when the game is served from this computer)
    if (room != rm_pond && room != rm_title && os_browser != browser_not_a_browser && url_get_domain() == "127.0.0.1" && keyboard_check_pressed(vk_f7)) { room_goto(rm_pond); return; }
    var _p = instance_find(obj_player, 0);
    if (room == rm_lobby && _p.x <= 12 && _p.y > 380 && !global.kd_to_pond)
    {
        global.kd_to_pond = true;
        kd_sfx(snd_door, 0.03);
        room_goto(rm_pond);
    }
    else if (room == rm_pond && _p.x >= 632 && !global.kd_from_pond)
    {
        global.kd_from_pond = true;
        kd_sfx(snd_door, 0.03);
        room_goto(rm_lobby);
    }
}
function kd_pond_init()
{
    if (!variable_global_exists("kd_to_pond")) global.kd_to_pond = false;
    if (!variable_global_exists("kd_from_pond")) global.kd_from_pond = false;
}

/// the lobby's side of the doorway (drawn in the lobby art): an opening in the outer wall onto the night garden
function kd_pond_lobby_door(_t)
{
    kd_la_r(0, 384, 30, 432, make_colour_rgb(8, 14, 30));
    kd_ll_vgrad(0, 384, 30, 432, make_colour_rgb(40, 120, 110), 0.1, 0.45);
    kd_la_r(0, 380, 32, 384, make_colour_rgb(70, 74, 92));
    kd_la_r(28, 384, 32, 432, make_colour_rgb(50, 54, 70));
    for (var _i = 0; _i < 5; _i++) kd_la_r(2 + _i * 5, 424 - (_i mod 3) * 4, 4 + _i * 5, 432, make_colour_rgb(40, 110, 70));   // grass outside
    // a little neon arrow pointing out: <
    var _a = 0.6 + 0.4 * sin(_t * 3);
    gpu_set_blendmode(bm_add); draw_set_alpha(0.25 * _a); draw_set_colour(make_colour_rgb(60, 255, 200)); draw_circle(16, 372, 9, false); gpu_set_blendmode(bm_normal);
    draw_set_alpha(1); draw_set_colour(make_colour_rgb(120, 255, 210));
    for (var _i = 0; _i < 4; _i++) { kd_la_r(12 + _i, 372 - _i, 13 + _i, 373 - _i, make_colour_rgb(120, 255, 210)); kd_la_r(12 + _i, 372 + _i, 13 + _i, 373 + _i, make_colour_rgb(120, 255, 210)); }
    kd_la_r(12, 371, 22, 374, make_colour_rgb(120, 255, 210));
}

// ---------------------------------------------------------------- the pond, drawn
/// a world x / y on whole screen pixels (the camera moves in 1/4 px steps; layers land on the same grid: no shimmer)
function kd_pond_snap(_v) { return round(_v * 4) / 4; }
/// where each parallax layer sits for the camera at (_cx, _cy): [x, y] for sky, hills, city, cars, mid trees.
/// A layer with factor f moves at (1 - f) of the camera's speed: the sky hardly moves, the shore trees nearly keep up.
function kd_pond_offsets(_cx, _cy)
{
    var _f = [0.9, 0.76, 0.58, 0.45, 0.3], _o = [];
    for (var _i = 0; _i < 5; _i++) _o[_i] = [kd_pond_snap(_cx * _f[_i]), kd_pond_snap(_cy * _f[_i])];
    return _o;
}

/// the Background layer script: five pixelcore layers at their own depths, the live things between them, the pond's
/// reflection of all of it, then the front (shore, pier, plaza) and what lives on the water
function kd_pond_draw()
{
    if (event_type != ev_draw || event_number != 0) return;
    var _t = current_time / 1000;
    var _cx = camera_get_view_x(view_camera[0]), _cy = camera_get_view_y(view_camera[0]);
    var _o = kd_pond_offsets(_cx, _cy);
    kd_pond_back(_t, _o, false);
    // a drone crossing the sky now and then, its light blinking
    var _dk = frac(_t / 26);
    if (_dk < 0.5)
    {
        var _dx = lerp(-10, 650, _dk * 2) + _o[3][0], _dy = 60 + sin(_t) * 3;
        kd_la_r(_dx - 3, _dy, _dx + 4, _dy + 2, make_colour_rgb(40, 44, 60));
        if (frac(_t * 1.5) < 0.5) kd_la_r(_dx, _dy + 2, _dx + 1, _dy + 3, make_colour_rgb(255, 60, 80));
    }
    draw_sprite(spr_pond_mid, 0, _o[4][0], _o[4][1]);
    kd_pond_mirror(_t, _o);
    draw_sprite(spr_pond_bg, 0, 0, 0);
    kd_pond_water(_t);
    kd_pond_pool(_t);
    kd_pond_jumpers(_t);
    kd_pond_frogs(_t);
    kd_pond_robot(_t);
    kd_pond_flies(_t);
    draw_set_alpha(1);
}

/// the layers behind the shore trees: sky (+ twinkling stars, a shooting star), hills, drifting mist, the city with
/// its windows slowly going on and off, the flying cars. _mirror: drawn into the reflection (skip what can't be seen)
function kd_pond_back(_t, _o, _mirror)
{
    draw_sprite(spr_pond_far, 0, _o[0][0], _o[0][1]);
    if (!_mirror)
    {
        gpu_set_blendmode(bm_add);
        for (var _i = 0; _i < 26; _i++)
        {
            var _sx = _o[0][0] + (_i * 151 + 37) mod 640, _sy = _o[0][1] + 4 + (_i * 67) mod 110;
            var _a = power(max(0, sin(_t * (0.6 + (_i mod 5) * 0.23) + _i * 2.1)), 6);
            if (_a < 0.05) continue;
            draw_set_colour((_i mod 3 == 0) ? make_colour_rgb(255, 200, 250) : make_colour_rgb(220, 230, 255));
            draw_set_alpha(_a); draw_point(_sx, _sy);
            draw_set_alpha(_a * 0.35); draw_point(_sx - 1, _sy); draw_point(_sx + 1, _sy); draw_point(_sx, _sy - 1); draw_point(_sx, _sy + 1);
        }
        gpu_set_blendmode(bm_normal);
        var _sk = frac(_t / 11);
        if (_sk < 0.06) { var _k = _sk / 0.06, _ssx = _o[0][0] + 420 + _k * 120, _ssy = _o[0][1] + 20 + _k * 30; draw_set_colour(c_white); draw_set_alpha(1 - _k); draw_line(_ssx, _ssy, _ssx - 12, _ssy - 3); draw_set_alpha(1); }
    }
    draw_sprite(spr_pond_hills, 0, _o[1][0], _o[1][1]);
    // MIST: slow soft banks drifting along the foot of the hills
    gpu_set_blendmode(bm_add); draw_set_colour(make_colour_rgb(120, 100, 200));
    for (var _i = 0; _i < 7; _i++)
    {
        var _mx = _o[1][0] + ((_i * 113 + _t * (3 + _i mod 3)) mod 820) - 90, _my = _o[1][1] + 150 + (_i * 7) mod 22;
        draw_set_alpha(0.05 + 0.02 * sin(_t * 0.3 + _i)); draw_ellipse(_mx - 70, _my - 7, _mx + 70, _my + 7, false);
    }
    gpu_set_blendmode(bm_normal); draw_set_alpha(1);
    draw_sprite(spr_pond_city, 0, _o[2][0], _o[2][1]);
    kd_pond_lights(_t, _o[2][0], _o[2][1]);
    if (!_mirror) kd_pond_cars(_t, _o[3][0], _o[3][1]);
}

/// the city's lights, alive: each lit window drifts slowly dim and back (a few at a time, never in step), some glow
/// a little warmer for a while, a few flicker like a TV; the red beacons on the roofs breathe
function kd_pond_lights(_t, _ox, _oy, _d = undefined)
{
    if (_d == undefined) _d = kd_pond_lights_data();
    var _w = _d.win, _n = array_length(_w);
    for (var _i = 0; _i < _n; _i += 4)
    {
        var _k = _i div 4, _x = _w[_i] + _ox, _y = _w[_i + 1] + _oy;
        var _v = sin(_t * (0.07 + (_k mod 7) * 0.031) + _k * 2.39);
        if (_v > 0.55) { draw_set_alpha(min(0.85, (_v - 0.55) * 2.6)); draw_set_colour(_w[_i + 3]); draw_point(_x, _y); }   // the light goes off, slowly
        else if (_v < -0.7)
        {
            gpu_set_blendmode(bm_add); draw_set_colour(_w[_i + 2]);
            draw_set_alpha((-0.7 - _v) * 1.2); draw_point(_x, _y);
            draw_set_alpha((-0.7 - _v) * 0.35); draw_point(_x - 1, _y); draw_point(_x + 1, _y); draw_point(_x, _y - 1); draw_point(_x, _y + 1);
            gpu_set_blendmode(bm_normal);
        }
        if (_k mod 23 == 5)                               // a TV on behind this one
        {
            gpu_set_blendmode(bm_add); draw_set_colour(make_colour_rgb(120, 160, 255));
            draw_set_alpha(0.12 + 0.1 * sin(_t * 9.1 + _k) * sin(_t * 3.7 + _k * 1.3)); draw_point(_x, _y);
            gpu_set_blendmode(bm_normal);
        }
    }
    var _b = _d.bea;
    gpu_set_blendmode(bm_add); draw_set_colour(make_colour_rgb(255, 50, 70));
    for (var _i = 0; _i < array_length(_b); _i += 2)
    {
        var _a = 0.5 + 0.5 * sin(_t * 1.6 + _i * 0.9);
        draw_set_alpha(0.25 * _a); draw_circle(_b[_i] + _ox, _b[_i + 1] + _oy, 2, false);
        draw_set_alpha(0.6 * _a); draw_point(_b[_i] + _ox, _b[_i + 1] + _oy);
    }
    gpu_set_blendmode(bm_normal); draw_set_alpha(1);
}

/// the POND'S REFLECTION: everything above the water (every parallax layer at its own offset, the pier and plaza,
/// the players) drawn upside down into a strip the height of the water, then laid on the water one pixel row at
/// a time, each row nudged sideways by the ripples - rows further down (closer to you) ripple more.
/// The front art's water is see-through, so this shows under its streaks and lily pads.
function kd_pond_mirror(_t, _o)
{
    var _wy = KD_POND_WY, _h = room_height - _wy;
    if (!variable_global_exists("kd_pond_surf") || !surface_exists(global.kd_pond_surf)) global.kd_pond_surf = surface_create(room_width, _h);
    var _sf = global.kd_pond_surf;
    if (!variable_global_exists("kd_pond_cam")) global.kd_pond_cam = camera_create_view(0, 0, room_width, _h);
    surface_set_target(_sf);
    camera_apply(global.kd_pond_cam);                                           // the strip's own view: world x, rows 0.._h
    var _cull = gpu_get_cullmode(); gpu_set_cullmode(cull_noculling);           // (the flip turns triangles over)
    draw_clear_alpha(make_colour_rgb(10, 12, 40), 1);
    matrix_set(matrix_world, matrix_build(0, _wy, 0, 0, 0, 0, 1, -1, 1));       // world y -> _wy - y: the line flips
    kd_pond_back(_t, _o, true);
    draw_sprite(spr_pond_mid, 0, _o[4][0], _o[4][1]);
    draw_sprite(spr_pond_bg, 0, 0, 0);
    kd_pond_pool(_t);
    var _tint = make_colour_rgb(200, 215, 255);
    with (obj_player)
    {
        if (!visible || y > _wy || y < _wy - 120) continue;
        kd_draw(x, y, facing, state, anim_frame, look, 1, _tint, image_alpha, false, KD_ARM_NONE);
    }
    if (variable_global_exists("kd_net") && global.kd_net.on)
    {
        var _n = global.kd_net, _ids = variable_struct_get_names(_n.others);
        for (var i = 0; i < array_length(_ids); i++)
        {
            var _p = variable_struct_get(_n.others, _ids[i]);
            if (_p.fresh || !kd_net_seen(_ids[i], _p)) continue;
            var _x = round(_p.dx), _y = round(_p.dy);
            if (_y > _wy || _y < _wy - 120) continue;
            try { kd_draw(_x, _y, _p.f, _p.s, _p.fr, _p.look, 1, _tint, 1, false, KD_ARM_NONE); } catch (_e) { }
        }
    }
    matrix_set(matrix_world, matrix_build_identity());
    // whatever was drawn see-through, the strip itself stays solid
    gpu_set_colourwriteenable(false, false, false, true); draw_set_alpha(1); draw_set_colour(c_white);
    draw_rectangle(0, 0, room_width, _h, false);
    gpu_set_colourwriteenable(true, true, true, true);
    gpu_set_cullmode(_cull);
    surface_reset_target();
    // lay it on the water, row by row
    var _x0 = max(0, floor(camera_get_view_x(view_camera[0])) - 4), _vw = min(room_width - _x0, camera_get_view_width(view_camera[0]) + 8);
    var _rc = make_colour_rgb(205, 215, 255);
    for (var _r = 0; _r < _h; _r++)
    {
        var _d = _r / _h;
        var _sh = round(sin(_t * 1.7 + _r * 0.55) * (0.5 + _d * 2.2) + sin(_t * 2.9 - _r * 1.37) * (0.3 + _d * 0.9));
        var _src = min(_h - 1, round(_r * (1 + 0.04 * sin(_t * 1.3 + _r * 0.2))));     // a little stretch and squeeze
        draw_surface_part_ext(_sf, _x0, _src, _vw, 1, _x0 + _sh, _wy + _r, 1, 1, _rc, 0.95 - _d * 0.3);
    }
    // the water gets darker with depth, and a soft bright line where it meets the shore
    kd_ll_vgrad(0, _wy, room_width, room_height, make_colour_rgb(4, 6, 24), 0, 0.4);
    gpu_set_blendmode(bm_add); draw_set_colour(make_colour_rgb(120, 150, 255)); draw_set_alpha(0.25); draw_line(0, _wy, room_width, _wy); gpu_set_blendmode(bm_normal);
    draw_set_alpha(1);
}

/// the water: moving highlights, lamp reflections wobbling under each neon post, rings
function kd_pond_water(_t)
{
    var _y1 = KD_POND_WY, _y2 = room_height;
    // reflections of the pier lamps: wobbling streaks of colour under each
    gpu_set_blendmode(bm_add);
    var _rf = [[85, make_colour_rgb(255, 184, 96)], [229, make_colour_rgb(58, 255, 224)], [337, make_colour_rgb(255, 79, 216)], [425, make_colour_rgb(255, 79, 216)], [453, make_colour_rgb(255, 184, 96)], [567, make_colour_rgb(255, 79, 216)]];
    for (var _i = 0; _i < array_length(_rf); _i++)
    {
        draw_set_colour(_rf[_i][1]);
        for (var _yy = _y1 + 2; _yy < _y2 - 2; _yy += 2)
        {
            var _w = 1 + (_yy - _y1) div 9, _o = round(sin(_t * 2.4 + _yy * 0.45 + _i) * 2);
            draw_set_alpha(0.26 * (1 - (_yy - _y1) / (_y2 - _y1)));
            draw_line(_rf[_i][0] + _o - _w, _yy, _rf[_i][0] + _o + _w, _yy);
        }
    }
    // the moon's path on the water (far left, faint)
    draw_set_colour(make_colour_rgb(240, 230, 200));
    for (var _yy = _y1 + 4; _yy < _y2 - 2; _yy += 3) { draw_set_alpha(0.12); var _o2 = round(sin(_t * 1.7 + _yy) * 3); draw_line(98 + _o2, _yy, 108 + _o2, _yy); }
    gpu_set_blendmode(bm_normal);
    // little highlights sliding along
    draw_set_colour(make_colour_rgb(120, 180, 255));
    for (var _i = 0; _i < 32; _i++)
    {
        var _hx = (_i * 37 + floor(_t * (6 + _i mod 4))) mod 640, _hy = _y1 + 3 + (_i * 11) mod (_y2 - _y1 - 6);
        draw_set_alpha(0.35 + 0.25 * sin(_t * 3 + _i));
        draw_line(_hx, _hy, _hx + 3 + _i mod 3, _hy);
    }
    // rings where a fish rose
    for (var _i = 0; _i < 3; _i++)
    {
        var _rk = frac(_t / 4 + _i / 3), _rx = 40 + (_i * 137 + floor(_t / 4 + _i / 3) * 61) mod 580;
        draw_set_alpha(0.5 * (1 - _rk)); draw_set_colour(make_colour_rgb(140, 190, 255));
        draw_ellipse(_rx - 2 - _rk * 10, _y1 + 12 - _rk * 2, _rx + 2 + _rk * 10, _y1 + 14 + _rk * 2, true);
    }
    draw_set_alpha(1);
}

/// the pool on the plaza: rippling caustic lines and a soft glow over it
function kd_pond_pool(_t)
{
    gpu_set_blendmode(bm_add);
    draw_set_colour(make_colour_rgb(160, 250, 255));
    for (var _i = 0; _i < 9; _i++)
    {
        var _px = 466 + ((_i * 17 + floor(_t * 8)) mod 140), _py = 189 + (_i * 3) mod 6;
        draw_set_alpha(0.25 + 0.2 * sin(_t * 4 + _i)); draw_line(_px, _py, _px + 4, _py + ((_i mod 2) ? 1 : 0));
    }
    draw_set_alpha(0.06 + 0.02 * sin(_t * 2)); draw_set_colour(make_colour_rgb(60, 220, 255));
    draw_ellipse(456, 170, 618, 206, false);
    gpu_set_blendmode(bm_normal);
    draw_set_alpha(1);
}

/// fireflies over the water and the reeds
function kd_pond_flies(_t)
{
    gpu_set_blendmode(bm_add);
    for (var _i = 0; _i < 16; _i++)
    {
        var _fx = 10 + (_i * 53) mod 420 + sin(_t * 0.6 + _i * 1.3) * 14, _fy = 150 + (_i * 29) mod 50 + sin(_t * 0.9 + _i) * 6;
        var _a = 0.5 + 0.5 * sin(_t * 2.2 + _i * 2);
        var _c = (_i mod 3 == 0) ? make_colour_rgb(120, 255, 220) : make_colour_rgb(200, 255, 120);
        draw_set_alpha(0.18 * _a); draw_set_colour(_c); draw_circle(_fx, _fy, 3, false);
        draw_set_alpha(_a); draw_point(round(_fx), round(_fy));
    }
    gpu_set_blendmode(bm_normal);
    draw_set_alpha(1);
}

/// the robot fishing off the pier: waits, gets a bite, reels a fish up and drops it in its bucket - on a 10 s cycle
/// (the same for everyone online: it runs off the clock)
function kd_pond_robot(_t)
{
    var _x = KD_POND_BOT_X, _y = 196;
    var _c = _t mod 10;                       // 0-6.5 wait, 6.5-7.5 bite, 7.5-8.7 the fish flies, 8.7-10 happy
    var _bob = round(sin(_t * 2) * 0.6);
    var _bite = (_c >= 6.5 && _c < 7.5), _fly = (_c >= 7.5 && _c < 8.7), _happy = (_c >= 8.7);
    var _steel = make_colour_rgb(138, 148, 168), _dark = make_colour_rgb(58, 62, 80), _lite = make_colour_rgb(196, 204, 220);
    // the bucket (with tails sticking out)
    kd_la_r(_x - 16, _y - 8, _x - 7, _y, make_colour_rgb(70, 90, 120)); kd_la_r(_x - 16, _y - 8, _x - 7, _y - 7, make_colour_rgb(120, 140, 170));
    kd_la_r(_x - 14, _y - 11, _x - 12, _y - 8, make_colour_rgb(255, 200, 70)); kd_la_r(_x - 11, _y - 10, _x - 9, _y - 8, make_colour_rgb(150, 160, 170));
    // legs + a little stool
    kd_la_r(_x - 4, _y - 5, _x + 5, _y - 3, make_colour_rgb(90, 60, 50)); kd_la_r(_x - 3, _y - 3, _x - 2, _y, make_colour_rgb(70, 50, 40)); kd_la_r(_x + 3, _y - 3, _x + 4, _y, make_colour_rgb(70, 50, 40));
    kd_la_r(_x + 3, _y - 6, _x + 9, _y - 4, _dark);                                   // the legs, bent forward
    kd_la_r(_x + 8, _y - 5, _x + 10, _y, _dark);
    // the body
    var _by = _y - 15 + _bob;
    kd_la_r(_x - 4, _by, _x + 6, _by + 10, _steel); kd_la_r(_x - 4, _by, _x + 6, _by + 1, _lite); kd_la_r(_x + 5, _by, _x + 6, _by + 10, _dark);
    kd_la_r(_x - 1, _by + 3, _x + 3, _by + 6, make_colour_rgb(30, 34, 50));
    var _chest = (frac(_t) < 0.5) ? make_colour_rgb(80, 255, 200) : make_colour_rgb(40, 140, 110);
    kd_la_r(_x, _by + 4, _x + 2, _by + 5, _chest);
    // the head (tilts toward the bobber, perks up on a bite)
    var _hy = _by - 9 - (_bite ? 1 : 0);
    kd_la_r(_x - 4, _hy, _x + 7, _hy + 8, _steel); kd_la_r(_x - 4, _hy, _x + 7, _hy + 1, _lite); kd_la_r(_x + 6, _hy, _x + 7, _hy + 8, _dark);
    kd_la_r(_x - 3, _hy + 2, _x + 7, _hy + 6, make_colour_rgb(20, 24, 40));            // the visor
    var _blink = (frac(_t / 3.7) < 0.04);
    if (_happy) { draw_set_colour(make_colour_rgb(80, 255, 220)); draw_point(_x + 2, _hy + 3); draw_point(_x + 3, _hy + 2); draw_point(_x + 4, _hy + 3); }   // ^ happy eye
    else if (!_blink) kd_la_r(_x + 2 + (_bite ? 1 : 0), _hy + 3, _x + 5 + (_bite ? 1 : 0), _hy + 5, make_colour_rgb(80, 255, 220));
    gpu_set_blendmode(bm_add); draw_set_alpha(0.25); draw_set_colour(make_colour_rgb(80, 255, 220)); draw_circle(_x + 4, _hy + 4, 4, false); gpu_set_blendmode(bm_normal); draw_set_alpha(1);
    kd_la_r(_x, _hy - 3, _x + 1, _hy, _dark);                                             // the antenna
    kd_la_r(_x - 1, _hy - 5, _x + 2, _hy - 3, (frac(_t * 0.8) < 0.5 || _bite) ? make_colour_rgb(255, 70, 90) : make_colour_rgb(120, 30, 40));
    // the arm + the rod (bends on a bite, swings up when the fish flies)
    var _hx = _x + 7, _hhy = _by + 4;
    kd_la_r(_x + 4, _hhy, _hx + 1, _hhy + 2, _steel);
    var _tipx = _hx + 22, _tipy = _hhy - 20;
    if (_bite) { _tipx = _hx + 23; _tipy = _hhy - 12 + round(sin(_t * 30) * 2); }
    if (_fly)  { var _fk = (_c - 7.5) / 1.2; _tipx = _hx + lerp(23, 8, min(1, _fk * 2)); _tipy = _hhy - lerp(12, 26, min(1, _fk * 2)); }
    draw_set_colour(make_colour_rgb(40, 30, 26)); draw_line_width(_hx, _hhy, lerp(_hx, _tipx, 0.3), lerp(_hhy, _tipy, 0.3), 2);
    draw_set_colour(make_colour_rgb(200, 180, 120)); draw_line(lerp(_hx, _tipx, 0.3), lerp(_hhy, _tipy, 0.3), _tipx, _tipy);
    // the line + bobber, or the fish flying to the bucket
    var _bx = KD_POND_BOT_BX, _bby = KD_POND_WY + 1 + round(sin(_t * 1.6));
    if (_bite) _bby = KD_POND_WY + 3 + round(sin(_t * 25) * 1.5);
    draw_set_colour(make_colour_rgb(210, 220, 235)); draw_set_alpha(0.7);
    if (!_fly && !_happy) { draw_line(_tipx, _tipy, (_tipx + _bx) / 2, (_tipy + _bby) / 2 + 4); draw_line((_tipx + _bx) / 2, (_tipy + _bby) / 2 + 4, _bx, _bby); }
    draw_set_alpha(1);
    if (_fly)
    {
        var _fk2 = (_c - 7.5) / 1.2;
        var _fx = lerp(_bx, _x - 12, _fk2), _fy = lerp(_bby, _y - 10, _fk2) - sin(_fk2 * pi) * 34;
        draw_set_colour(make_colour_rgb(210, 220, 235)); draw_set_alpha(0.7); draw_line(_tipx, _tipy, _fx, _fy - 3); draw_set_alpha(1);
        var _kinds = kd_fish_list(), _kk = floor(_t / 10) mod 6;           // a different fish each time
        kd_fish_sprite(_fx, _fy, (_kk == 2) ? 0 : _kk, 0);
        if (_fk2 < 0.15) { draw_set_colour(make_colour_rgb(150, 200, 255)); for (var _i = 0; _i < 6; _i++) draw_point(_bx + (_i - 3) * 2, KD_POND_WY - 2 - (_i mod 3) * 2 - _fk2 * 20); }
    }
    else if (!_happy)
    {
        kd_la_r(_bx - 1, _bby - 2, _bx + 2, _bby, make_colour_rgb(240, 60, 60)); kd_la_r(_bx - 1, _bby, _bx + 2, _bby + 1, c_white);
        if (_bite) { draw_set_colour(make_colour_rgb(140, 190, 255)); draw_set_alpha(0.7); draw_ellipse(_bx - 6, _bby, _bx + 7, _bby + 3, true); draw_set_alpha(1); }
    }
    // "!" on a bite, a little heart when happy
    if (_bite && frac(_t * 4) < 0.6) { kd_la_r(_x + 1, _hy - 14, _x + 3, _hy - 8, make_colour_rgb(255, 220, 60)); kd_la_r(_x + 1, _hy - 7, _x + 3, _hy - 5, make_colour_rgb(255, 220, 60)); }
    if (_happy)
    {
        var _hk = (_c - 8.7) / 1.3, _hh = _hy - 8 - _hk * 8;
        draw_set_alpha(1 - _hk); draw_set_colour(make_colour_rgb(255, 90, 150));
        kd_la_r(_x, _hh, _x + 2, _hh + 2, make_colour_rgb(255, 90, 150)); kd_la_r(_x + 3, _hh, _x + 5, _hh + 2, make_colour_rgb(255, 90, 150)); kd_la_r(_x + 1, _hh + 2, _x + 4, _hh + 3, make_colour_rgb(255, 90, 150)); kd_la_r(_x + 2, _hh + 3, _x + 3, _hh + 4, make_colour_rgb(255, 90, 150));
        draw_set_alpha(1);
    }
}

/// flying cars crossing the sky between the city and the shore (their own parallax: 30% of the camera)
function kd_pond_cars(_t, _cx, _cy)
{
    // lane y, speed (px/s), direction, body colour, glow colour, phase
    var _cars = [
        [44, 46, 1, make_colour_rgb(70, 80, 120), make_colour_rgb(255, 79, 216), 0.0],
        [70, 64, -1, make_colour_rgb(200, 205, 225), make_colour_rgb(58, 255, 224), 0.35],
        [96, 38, 1, make_colour_rgb(40, 44, 70), make_colour_rgb(255, 184, 96), 0.6],
        [58, 82, -1, make_colour_rgb(110, 40, 90), make_colour_rgb(58, 255, 224), 0.85],
        [112, 54, -1, make_colour_rgb(150, 160, 190), make_colour_rgb(255, 79, 216), 0.15]
    ];
    for (var _i = 0; _i < array_length(_cars); _i++)
    {
        var _c = _cars[_i], _d = _c[2];
        var _k = frac(_t * _c[1] / 820 + _c[5]);
        var _x = round(((_d > 0) ? lerp(-60, 760, _k) : lerp(760, -60, _k)) + _cx * 0.3);
        var _y = round(_c[0] + sin(_t * 1.3 + _i * 2) * 2 + _cy * 0.3);
        // light trail
        gpu_set_blendmode(bm_add); draw_set_colour(_c[4]);
        for (var _j = 1; _j <= 6; _j++) { draw_set_alpha(0.28 * (1 - _j / 7)); draw_line(_x - _d * (5 + _j * 4), _y + 2, _x - _d * (1 + _j * 4), _y + 2); }
        draw_set_alpha(0.22); draw_ellipse(_x - 9, _y + 1, _x + 9, _y + 7, false);       // under-glow
        draw_set_alpha(0.35); draw_set_colour(make_colour_rgb(255, 250, 220)); draw_circle(_x + _d * 8, _y + 1, 3, false);   // headlight bloom
        gpu_set_blendmode(bm_normal); draw_set_alpha(1);
        // body, canopy, lights
        kd_la_r(_x - 6, _y, _x + 7, _y + 3, _c[3]);
        kd_la_r(_x - 5, _y + 3, _x + 6, _y + 4, make_colour_rgb(20, 22, 36));
        kd_la_r(_x - 2 + _d, _y - 2, _x + 3 + _d, _y, make_colour_rgb(90, 230, 255));
        kd_la_r(_x - 4, _y + 4, _x + 5, _y + 5, _c[4]);
        kd_la_r((_d > 0) ? _x + 6 : _x - 6, _y + 1, (_d > 0) ? _x + 8 : _x - 4, _y + 2, make_colour_rgb(255, 250, 220));
        if (frac(_t * 2 + _i * 0.3) < 0.6) kd_la_r((_d > 0) ? _x - 7 : _x + 7, _y + 1, (_d > 0) ? _x - 5 : _x + 9, _y + 2, make_colour_rgb(255, 50, 70));
    }
    draw_set_alpha(1);
}

/// a hash for the clock-driven creatures (the same for everyone online)
function kd_pond_hash(_n) { var _v = sin(_n * 12.9898) * 43758.5453; return _v - floor(_v); }

/// FISH jumping out of the pond now and then: a ripple, the leap (a little arc, the fish turning with it, its
/// reflection under it), a splash of drops on the way out and back in, rings spreading
function kd_pond_jumpers(_t)
{
    var _cols = [[make_colour_rgb(255, 140, 60), make_colour_rgb(255, 235, 215)], [make_colour_rgb(150, 190, 230), make_colour_rgb(230, 245, 255)],
                 [make_colour_rgb(255, 80, 210), make_colour_rgb(120, 255, 235)], [make_colour_rgb(255, 210, 90), make_colour_rgb(255, 250, 220)]];
    for (var _j = 0; _j < 3; _j++)
    {
        var _per = 5.2 + _j * 1.9, _cyc = _t / _per + _j * 0.37, _n = floor(_cyc), _tau = frac(_cyc) * _per;
        if (_tau > 1.6) continue;
        var _h0 = kd_pond_hash(_n * 3.1 + _j * 17.7), _h1 = kd_pond_hash(_n * 5.3 + _j * 9.1), _h2 = kd_pond_hash(_n * 7.7 + _j * 3.3);
        var _wl = KD_POND_WY + 6 + floor(_h1 * 50);                    // the water line it jumps from (lower = nearer)
        var _sz = 0.75 + 0.5 * (_wl - KD_POND_WY) / 56;                 // nearer fish look bigger
        var _x0 = 16 + floor(_h0 * 600), _dir = (_h2 < 0.5) ? -1 : 1, _len = (16 + _h2 * 14) * _sz, _ht = (14 + _h1 * 10) * _sz;
        var _cl = _cols[floor(_h2 * 97) mod 4];
        // the ripple before it breaks the surface
        if (_tau < 0.2) { draw_set_alpha(0.5); draw_set_colour(make_colour_rgb(170, 210, 255)); draw_ellipse(_x0 - 3, _wl - 1, _x0 + 3, _wl + 1, true); }
        // the leap
        if (_tau >= 0.15 && _tau < 0.95)
        {
            var _u = (_tau - 0.15) / 0.8;
            var _fx = _x0 + _dir * _u * _len, _fy = _wl - sin(_u * pi) * _ht;
            var _ang = point_direction(0, 0, _dir * _len, -cos(_u * pi) * _ht * pi);
            kd_pond_fishpx(_fx, _fy, _ang, _sz, _cl[0], _cl[1], 1);
            var _ry = 2 * _wl - _fy;                                      // its reflection, under it
            if (_ry - _wl > 2) kd_pond_fishpx(_fx, _ry, -_ang, _sz, _cl[0], _cl[1], 0.22);
            if (_j == 2) { gpu_set_blendmode(bm_add); draw_set_alpha(0.25); draw_set_colour(_cl[0]); draw_circle(_fx, _fy, 4 * _sz, false); gpu_set_blendmode(bm_normal); }
        }
        // splashes: out (at _x0) and back in (at the far end)
        for (var _s = 0; _s < 2; _s++)
        {
            var _st = _tau - ((_s == 0) ? 0.15 : 0.95), _sx = _x0 + ((_s == 0) ? 0 : _dir * _len);
            if (_st < 0 || _st > 0.65) continue;
            draw_set_colour(make_colour_rgb(200, 235, 255));
            for (var _d = 0; _d < 7; _d++)
            {
                var _vx = (_d - 3) * 14 * _sz + _dir * 8, _vy = -(34 + (_d mod 3) * 14) * _sz;
                var _dx = _sx + _vx * _st, _dy = _wl + _vy * _st + 0.5 * 190 * _st * _st;
                if (_dy <= _wl) { draw_set_alpha(1 - _st * 1.2); draw_point(round(_dx), round(_dy)); }
            }
            var _rk = _st / 0.65;
            draw_set_alpha(0.6 * (1 - _rk)); draw_set_colour(make_colour_rgb(150, 200, 255));
            draw_ellipse(_sx - 2 - _rk * 12 * _sz, _wl - 1 - _rk * 2, _sx + 2 + _rk * 12 * _sz, _wl + 1 + _rk * 2, true);
            if (_rk > 0.3) { var _r2 = _rk - 0.3; draw_set_alpha(0.4 * (1 - _rk)); draw_ellipse(_sx - 1 - _r2 * 9 * _sz, _wl - _r2 * 1.5, _sx + 1 + _r2 * 9 * _sz, _wl + 1 + _r2 * 1.5, true); }
        }
    }
    draw_set_alpha(1);
}

/// one small fish in pixels along its heading _ang: a body tapering to the tail, a fin flick, an eye
function kd_pond_fishpx(_x, _y, _ang, _sz, _c, _c2, _a)
{
    var _dx = lengthdir_x(1, _ang), _dy = lengthdir_y(1, _ang), _px = -_dy, _py = _dx;
    var _L = round(4 * _sz);
    draw_set_alpha(_a);
    for (var _i = -_L; _i <= _L; _i++)
    {
        var _bx = _x + _dx * _i, _by = _y + _dy * _i;
        draw_set_colour((_i > _L - 2) ? _c2 : _c);
        draw_point(round(_bx), round(_by));
        if (abs(_i) < _L - 1) { draw_point(round(_bx + _px), round(_by + _py)); draw_set_colour(_c2); draw_point(round(_bx - _px), round(_by - _py)); }
    }
    draw_set_colour(_c);                                                  // the tail, fanned
    var _tx = _x - _dx * (_L + 1), _ty = _y - _dy * (_L + 1);
    draw_point(round(_tx + _px * 1.5), round(_ty + _py * 1.5)); draw_point(round(_tx - _px * 1.5), round(_ty - _py * 1.5));
    draw_point(round(_tx - _dx + _px * 2), round(_ty - _dy + _py * 2)); draw_point(round(_tx - _dx - _px * 2), round(_ty - _dy - _py * 2));
    draw_set_colour(make_colour_rgb(20, 20, 30)); draw_point(round(_x + _dx * (_L - 1) - _px * 0.6), round(_y + _dy * (_L - 1) - _py * 0.6));
    draw_set_alpha(1);
}

/// FROGS on the lily pads: they sit, blink, puff their throats to croak, flick a tongue at a passing bug, and every
/// so often hop to the next pad with a splash. Clock-driven, the same for everyone.
function kd_pond_frogs(_t)
{
    // lily pads [x, y, radius] (as painted in the art) and each frog's round of pads
    static _pads = [[150, 214, 7], [176, 222, 5], [300, 212, 6], [356, 230, 8], [88, 236, 7], [240, 240, 6], [120, 256, 7], [390, 216, 5], [270, 262, 6],
                    [470, 228, 7], [540, 248, 6], [610, 222, 5], [500, 266, 6], [596, 262, 7]];
    static _routes = [[0, 1, 6, 4], [3, 7, 2, 5, 8], [9, 10, 12], [13, 11]];
    static _skin = [[make_colour_rgb(80, 200, 100), make_colour_rgb(36, 120, 70), make_colour_rgb(190, 240, 140)],
                    [make_colour_rgb(60, 190, 200), make_colour_rgb(24, 100, 130), make_colour_rgb(170, 250, 240)],
                    [make_colour_rgb(150, 210, 70), make_colour_rgb(70, 120, 40), make_colour_rgb(230, 250, 150)],
                    [make_colour_rgb(230, 120, 200), make_colour_rgb(120, 50, 120), make_colour_rgb(255, 210, 240)]];
    for (var _f = 0; _f < array_length(_routes); _f++)
    {
        var _rt = _routes[_f], _per = 9 + _f * 2.3, _cyc = _t / _per + _f * 0.29, _n = floor(_cyc), _tau = frac(_cyc) * _per;
        var _pa = _pads[_rt[_n mod array_length(_rt)]], _pb = _pads[_rt[(_n + 1) mod array_length(_rt)]];
        var _ax = _pa[0] - round(_pa[2] * 0.35), _ay = _pa[1], _bx = _pb[0] - round(_pb[2] * 0.35), _by = _pb[1];
        var _hop = _per - 0.75, _x, _y, _fc, _sq = 0, _cr = 0, _tg = 0;
        _fc = (_bx >= _ax) ? 1 : -1;
        if (_tau < _hop)
        {
            _x = _ax; _y = _ay;
            if (_tau < 0.25) _sq = 1 - _tau / 0.25;                              // just landed: squashed
            var _ck = (_tau - 1.6) mod 3.1;                                    // a croak every ~3 s: the throat puffs twice
            if (_tau > 1.6 && _ck < 0.9) _cr = abs(sin(_ck / 0.9 * pi * 2));
            if (_tau > _hop - 0.3) _sq = (_tau - (_hop - 0.3)) / 0.3;          // crouches to jump
            var _tk = _tau - _per * 0.55; if (_tk > 0 && _tk < 0.22 && _f != 3) _tg = sin(_tk / 0.22 * pi);    // a tongue flick
        }
        else
        {
            var _u = (_tau - _hop) / 0.75;
            _x = lerp(_ax, _bx, _u); _y = lerp(_ay, _by, _u) - sin(_u * pi) * (10 + abs(_bx - _ax) * 0.15);
            // the splash on the pad it left / lands on
            var _rk = min(1, _u * 1.6); draw_set_alpha(0.5 * (1 - _rk)); draw_set_colour(make_colour_rgb(150, 210, 255));
            draw_ellipse(_ax - 3 - _rk * 8, _ay - 1, _ax + 3 + _rk * 8, _ay + 2, true); draw_set_alpha(1);
        }
        var _ln = (_tau >= _hop) ? 0 : max(0, 1 - (_tau) / 0.5);              // landing ring
        if (_ln > 0) { draw_set_alpha(0.5 * _ln); draw_set_colour(make_colour_rgb(150, 210, 255)); draw_ellipse(_ax - 4 - (1 - _ln) * 9, _ay - 1, _ax + 4 + (1 - _ln) * 9, _ay + 2, true); draw_set_alpha(1); }
        var _bl = (frac(_t / (3.3 + _f * 0.7) + _f * 0.4) < 0.04);
        kd_pond_frog(round(_x), round(_y), _fc, _skin[_f], _sq, _cr, _tg, _bl, _tau >= _hop);
    }
}

/// one frog standing at (_x, _y) (its feet), facing _fc; _sq crouch 0-1, _cr throat puff 0-1, _tg tongue 0-1,
/// _bl blinking, _air mid-hop (legs out)
function kd_pond_frog(_x, _y, _fc, _skin, _sq, _cr, _tg, _bl, _air)
{
    var _c = _skin[0], _dk = _skin[1], _lt = _skin[2];
    var _r = function(_x, _y, _fc, _a, _b, _w, _h, _col) { var _x1 = (_fc > 0) ? _x + _a : _x - _a - _w + 1; kd_la_r(_x1, _y + _b, _x1 + _w, _y + _b + _h, _col); };
    var _s = round(_sq);
    // a soft shadow / wet patch on the pad
    if (!_air) { draw_set_alpha(0.35); draw_set_colour(make_colour_rgb(10, 40, 20)); draw_ellipse(_x - 5, _y - 1, _x + 5, _y + 1, false); draw_set_alpha(1); }
    if (_air)
    {
        _r(_x, _y, _fc, -6, -3, 3, 1, _dk); _r(_x, _y, _fc, -8, -2, 2, 1, _dk);       // back legs stretched out
        _r(_x, _y, _fc, 3, -2, 2, 1, _dk);
    }
    else
    {
        _r(_x, _y, _fc, -4, -3 + _s, 3, 3 - _s, _dk);                                  // haunch
        _r(_x, _y, _fc, -5, -1, 3, 1, _dk);                                            // foot
        _r(_x, _y, _fc, 2, -2, 1, 2, _dk); _r(_x, _y, _fc, 3, -1, 1, 1, _dk);          // front leg
    }
    _r(_x, _y, _fc, -3, -5 + _s, 6, 3, _c);                                            // body
    _r(_x, _y, _fc, 1, -6 + _s, 4, 3, _c);                                             // head
    _r(_x, _y, _fc, -2, -6 + _s, 3, 1, _c);
    _r(_x, _y, _fc, -1, -3 + _s, 5, 1, _lt);                                           // pale belly
    _r(_x, _y, _fc, -2, -5 + _s, 1, 1, _dk); _r(_x, _y, _fc, 0, -4 + _s, 1, 1, _dk);  // spots
    _r(_x, _y, _fc, 4, -4 + _s, 1, 1, _dk);                                            // mouth line
    // eyes on top
    _r(_x, _y, _fc, 1, -8 + _s, 2, 2, _c); _r(_x, _y, _fc, 3, -8 + _s, 2, 2, _c);
    if (_bl) { _r(_x, _y, _fc, 1, -7 + _s, 4, 1, _dk); }
    else { _r(_x, _y, _fc, 1, -8 + _s, 1, 1, make_colour_rgb(255, 250, 200)); _r(_x, _y, _fc, 3, -8 + _s, 1, 1, make_colour_rgb(255, 250, 200));
           _r(_x, _y, _fc, 2, -8 + _s, 1, 1, make_colour_rgb(15, 15, 20)); _r(_x, _y, _fc, 4, -8 + _s, 1, 1, make_colour_rgb(15, 15, 20)); }
    // croaking: the throat sac swells under the chin
    if (_cr > 0.05)
    {
        var _cx = _x + _fc * 3, _rr = 1 + _cr * 2.5;
        draw_set_colour(merge_colour(_lt, c_white, 0.3)); draw_ellipse(_cx - _rr, _y - 3 + _s - _rr * 0.7, _cx + _rr, _y - 3 + _s + _rr * 0.7, false);
        draw_set_colour(c_white); draw_set_alpha(0.6); draw_point(_cx - _fc, _y - 4 + _s); draw_set_alpha(1);
    }
    // the tongue, flicked up and out at a bug
    if (_tg > 0.05)
    {
        var _tl = round(_tg * 9);
        draw_set_colour(make_colour_rgb(255, 110, 150));
        for (var _i = 1; _i <= _tl; _i++) draw_point(_x + _fc * (5 + _i), _y - 4 + _s - round(_i * 0.6));
        kd_la_r(_x + _fc * (5 + _tl) - 1, _y - 5 + _s - round(_tl * 0.6), _x + _fc * (5 + _tl) + 1, _y - 3 + _s - round(_tl * 0.6), make_colour_rgb(255, 140, 170));
    }
}

/// (generated from the pixelcore render: lit city windows [x, y, colour, wall colour] and red beacons [x, y], in spr_pond_city pixels)
function kd_pond_lights_data()
{
    static _d = { win: [183,24,11835534,5388852,183,32,15046821,6309440,368,37,15046821,6309440,200,44,15046821,6309440,368,52,15046821,6309440,194,60,13160476,7225620,196,66,14977098,9513530,194,75,13160476,7225620,196,90,14977098,10502176,382,100,12471791,8464751,202,102,14977098,9776189,53,106,12094026,7225620,194,108,13160476,7225620,105,111,12094026,7417917,380,112,12471791,8464751,122,114,12094026,7417917,122,115,12094026,7417917,53,118,12094026,8272202,53,120,12094026,8272202,94,121,13160476,7417917,301,121,14937929,7417917,296,122,14937929,7417917,283,123,14937929,7417917,274,124,14937929,7417917,67,125,12094026,7417917,308,125,14937929,7417917,55,126,14977098,7417917,280,126,14937929,7417917,98,127,15638629,9513530,292,128,14937929,7417917,122,129,12094026,7417917,307,129,14937929,7417917,270,130,14937929,7417917,71,131,12094026,7225620,315,131,14937929,7417917,257,132,14937929,7417917,316,132,14937929,7417917,122,133,12094026,7417917,323,133,14937929,7417917,122,134,12094026,7417917,324,134,14937929,7417917,253,136,14937929,7417917,13,137,12094026,7417917,264,137,14937929,7417917,30,138,12094026,8272202,200,138,14977098,9513530,312,138,13160476,7417917,173,139,11553830,7417917,329,139,13160476,7417917,122,140,12094026,7417917,329,140,13160476,7417917,281,141,13160476,7417917,13,142,12094026,7417917,170,142,6459582,6629682,67,143,12094026,7417917,261,143,13160476,7417917,246,144,13160476,7417917,437,144,12094026,8272202,122,145,12094026,7417917,333,145,13160476,7417917,71,146,12094026,8272202,269,146,13160476,7417917,410,146,14977098,6629682,173,147,13396021,7417917,325,147,13160476,7417917,71,148,12094026,8272202,30,149,12094026,8272202,258,149,13160476,7417917,398,149,7644368,7417917,122,150,12094026,7417917,30,151,12094026,8272202,248,151,13160476,7417917,30,152,12094026,8272202,267,152,13160476,7417917,525,152,12094026,8272202,247,153,13160476,7417917,337,153,13160476,7417917,105,154,12094026,8272202,292,154,13160476,7417917,599,154,12094026,7417917,267,155,13160476,7417917,396,155,14977098,7417917,67,156,12094026,7417917,255,156,13160476,7417917,430,156,12094026,7417917,10,157,14977098,7417917,156,157,14977098,9776189,87,158,12094026,7417917,305,158,13160476,7417917,525,158,12094026,8272202,144,159,7644368,6629682,292,159,12094026,7417917,525,159,12094026,8272202,154,160,15638629,7417917,279,160,12094026,7417917,537,160,11553830,7417917,73,161,13160476,7417917,318,161,12094026,7417917,420,161,10105040,7417917,122,162,12094026,7417917,244,162,12094026,7417917,418,162,12094026,8272202,594,162,14977098,7417917,244,163,12094026,7417917,418,163,12094026,8272202,85,164,14977098,7417917,410,164,15638629,7417917,527,164,7644368,7417917,107,165,14977098,7417917,437,165,12094026,8272202,71,166,12094026,8272202,236,166,12094026,7417917,353,166,12094026,7417917,85,167,13160476,10047081,306,167,12094026,7417917,470,167,13160476,7417917,292,168,12094026,7417917,521,168,11553830,7417917,98,169,14977098,10047081,306,169,12094026,7417917,7,170,10047081,6629682,319,170,12094026,7417917,508,170,10047081,6629682,107,171,7644368,7417917,253,171,12094026,7417917,462,171,11553830,6629682,13,172,12094026,7417917,525,172,12094026,8272202,278,173,12094026,7417917,430,173,12094026,7417917,611,173,12471791,10039105,230,174,12094026,7417917,418,174,12094026,8272202,2,175,14977098,7417917,332,175,12094026,7417917,30,176,12094026,8272202,292,176,12094026,7417917,525,176,12094026,8272202,194,177,13160476,8272202,461,177,7644368,7417917,154,178,7644368,9250870,332,178,12094026,7417917,63,179,10047081,6629682,278,179,12094026,7417917,605,179,14977098,10047081,139,180,13595780,7417917,441,180,13160476,10047081,82,181,13595780,9250870,442,181,13595780,9513530,605,181,13595780,9776189,388,182,13595780,8272202,455,182,13595780,9250870,565,182,13595780,7417917,95,183,13595780,9776189,162,183,13595780,9250870,474,183,13595780,7417917,603,183,13595780,8272202,82,184,13595780,9250870,156,184,13595780,7417917,424,184,13595780,9513530,604,184,13595780,9513530,7,185,13595780,7417917,157,185,13595780,9250870,450,185,13595780,9250870,582,185,13595780,7417917,55,186,13595780,7417917,165,186,13595780,9250870,428,186,13595780,9250870,612,186,13595780,7417917,105,187,12094026,8272202,409,187,13595780,7417917,30,188,12094026,8272202,394,188,15638629,7417917,468,188,13595780,8272202,561,188,10047081,6629682,28,189,13595780,8272202,118,189,10047081,6629682,439,189,13595780,7417917,585,189,13595780,7417917,630,189,13595780,9250870,420,190,10105040,9776189,633,190,13595780,8272202,405,191,13595780,7417917,525,191,12094026,8272202,173,192,13396021,7417917,576,192,15638629,7417917], bea: [183,23,368,29,200,35,60,90,114,99,413,109,79,122,172,123,7,125,461,128,41,129,148,137,587,144,424,146,520,146,493,148,558,150,628,151] };
    return _d;
}
