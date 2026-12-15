/// HENTIAN BAS - a rainy bus stop off the KD Lobby's RIGHT edge (walk out of its LEFT edge to go back - x <= 12: obj_player keeps x >= 8). rm_busstop,
/// 640x280. Five pixelcore layers (spr_stop_sky / far / city / mid / front) at their own parallax depths; live on
/// top: rain at three depths, drips off the shelter roof, splashes, rings in the puddles, lightning, the flickering
/// tube light, the city's windows, cars on the road below, and a bus that pulls in, opens its doors and leaves.
///   ground: the walkway, top y236. The glass canopy covers x 142-342 below y106 (no rain under it). The bench is a ledge (y216).

#macro KD_STOP_FLOOR 236
#macro KD_STOP_RX0 142
#macro KD_STOP_RX1 342
#macro KD_STOP_RY 106

function kd_stop_init()
{
    if (!variable_global_exists("kd_to_stop")) global.kd_to_stop = false;
    if (!variable_global_exists("kd_from_stop")) global.kd_from_stop = false;
}

/// obj_game Room Start
function kd_stop_build()
{
    kd_stop_init();
    if (room != rm_busstop) return;
    var _bl = layer_get_id("Background");
    if (_bl != -1) { layer_script_begin(_bl, kd_stop_draw); var _be = layer_background_get_id(_bl); if (_be != -1) layer_background_visible(_be, false); }
    var _fl = layer_create(-9000, "kd_stop_front");                 // rain in front of everyone
    layer_script_begin(_fl, kd_stop_draw_front);
    with (obj_solid) instance_destroy();
    with (obj_oneway) instance_destroy();
    with (obj_station) instance_destroy();
    with (obj_kd_npc) instance_destroy();
    with (obj_kd_girl_npc) instance_destroy();
    var _solid = function(_x1, _y1, _x2, _y2) { var _o = instance_create_depth(_x1, _y1, 0, obj_solid); _o.image_xscale = _x2 - _x1; _o.image_yscale = _y2 - _y1; };
    var _floor = function(_x1, _x2, _y)        { var _o = instance_create_depth(_x1, _y, 0, obj_oneway); _o.image_xscale = _x2 - _x1; _o.image_yscale = 6; _o.visible = false; };
    _solid(-40, KD_STOP_FLOOR, room_width + 40, room_height + 40);   // the walkway
    _solid(636, -200, room_width + 40, room_height);                 // the end of the walkway
    _floor(216, 270, 216);                                           // the bench
    with (obj_player) { x = 26; y = KD_STOP_FLOOR; xstart = x; ystart = y; facing = 1; }
    global.kd_to_stop = false;
}

/// obj_game Step: the doorways between the lobby and the bus stop
function kd_stop_step()
{
    kd_stop_vend_step();
    kd_stop_init();
    if (!instance_exists(obj_player)) return;
    // (testing only: F6 jumps here when the game is served from this computer)
    if (room != rm_busstop && room != rm_title && os_browser != browser_not_a_browser && url_get_domain() == "127.0.0.1" && keyboard_check_pressed(vk_f6)) { room_goto(rm_busstop); return; }
    var _p = instance_find(obj_player, 0);
    if (room == rm_lobby && _p.x >= room_width - 12 && _p.y > 380 && !global.kd_to_stop)
    {
        global.kd_to_stop = true;
        kd_sfx(snd_door, 0.03);
        room_goto(rm_busstop);
    }
    else if (room == rm_busstop && _p.x <= 12 && !global.kd_from_stop)
    {
        global.kd_from_stop = true;
        kd_sfx(snd_door, 0.03);
        room_goto(rm_lobby);
    }
}

/// the lobby's side of the doorway (bottom right of the lobby art): an opening onto the rain
function kd_stop_lobby_door(_t)
{
    var _x1 = room_width - 30, _x2 = room_width;
    kd_la_r(_x1, 384, _x2, 432, make_colour_rgb(10, 16, 30));
    kd_ll_vgrad(_x1, 384, _x2, 432, make_colour_rgb(70, 110, 160), 0.35, 0.1);
    kd_la_r(_x1 - 2, 380, _x2, 384, make_colour_rgb(70, 74, 92));
    kd_la_r(_x1 - 2, 384, _x1 + 2, 432, make_colour_rgb(50, 54, 70));
    draw_set_colour(make_colour_rgb(150, 180, 220));
    for (var _i = 0; _i < 9; _i++)
    {
        var _ry = 384 + ((_i * 17 + _t * 140) mod 48), _rx = _x1 + 4 + (_i * 7) mod 24;
        draw_set_alpha(0.5); draw_line(_rx, _ry, _rx - 1, min(432, _ry + 5));
    }
    var _a = 0.6 + 0.4 * sin(_t * 3);
    gpu_set_blendmode(bm_add); draw_set_alpha(0.25 * _a); draw_set_colour(make_colour_rgb(120, 170, 255)); draw_circle(_x2 - 16, 372, 9, false); gpu_set_blendmode(bm_normal);
    draw_set_alpha(1);
    var _c = make_colour_rgb(160, 200, 255);
    for (var _i = 0; _i < 4; _i++) { kd_la_r(_x2 - 13 - _i, 372 - _i, _x2 - 12 - _i, 373 - _i, _c); kd_la_r(_x2 - 13 - _i, 372 + _i, _x2 - 12 - _i, 373 + _i, _c); }
    kd_la_r(_x2 - 22, 371, _x2 - 12, 374, _c);
}

// ---------------------------------------------------------------- drawing
/// the Background layer script
function kd_stop_draw()
{
    if (event_type != ev_draw || event_number != 0) return;
    var _t = current_time / 1000;
    var _cx = camera_get_view_x(view_camera[0]), _cy = camera_get_view_y(view_camera[0]);
    var _o = kd_pond_offsets(_cx, _cy);                       // sky, far, city, (cars), mid
    // the sky: a full-size painting (1572x608) shrunk to the room's height, smoothly filtered so its detail
    // survives on the 1920x1080 screen
    var _ks = room_height / sprite_get_height(spr_stop_sky), _sw = sprite_get_width(spr_stop_sky) * _ks;
    var _tf = gpu_get_tex_filter(); gpu_set_tex_filter(true);
    draw_sprite_ext(spr_stop_sky, 0, _o[0][0] - (_sw - room_width) / 2, _o[0][1], _ks, _ks, 0, c_white, 1);
    gpu_set_tex_filter(_tf);
    kd_stop_lightning(_t, _o[0][0], _o[0][1], false);
    draw_sprite(spr_stop_far, 0, _o[1][0], _o[1][1]);
    draw_sprite(spr_stop_city, 0, _o[2][0], _o[2][1]);
    kd_pond_lights(_t, _o[2][0], _o[2][1], kd_stop_lights_data());
    kd_stop_rain(_t, _cx, _cy, 0);
    draw_sprite(spr_stop_mid, 0, _o[4][0], _o[4][1]);
    kd_stop_mid_live(_t, _o[4][0], _o[4][1]);
    kd_stop_rain(_t, _cx, _cy, 1);
    kd_stop_bus(_t);
    draw_sprite(spr_stop_front, 0, 0, 0);
    kd_stop_ground(_t);
    draw_set_alpha(1);
}

/// the layer in front of everyone: the nearest rain (out from under the roof), the drips, the lightning's flash
function kd_stop_draw_front()
{
    if (event_type != ev_draw || event_number != 0) return;
    if (room != rm_busstop) return;
    kd_stop_vend_draw();                 // (in front of the machine)
    var _t = current_time / 1000;
    var _cx = camera_get_view_x(view_camera[0]), _cy = camera_get_view_y(view_camera[0]);
    kd_stop_rain(_t, _cx, _cy, 2);
    kd_stop_lightning(_t, 0, 0, true);
    draw_set_alpha(1);
}

/// a hash for the clock-driven things (the same for everyone online)
function kd_stop_hash(_n) { var _v = sin(_n * 12.9898 + 4.1) * 43758.5453; return _v - floor(_v); }

/// RAIN at depth _d: 0 far (fine, faint), 1 middle, 2 near (long, bright; not under the roof)
function kd_stop_rain(_t, _cx, _cy, _d)
{
    var _n = [110, 80, 46][_d], _len = [5, 9, 15][_d], _spd = [240, 380, 560][_d], _al = [0.22, 0.3, 0.38][_d];
    var _vw = camera_get_view_width(view_camera[0]) + 40, _vh = camera_get_view_height(view_camera[0]) + 40;
    draw_set_colour([make_colour_rgb(120, 150, 190), make_colour_rgb(150, 180, 215), make_colour_rgb(190, 215, 240)][_d]);
    draw_set_alpha(_al);
    for (var _i = 0; _i < _n; _i++)
    {
        var _sp = _spd * (0.85 + 0.3 * kd_stop_hash(_i + _d * 100));
        var _x = _cx - 20 + ((_i * 53.7 + _d * 17 - _t * _sp * 0.12) mod _vw + _vw) mod _vw;
        var _y = _cy - 20 + ((_i * 97.3 + _t * _sp) mod _vh);
        if (_d == 2 && _x > KD_STOP_RX0 - 4 && _x < KD_STOP_RX1 + 4 && _y > KD_STOP_RY) continue;
        if (_d == 2 && _y > KD_STOP_FLOOR) continue;
        draw_line(_x, _y, _x - _len * 0.12, _y + _len);
    }
    draw_set_alpha(1);
}

/// LIGHTNING every 20-odd seconds: a jagged bolt behind the city (_front false), a flash over everything (_front true)
function kd_stop_lightning(_t, _ox, _oy, _front)
{
    var _per = 23, _n = floor(_t / _per), _tau = frac(_t / _per) * _per;
    if (_tau > 0.45) return;
    var _f = (_tau < 0.07) ? 1 : ((_tau > 0.14 && _tau < 0.22) ? 0.75 : ((_tau > 0.3 && _tau < 0.34) ? 0.4 : 0));
    if (_f <= 0) return;
    if (_front)
    {
        gpu_set_blendmode(bm_add); draw_set_colour(make_colour_rgb(150, 180, 255)); draw_set_alpha(0.16 * _f);
        draw_rectangle(camera_get_view_x(view_camera[0]), camera_get_view_y(view_camera[0]), camera_get_view_x(view_camera[0]) + camera_get_view_width(view_camera[0]), camera_get_view_y(view_camera[0]) + camera_get_view_height(view_camera[0]), false);
        gpu_set_blendmode(bm_normal); draw_set_alpha(1);
        return;
    }
    var _x = _ox + 80 + kd_stop_hash(_n) * 480, _y = _oy + 30;
    gpu_set_blendmode(bm_add);
    draw_set_colour(make_colour_rgb(200, 220, 255));
    for (var _k = 0; _k < 14; _k++)
    {
        var _nx = _x + (kd_stop_hash(_n * 31 + _k) - 0.5) * 14, _ny = _y + 9;
        draw_set_alpha(_f); draw_line(_x, _y, _nx, _ny);
        draw_set_alpha(0.3 * _f); draw_line(_x + 1, _y, _nx + 1, _ny);
        if (_k == 5) { var _bx = _nx, _by = _ny; for (var _q = 0; _q < 4; _q++) { var _bx2 = _bx + 6 + kd_stop_hash(_n + _q) * 5, _by2 = _by + 7; draw_set_alpha(0.6 * _f); draw_line(_bx, _by, _bx2, _by2); _bx = _bx2; _by = _by2; } }
        _x = _nx; _y = _ny;
    }
    draw_set_alpha(0.25 * _f); draw_set_colour(make_colour_rgb(120, 150, 230)); draw_ellipse(_x - 60, _oy + 20, _x + 60, _oy + 150, false);
    gpu_set_blendmode(bm_normal); draw_set_alpha(1);
}

/// on the mid layer: cars on the road below (head and tail light trails), the poles' red lamps breathing
function kd_stop_mid_live(_t, _ox, _oy)
{
    gpu_set_blendmode(bm_add);
    for (var _i = 0; _i < 7; _i++)
    {
        var _dir = (_i mod 2 == 0) ? 1 : -1, _sp = 70 + kd_stop_hash(_i) * 60;
        var _x = _ox + ((_dir > 0) ? ((_i * 211 + _t * _sp) mod 760) - 60 : 700 - ((_i * 211 + _t * _sp) mod 760));
        var _y = _oy + ((_dir > 0) ? 227 : 218);
        var _c = (_dir > 0) ? make_colour_rgb(255, 60, 70) : make_colour_rgb(255, 235, 190);      // going right: we see tails
        draw_set_colour(_c);
        for (var _j = 0; _j < 6; _j++) { draw_set_alpha(0.45 * (1 - _j / 6)); draw_line(_x - _dir * _j * 4, _y, _x - _dir * (_j * 4 + 4), _y); }
        draw_set_alpha(0.9); draw_point(_x, _y); draw_point(_x - _dir * 3, _y);
        draw_set_alpha(0.15); draw_ellipse(_x - 6, _y - 2, _x + 6, _y + 3, false);
    }
    draw_set_colour(make_colour_rgb(255, 40, 50));
    for (var _p = 0; _p < 1; _p++)
    {
        var _a = 0.5 + 0.5 * sin(_t * 1.4 + _p * 2);
        var _lx = _ox + 505, _ly = _oy + 107;
        draw_set_alpha(0.3 * _a); draw_circle(_lx, _ly, 5, false);
    }
    gpu_set_blendmode(bm_normal); draw_set_alpha(1);
}

/// the BUS: every 50 s it comes in from the right behind the railing, stops at the shelter, opens its doors, leaves
function kd_stop_bus(_t)
{
    var _per = 50, _tau = frac(_t / _per) * _per, _x;
    if (_tau > 19) return;
    if (_tau < 6) { var _k = _tau / 6; _x = lerp(780, 240, 1 - power(1 - _k, 3)); }
    else if (_tau < 12) _x = 240;
    else { var _k2 = (_tau - 12) / 7; _x = lerp(240, -200, _k2 * _k2); }
    _x = round(_x);
    var _y2 = 234, _y1 = _y2 - 54, _x1 = _x - 74, _x2 = _x + 74;
    var _body = make_colour_rgb(32, 70, 120), _dark = make_colour_rgb(14, 24, 44), _lit = make_colour_rgb(255, 236, 190);
    kd_la_r(_x1 + 2, _y1, _x2 - 2, _y2 - 4, _body);
    kd_la_r(_x1, _y1 + 3, _x2, _y2 - 6, _body);
    kd_la_r(_x1, _y2 - 14, _x2, _y2 - 4, _dark);                                 // skirt
    kd_la_r(_x1, _y1 + 30, _x2, _y1 + 32, make_colour_rgb(230, 80, 120));        // a pink stripe
    kd_la_r(_x1 + 2, _y1, _x2 - 2, _y1 + 1, make_colour_rgb(90, 130, 180));      // the roof's wet shine
    // windows, lit inside, with heads of passengers
    for (var _w = 0; _w < 7; _w++)
    {
        var _wx = _x1 + 22 + _w * 17;
        kd_la_r(_wx, _y1 + 7, _wx + 14, _y1 + 25, _lit);
        if (kd_stop_hash(_w + floor(_t / _per)) > 0.45) { kd_la_r(_wx + 4, _y1 + 15, _wx + 9, _y1 + 25, make_colour_rgb(60, 50, 60)); kd_la_r(_wx + 5, _y1 + 12, _wx + 8, _y1 + 15, make_colour_rgb(60, 50, 60)); }
    }
    // the windscreen (front = left), the destination sign, lights
    kd_la_r(_x1 + 2, _y1 + 5, _x1 + 18, _y1 + 28, make_colour_rgb(90, 130, 170));
    kd_la_r(_x1 + 4, _y1 + 2, _x1 + 40, _y1 + 6, make_colour_rgb(20, 16, 10));
    for (var _d = 0; _d < 12; _d++) if ((_d + floor(_t * 3)) mod 4 != 0) kd_la_r(_x1 + 6 + _d * 3, _y1 + 3, _x1 + 8 + _d * 3, _y1 + 5, make_colour_rgb(255, 170, 40));
    var _open = (_tau > 7 && _tau < 11);
    kd_la_r(_x1 + 20, _y1 + 6, _x1 + 32, _y2 - 6, _open ? _lit : make_colour_rgb(50, 80, 120));   // the door
    if (!_open) kd_la_r(_x1 + 25, _y1 + 6, _x1 + 26, _y2 - 6, _dark);
    kd_la_r(_x1, _y2 - 12, _x1 + 4, _y2 - 9, make_colour_rgb(255, 250, 220));
    kd_la_r(_x2 - 3, _y2 - 12, _x2, _y2 - 8, make_colour_rgb(255, 40, 50));
    for (var _wh = 0; _wh < 2; _wh++) { var _whx = [_x1 + 26, _x2 - 26][_wh]; draw_set_colour(c_black); draw_circle(_whx, _y2 - 4, 7, false); draw_set_colour(make_colour_rgb(60, 66, 80)); draw_circle(_whx, _y2 - 4, 3, false); }
    gpu_set_blendmode(bm_add);
    draw_set_colour(make_colour_rgb(255, 240, 200)); draw_set_alpha(0.35); draw_ellipse(_x1 - 30, _y2 - 18, _x1 + 4, _y2 - 4, false);
    if (_open) { draw_set_alpha(0.2); draw_rectangle(_x1 + 16, _y2 - 6, _x1 + 36, _y2 + 4, false); }
    draw_set_colour(make_colour_rgb(255, 40, 50)); draw_set_alpha(0.3); draw_circle(_x2 + 2, _y2 - 10, 4, false);
    gpu_set_blendmode(bm_normal);
    // spray off the wheels while it moves
    if (_tau < 6 || _tau > 12)
    {
        draw_set_colour(make_colour_rgb(170, 200, 230));
        for (var _s = 0; _s < 8; _s++) { var _sx = _x2 - 26 + _s * 3, _sy = _y2 - 2 - (_s mod 3) * 2; draw_set_alpha(0.4); draw_point(_sx + (current_time div 50 + _s) mod 5, _sy); }
    }
    draw_set_alpha(1);
}

/// the walkway, live: the tube light (and its odd flicker), the lamp's cone full of rain, drips off the roof edge,
/// splashes on the wet tiles and the rail, rings in the puddles, lights shining in the wet floor
function kd_stop_ground(_t)
{
    var _fy = KD_STOP_FLOOR;
    // the TUBE: steady, then every ~9 s it stutters
    var _fk = frac(_t / 9) * 9, _on = !(_fk < 0.5 && (floor(_fk * 20) mod 3 != 0));
    if (!_on) kd_la_r(214, 112, 250, 114, make_colour_rgb(70, 80, 96));
    gpu_set_blendmode(bm_add);
    draw_set_colour(make_colour_rgb(190, 220, 255)); draw_set_alpha(_on ? 0.07 : 0.01); draw_ellipse(150, 104, 314, 220, false);
    // the LAMP's cone, and the rain caught in it
    draw_set_colour(make_colour_rgb(255, 190, 110)); draw_set_alpha(0.06); draw_triangle(416, 143, 384, _fy, 450, _fy, false);
    draw_set_alpha(0.55); draw_set_colour(make_colour_rgb(255, 220, 160));
    for (var _i = 0; _i < 26; _i++)
    {
        var _ry = 146 + ((_i * 41 + _t * 420) mod (_fy - 146)), _sp = (_ry - 143) / (_fy - 143) * 33;
        var _rx = 416 + (kd_stop_hash(_i) - 0.5) * 2 * _sp;
        draw_line(_rx, _ry, _rx - 1, _ry + 6);
    }
    // lights in the wet floor
    draw_set_colour(make_colour_rgb(255, 190, 110));
    for (var _yy = _fy + 1; _yy < _fy + 14; _yy++) { draw_set_alpha(0.3 * (1 - (_yy - _fy) / 14)); var _o = round(sin(_t * 3 + _yy) * 1.5); draw_line(410 + _o, _yy, 422 + _o, _yy); }
    draw_set_colour(make_colour_rgb(90, 140, 255));
    for (var _yy = _fy + 1; _yy < _fy + 10; _yy++) { draw_set_alpha(0.25 * (1 - (_yy - _fy) / 10)); draw_line(347, _yy, 365, _yy); draw_line(294, _yy, 309, _yy); }
    gpu_set_blendmode(bm_normal);
    // DRIPS off the roof's front edge, landing with a little splash
    draw_set_colour(make_colour_rgb(180, 210, 240));
    for (var _d = 0; _d <= 14; _d++)
    {
        var _dx = KD_STOP_RX0 + 2 + _d * 14, _per = 1.6 + kd_stop_hash(_d) * 1.6, _k = frac(_t / _per + kd_stop_hash(_d + 50)) * _per;
        var _fall = 0.5 * 600 * _k * _k;
        if (KD_STOP_RY + 1 + _fall < _fy) { draw_set_alpha(0.8); draw_line(_dx, KD_STOP_RY + 1 + _fall, _dx, KD_STOP_RY + 3 + _fall + min(4, _k * 8)); }
        else { var _sk = (_k - sqrt(2 * (_fy - KD_STOP_RY - 1) / 600)) / 0.25; if (_sk < 1) { draw_set_alpha(0.7 * (1 - _sk)); draw_point(_dx - 1 - _sk * 3, _fy - 1 - sin(_sk * pi) * 3); draw_point(_dx + 1 + _sk * 3, _fy - 1 - sin(_sk * pi) * 3); } }
    }
    // SPLASHES on the tiles and the rail, out in the rain
    for (var _i = 0; _i < 22; _i++)
    {
        var _per = 0.45 + kd_stop_hash(_i + 7) * 0.4, _c = _t / _per + kd_stop_hash(_i + 9), _n = floor(_c), _k = frac(_c);
        if (_k > 0.35) continue;
        var _rail = (_i mod 3 == 0);
        var _sx = 6 + kd_stop_hash(_n * 3 + _i) * 628, _sy = _rail ? 206 : _fy;
        if (!_rail && _sx > KD_STOP_RX0 - 2 && _sx < KD_STOP_RX1 + 2) continue;
        draw_set_alpha(0.75 * (1 - _k / 0.35));
        draw_point(_sx - 1 - _k * 6, _sy - 1 - sin(_k / 0.35 * pi) * 3); draw_point(_sx + 1 + _k * 6, _sy - 1 - sin(_k / 0.35 * pi) * 3); draw_point(_sx, _sy - 1);
    }
    kd_stop_puddles(_t);
    // RINGS in the puddles
    draw_set_colour(make_colour_rgb(160, 190, 225));
    var _pd = [[40, 17], [118, 11], [398, 15], [560, 22]];
    for (var _i = 0; _i < 12; _i++)
    {
        var _p = _pd[_i mod 4], _c = _t / 0.9 + _i * 0.37, _n = floor(_c), _k = frac(_c);
        var _px = _p[0] + (kd_stop_hash(_n + _i * 13) - 0.5) * _p[1] * 1.4;
        draw_set_alpha(0.55 * (1 - _k)); draw_ellipse(_px - 1 - _k * 5, _fy + 7 - _k * 1.2, _px + 1 + _k * 5, _fy + 8 + _k * 1.2, true);
    }
    draw_set_alpha(1);
}

/// (generated from the pixelcore render: lit city windows [x, y, colour, wall colour] and red beacons [x, y], in spr_stop_city pixels)
function kd_stop_lights_data()
{
    static _d = { win: [553,101,7246037,5189945,542,108,7246037,5585721,442,110,14076604,5585721,442,113,14076604,5585721,363,115,7246037,5981020,240,117,7246037,5585721,442,119,7246037,5585721,560,120,7246037,5585721,202,124,7246037,4536626,444,125,14076604,5585721,544,126,14076604,5585721,594,126,14076604,5585721,292,128,7246037,5585721,306,128,7246037,5585721,102,129,7246037,5585721,544,129,14076604,5585721,594,129,14076604,5585721,602,129,7246037,5585721,208,130,7246037,5585721,306,131,7246037,5585721,46,132,7246037,4732718,592,132,7246037,5585721,296,134,14076604,5585721,122,135,7246037,5585721,192,136,7246037,5585721,442,137,14076604,5585721,150,138,14076604,5125167,240,138,14076604,5585721,560,138,7246037,5585721,602,138,14076604,5125167,208,139,14076604,5585721,444,140,7246037,5585721,502,140,7246037,5585721,628,140,7246037,5453873,254,141,7246037,5585721,596,141,7246037,5585721,208,142,7246037,5585721,434,142,14076604,4732718,446,143,7246037,5585721,628,143,7246037,5453873,56,144,7246037,4536626,240,144,7246037,5585721,324,145,7246037,8613493,306,146,14076604,5125167,502,146,7246037,5585721,514,146,14076604,4732718,622,146,7246037,5585721,630,146,7246037,5585721,542,147,14076604,5125167,596,147,7246037,5585721,194,148,7246037,5585721,434,148,7246037,4732718,446,149,7246037,5585721,56,150,14076604,5453873,120,150,7246037,5585721,584,150,7246037,4732718,376,151,7246037,5585721,316,152,7246037,5585721,446,152,14076604,5585721,502,152,7246037,5125167,102,153,14076604,5585721,570,153,7246037,4732718,208,154,7246037,5585721,384,154,14076604,5125167,285,155,12890276,5653305,324,155,14076604,4732718,458,155,7246037,5585721,518,155,7246037,5125167,122,156,7246037,5585721,542,156,7246037,5585721,606,156,7246037,5585721,285,157,12890276,5653305,92,158,7246037,5585721,285,158,12890276,5653305,330,158,7246037,5585721,472,158,7246037,5585721,104,159,7246037,5585721,594,159,7246037,5585721,14,160,7246037,4732718,144,160,7246037,5585721,202,160,7246037,4536626,270,161,7246037,5585721,330,161,14076604,5585721,504,161,14076604,5585721,636,161,7246037,5585721,102,162,7246037,5585721,254,162,14076604,4732718,558,162,7246037,5585721,72,163,7246037,6448285,434,163,7246037,5585721,324,164,7246037,5585721,446,164,7246037,5585721,634,164,7246037,4732718,398,165,7246037,5585721,602,165,14076604,5653305,422,166,7246037,5125167,188,167,7246037,5585721,324,167,7246037,5585721,446,167,7246037,5585721,620,167,7246037,5653305,156,168,14076604,5125167,400,168,14076604,5585721,467,168,12890276,5653305,542,168,7246037,5585721,562,168,7246037,5585721,592,168,14076604,5585721,434,169,7246037,5585721,62,170,7246037,5125167,80,170,7246037,5585721,446,170,14076604,5585721,512,170,7246037,5585721,626,170,7246037,5585721,120,171,7246037,5585721,238,171,14076604,5585721,570,171,7246037,5585721,615,171,14076604,5653305,479,172,12890276,5914168,285,173,14076604,5653305,356,173,7246037,5585721,518,173,7246037,5585721,102,174,7246037,5585721,114,174,7246037,5585721,596,174,7246037,5585721,192,175,7246037,5585721,467,175,12890276,5914168,332,176,7246037,5585721,364,176,7246037,5585721,628,176,14076604,5585721,52,177,7246037,4732718,122,177,7246037,5585721,467,177,14076604,5914168,562,177,14076604,5585721,14,178,7246037,5585721,285,178,14076604,5653305,467,178,14076604,5653305,86,179,7246037,5585721,356,179,14076604,5585721,518,179,7246037,5125167,620,179,14076604,5653305,414,180,7246037,4732718,576,180,14076604,5585721,467,181,12890276,5653305,218,182,14076604,5125167,306,182,7246037,5585721,326,182,7246037,5585721,356,182,14076604,5125167,502,182,7246037,5125167,615,182,14076604,5653305,34,183,7246037,5125167,526,183,7246037,5125167,572,183,7246037,5585721,594,183,7246037,5585721,388,184,7246037,4732718,80,185,14076604,4732718,330,185,7246037,5453873,518,185,7246037,5125167,18,186,14076604,5453873,120,186,7246037,4732718,398,186,7246037,5585721,562,186,7246037,5585721,144,187,7246037,4732718,285,187,14076604,5653305,230,188,14076604,5125167,306,188,7246037,5585721,442,188,14076604,5585721,611,188,14076604,5653305,56,189,7246037,5453873,416,189,7246037,5585721,578,189,7246037,4732718,602,189,14076604,5653305,388,190,7246037,5125167,66,191,14076604,5585721,260,191,7246037,5585721,354,191,7246037,5125167,615,191,14076604,5653305,636,191,14076604,4732718,242,192,7246037,5585721,406,192,7246037,5585721,538,192,7246037,5585721,208,193,7246037,5453873,467,193,14076604,5914168], bea: [553,102,247,108,363,116,202,118,52,126,159,132,511,134,285,136,225,140,578,144,324,146,139,148,610,152,407,156,533,156,72,164] };
    return _d;
}

/// the PUDDLES mirror whoever stands near them - the body, the gun and the hand on it - squeezed (the floor is
/// seen at a slant), rippling, tinted by the night
function kd_stop_puddles(_t)
{
    var _fy = KD_STOP_FLOOR, _h = 40;
    var _near = false;
    with (obj_player) if (visible && y > _fy - 60) _near = true;
    if (variable_global_exists("kd_net") && global.kd_net.on) _near = true;
    if (!_near) exit;
    if (!variable_global_exists("kd_stop_surf") || !surface_exists(global.kd_stop_surf)) global.kd_stop_surf = surface_create(room_width, _h);
    if (!variable_global_exists("kd_stop_cam")) global.kd_stop_cam = camera_create_view(0, 0, room_width, _h);
    var _sf = global.kd_stop_surf;
    surface_set_target(_sf);
    camera_apply(global.kd_stop_cam);
    var _cull = gpu_get_cullmode(); gpu_set_cullmode(cull_noculling);
    draw_clear_alpha(c_black, 0);
    matrix_set(matrix_world, matrix_build(0, _fy, 0, 0, 0, 0, 1, -1, 1));       // world y -> floor - y
    var _tint = make_colour_rgb(170, 185, 230);
    with (obj_player)
    {
        if (!visible || y < _fy - 60) continue;
        kd_draw(x, y, facing, state, anim_frame, look, 1, _tint, image_alpha, false, KD_ARM_NONE);
    }
    with (obj_gun)
    {
        if (!visible || !instance_exists(owner) || owner.y < _fy - 60) continue;
        draw_sprite_ext(sprite_index, 0, round(x), round(y), wsq, image_yscale / wsq, image_angle, _tint, 1);
        if (weapon.type != "melee") try { kd_draw_hand(round(x), round(y), image_yscale, 1, image_angle + 90, owner.look, 1); } catch (_e) { }
    }
    if (variable_global_exists("kd_net") && global.kd_net.on)
    {
        var _n = global.kd_net, _ids = variable_struct_get_names(_n.others);
        for (var i = 0; i < array_length(_ids); i++)
        {
            var _p = variable_struct_get(_n.others, _ids[i]);
            if (_p.fresh || !kd_net_seen(_ids[i], _p)) continue;
            var _x = round(_p.dx), _y = round(_p.dy);
            if (_y < _fy - 60) continue;
            try { kd_draw(_x, _y, _p.f, _p.s, _p.fr, _p.look, 1, _tint, 1, false, KD_ARM_NONE); } catch (_e) { }
        }
    }
    matrix_set(matrix_world, matrix_build_identity());
    gpu_set_cullmode(_cull);
    surface_reset_target();
    // lay it into each puddle, row by row (the puddles are painted at these spots: centre x, width)
    var _pd = [[40, 34], [118, 22], [250, 40], [398, 30], [560, 44]];
    for (var _i = 0; _i < 5; _i++)
    {
        var _px = _pd[_i][0], _pw = _pd[_i][1];
        for (var _y = _fy + 4; _y < _fy + 12; _y++)
        {
            var _e = (_y - _fy - 7.5) / 4.6, _hw = floor(_pw / 2 * sqrt(max(0, 1 - _e * _e)));
            if (_hw < 2) continue;
            var _r = _y - _fy - 4, _src = min(_h - 1, round(_r * 4.2));
            var _sh = (_px == 250) ? 0 : round(sin(_t * 2.3 + _y * 1.7 + _i) * 0.8);   // the one under the roof lies still
            draw_surface_part_ext(_sf, _px - _hw, _src, _hw * 2, 1, _px - _hw + _sh, _y, 1, 1, c_white, 0.75 - _r * 0.05);
        }
    }
}

/// ---------------- the VENDING MACHINE (x 292-316): press E next to it to buy a drink for KD_VEND_PRICE chips.
/// It thunks out a random can: Neon Cola heals, the other three are timed drink buffs (scr_kd_buffs).
#macro KD_VEND_PRICE 2
#macro KD_VEND_X 304
function kd_stop_vend_near()
{
    if (room != rm_busstop || !instance_exists(obj_player)) return false;
    var _p = instance_find(obj_player, 0);
    return abs(_p.x - KD_VEND_X) < 20 && _p.y > KD_STOP_FLOOR - 8;
}

function kd_stop_vend_prompt()
{
    if (!kd_stop_vend_near()) return "";
    if (variable_global_exists("kd_vend_t") && global.kd_vend_t > 0) return "...";
    return "Buy drink (" + string(KD_VEND_PRICE) + " chips)";
}

function kd_stop_vend_step()
{
    if (!variable_global_exists("kd_vend_t")) { global.kd_vend_t = 0; global.kd_vend_can = -1; }
    if (global.kd_vend_t > 0) global.kd_vend_t -= 1;
    if (room != rm_busstop || global.ui_block || global.kd_vend_t > 0 || !kd_stop_vend_near() || !kd_use_pressed()) return;
    kd_skills_init();
    if (global.kd_chips < KD_VEND_PRICE)
    {
        kd_toast("Not enough chips (" + string(KD_VEND_PRICE) + " needed)", make_colour_rgb(255, 110, 110));
        kd_sfx(snd_ui_close);
        global.kd_vend_t = 30;
        return;
    }
    global.kd_chips -= KD_VEND_PRICE;
    global.kd_chip_flash = 30;
    var _k = irandom(3);
    global.kd_vend_can = _k;
    global.kd_vend_t = 50;                                   // the can drops, then you can buy again
    kd_sfx_p(snd_pickup, 0.7, 0.05, 0.7);
    switch (_k)
    {
        case 0:
            with (obj_player) hp = min(hp_max, hp + 40);
            kd_toast("Neon Cola:  +40 health", make_colour_rgb(255, 120, 160), false, true);
            kd_sfx_p(snd_confirm, 1.3, 0.05, 0.6);
            break;
        case 1: kd_buff_add(15, 30); break;              // Volt Fizz
        case 2: kd_buff_add(16, 30); break;              // Lychee Rush
        case 3: kd_buff_add(17, 30); break;              // Iron Tea
    }
}

/// the machine flashes and a can tumbles into the tray
function kd_stop_vend_draw()
{
    if (!variable_global_exists("kd_vend_t") || global.kd_vend_t <= 0 || global.kd_vend_can < 0) return;
    var _k = 1 - global.kd_vend_t / 50;                       // 0 -> 1
    var _col = [make_colour_rgb(255, 90, 140), make_colour_rgb(255, 220, 80), make_colour_rgb(255, 150, 200), make_colour_rgb(120, 200, 120)][global.kd_vend_can];
    gpu_set_blendmode(bm_add); draw_set_colour(make_colour_rgb(120, 170, 255)); draw_set_alpha(0.35 * (1 - _k));
    draw_rectangle(294, 203, 309, 225, false); gpu_set_blendmode(bm_normal);
    var _cy = min(229, 205 + 24 * _k * _k * 1.6);
    draw_set_alpha(1); draw_set_colour(_col); draw_rectangle(299, _cy - 3, 302, _cy, false);
    draw_set_colour(c_white); draw_point(300, _cy - 3);
    draw_set_alpha(1);
}
