/// KD LOBBY drawn in code (pixel art): a rainy Kuala Lumpur sky lobby - twin towers behind a big window, a monorail,
/// MAMAK 2099, KEDAI KOPI CYBER, KEDAI RUNCIT, lanterns, neon batik panels. Same layout as the floors in kd_lobby_build.
/// Drawn as: back surface (sky + city) -> live train + rain + glass -> front surface (the building) -> live lights + signs.
#macro KD_LA_WX1 345
#macro KD_LA_WX2 655
#macro KD_LA_WY1 40
#macro KD_LA_WY2 432
global.kd_la_back  = -1;
global.kd_la_front = -1;

function kd_la_c(_hex) { return make_colour_rgb((_hex >> 16) & 255, (_hex >> 8) & 255, _hex & 255); }
/// a filled pixel rectangle: x1,y1 inclusive, x2,y2 exclusive
function kd_la_r(_x1, _y1, _x2, _y2, _col) { if (_x2 <= _x1 || _y2 <= _y1) return; draw_set_colour(_col); draw_rectangle(_x1, _y1, _x2 - 1, _y2 - 1, false); }
/// a rectangle with the big window cut out of it (the front surface keeps the window see-through)
function kd_la_rh(_x1, _y1, _x2, _y2, _col)
{
    var _a = KD_LA_WX1, _b = KD_LA_WX2, _c = KD_LA_WY1, _d = KD_LA_WY2;
    if (_x2 <= _a || _x1 >= _b || _y2 <= _c || _y1 >= _d) { kd_la_r(_x1, _y1, _x2, _y2, _col); return; }
    kd_la_r(_x1, _y1, _x2, max(_y1, _c), _col);
    kd_la_r(_x1, min(_y2, _d), _x2, _y2, _col);
    kd_la_r(_x1, max(_y1, _c), max(_x1, _a), min(_y2, _d), _col);
    kd_la_r(min(_x2, _b), max(_y1, _c), _x2, min(_y2, _d), _col);
}
function kd_la_hazard(_x1, _x2, _y)
{
    kd_la_r(_x1, _y, _x2, _y + 5, kd_la_c(0xd8b030));
    draw_set_colour(kd_la_c(0x1a1a1a));
    for (var _x = _x1 - 5; _x < _x2; _x += 7)
        for (var _k = 0; _k < 5; _k++) { var _px = _x + _k; if (_px >= _x1 && _px < _x2) { draw_point(_px, _y + 4 - _k); draw_point(_px + 1, _y + 4 - _k); } }
}
/// a floor slab: bright top edge, body, a steel truss under it
function kd_la_slab(_x1, _x2, _y, _th, _truss)
{
    kd_la_r(_x1, _y, _x2, _y + _th, kd_la_c(0x46505b));
    kd_la_r(_x1, _y, _x2, _y + 1, kd_la_c(0x7a8692));
    kd_la_r(_x1, _y + _th - 2, _x2, _y + _th, kd_la_c(0x353d46));
    for (var _x = _x1 + 16; _x < _x2; _x += 32) kd_la_r(_x, _y + 2, _x + 1, _y + _th - 2, kd_la_c(0x3a434c));
    if (_truss > 0)
    {
        kd_la_r(_x1, _y + _th, _x2, _y + _th + _truss, kd_la_c(0x262d35));
        kd_la_r(_x1, _y + _th + _truss - 1, _x2, _y + _th + _truss, kd_la_c(0x3d4752));
        draw_set_colour(kd_la_c(0x3d4752));
        for (var _x = _x1; _x < _x2 - 10; _x += 12) { draw_line(_x, _y + _th, _x + 12, _y + _th + _truss - 1); draw_line(_x + 12, _y + _th, _x, _y + _th + _truss - 1); }
    }
}
function kd_la_stairs(_bx, _by, _tx, _ty)
{
    var _n = max(1, round((_by - _ty) / 6)), _dx = (_tx - _bx) / _n, _dy = (_by - _ty) / _n;
    draw_set_colour(kd_la_c(0x232a31));                                         // the stringer under the steps
    draw_triangle(_bx, _by, _tx, _ty, _tx, _by, false);
    for (var _i = 0; _i < _n; _i++)
    {
        var _sx = _bx + _dx * _i, _sy = _by - _dy * (_i + 1);
        var _l = min(_sx, _sx + _dx), _r = max(_sx, _sx + _dx);
        kd_la_r(floor(_l), floor(_sy), ceil(_r) + 1, floor(_sy) + 3, kd_la_c(0x56606b));
        kd_la_r(floor(_l), floor(_sy), ceil(_r) + 1, floor(_sy) + 1, kd_la_c(0x8a96a2));
    }
    draw_set_colour(kd_la_c(0x6a7682));                                         // handrail + posts
    draw_line_width(_bx, _by - 18, _tx, _ty - 18, 2);
    for (var _i = 0; _i <= _n; _i += 3) { var _px = _bx + _dx * _i, _py = _by - _dy * _i; draw_line(_px, _py - 2, _px, _py - 18); }
}
function kd_la_ladder(_x1, _x2, _y1, _y2)
{
    kd_la_r(_x1, _y1, _x1 + 2, _y2, kd_la_c(0x6a7682));
    kd_la_r(_x2 - 2, _y1, _x2, _y2, kd_la_c(0x6a7682));
    for (var _y = _y1 + 4; _y < _y2; _y += 6) kd_la_r(_x1 + 2, _y, _x2 - 2, _y + 1, kd_la_c(0x8a96a2));
}
function kd_la_railing(_x1, _x2, _y)
{
    kd_la_r(_x1, _y - 22, _x2, _y - 20, kd_la_c(0x6a7682));
    kd_la_r(_x1, _y - 11, _x2, _y - 10, kd_la_c(0x4a5560));
    for (var _x = _x1; _x <= _x2; _x += 14) kd_la_r(_x, _y - 22, _x + 2, _y, kd_la_c(0x5a6672));
}
function kd_la_plant(_x, _y, _s)
{
    var _g1 = kd_la_c(0x2f7a3a), _g2 = kd_la_c(0x4fa84a), _g3 = kd_la_c(0x1f5a2a);
    for (var _i = 0; _i < 7; _i++)
    {
        var _a = 30 + _i * 20, _len = _s * (0.9 + 0.25 * ((_i * 37) mod 5) / 5);
        draw_set_colour((_i mod 3 == 0) ? _g3 : ((_i mod 2) ? _g1 : _g2));
        var _ex = _x + lengthdir_x(_len, _a), _ey = _y - 6 + lengthdir_y(_len, _a);
        draw_triangle(_x - 1, _y - 6, _x + 1, _y - 6, _ex, _ey, false);
        draw_triangle(_x, _y - 7, _ex, _ey, _x + lengthdir_x(_len * 0.55, _a + 12), _y - 6 + lengthdir_y(_len * 0.55, _a + 12), false);
    }
    kd_la_r(_x - _s * 0.35, _y - 7, _x + _s * 0.35, _y, kd_la_c(0x7a4a30));
    kd_la_r(_x - _s * 0.35, _y - 7, _x + _s * 0.35, _y - 6, kd_la_c(0xa0663e));
}
function kd_la_flag(_x, _y, _w, _h)
{
    var _sh = _h / 14;
    for (var _i = 0; _i < 14; _i++) kd_la_r(_x, _y + floor(_i * _sh), _x + _w, _y + floor((_i + 1) * _sh), (_i mod 2 == 0) ? kd_la_c(0xcc1f2f) : c_white);
    var _cw = floor(_w * 0.5), _ch = floor(_sh * 8);
    kd_la_r(_x, _y, _x + _cw, _y + _ch, kd_la_c(0x102a7a));
    var _r = _ch * 0.36, _cx = _x + _cw * 0.38, _cy = _y + _ch / 2;
    draw_set_colour(kd_la_c(0xf6c21a)); draw_circle(_cx, _cy, _r, false);
    draw_set_colour(kd_la_c(0x102a7a)); draw_circle(_cx + _r * 0.35, _cy, _r * 0.85, false);
    draw_set_colour(kd_la_c(0xf6c21a)); draw_circle(_cx + _r * 1.25, _cy, max(1, _r * 0.45), false);
}
function kd_la_cat(_x, _y, _col, _fl)
{
    kd_la_r(_x - 4, _y - 4, _x + 3, _y - 1, _col);                // body
    kd_la_r(_x - 4, _y - 1, _x - 3, _y, _col); kd_la_r(_x + 1, _y - 1, _x + 2, _y, _col);
    var _hx = _x + _fl * 4;
    kd_la_r(_hx - 1, _y - 6, _hx + 2, _y - 3, _col);               // head + ears
    kd_la_r(_hx - 1, _y - 7, _hx, _y - 6, _col); kd_la_r(_hx + 1, _y - 7, _hx + 2, _y - 6, _col);
    kd_la_r(_x - _fl * 5, _y - 7, _x - _fl * 5 + 1, _y - 3, _col); // tail
}
function kd_la_door(_x1, _y1, _x2, _y2)
{
    kd_la_r(_x1 - 3, _y1 - 3, _x2 + 3, _y2, kd_la_c(0x59636e));
    kd_la_r(_x1, _y1, _x2, _y2, kd_la_c(0x8a96a0));
    kd_la_r(_x1, _y1, _x2, _y1 + 1, kd_la_c(0xb0bcc6));
    kd_la_r((_x1 + _x2) div 2, _y1, (_x1 + _x2) div 2 + 1, _y2, kd_la_c(0x4a545e));
    kd_la_r((_x1 + _x2) div 2 - 4, _y1 - 8, (_x1 + _x2) div 2 + 4, _y1 - 5, kd_la_c(0x101820));
}
function kd_la_box(_x1, _y1, _x2, _y2, _fill, _edge)
{
    kd_la_r(_x1, _y1, _x2, _y2, _edge);
    kd_la_r(_x1 + 1, _y1 + 1, _x2 - 1, _y2 - 1, _fill);
}
function kd_la_cable(_x1, _y1, _x2, _y2, _sag, _col)
{
    draw_set_colour(_col);
    var _px = _x1, _py = _y1;
    for (var _i = 1; _i <= 12; _i++)
    {
        var _t = _i / 12, _nx = lerp(_x1, _x2, _t), _ny = lerp(_y1, _y2, _t) + sin(_t * pi) * _sag;
        draw_line(_px, _py, _nx, _ny); _px = _nx; _py = _ny;
    }
}

/// the city behind the window (built once into a surface)
function kd_la_build_back()
{
    var _W = room_width, _H = room_height;
    global.kd_la_back = surface_create(_W, _H);
    surface_set_target(global.kd_la_back);
    draw_clear_alpha(c_black, 0);
    var _x1 = KD_LA_WX1, _x2 = KD_LA_WX2, _y1 = KD_LA_WY1, _y2 = KD_LA_WY2;
    draw_rectangle_colour(_x1, _y1, _x2, _y2, kd_la_c(0x0a1520), kd_la_c(0x0a1520), kd_la_c(0x1f4250), kd_la_c(0x1f4250), false);
    random_set_seed(2099);
    kd_la_back_detail_sky();
    // far city: soft blue blocks with a few lit windows
    for (var _x = _x1 - 10; _x < _x2; _x += irandom_range(12, 22))
    {
        var _bw = irandom_range(12, 24), _top = irandom_range(150, 260);
        kd_la_r(max(_x1, _x), _top, min(_x2, _x + _bw), 340, kd_la_c(0x14303c));
        for (var _wy = _top + 4; _wy < 336; _wy += 5) for (var _wx = _x + 2; _wx < _x + _bw - 2; _wx += 4)
            if (_wx > _x1 && _wx < _x2 && random(1) < 0.18) kd_la_r(_wx, _wy, _wx + 2, _wy + 2, choose(kd_la_c(0x4a8a9a), kd_la_c(0x9a8a4a), kd_la_c(0x5a6aa0)));
    }
    // the twin towers
    for (var _t = 0; _t < 2; _t++)
    {
        var _cx = (_t == 0) ? 478 : 530;
        var _tiers = [[340, 210, 13], [210, 160, 11], [160, 128, 9], [128, 106, 6], [106, 94, 3]];
        for (var _i = 0; _i < 5; _i++)
        {
            var _tr = _tiers[_i];
            kd_la_r(_cx - _tr[2], _tr[1], _cx + _tr[2], _tr[0], kd_la_c(0x2a4656));
            kd_la_r(_cx - _tr[2], _tr[1], _cx - _tr[2] + 1, _tr[0], kd_la_c(0x7ab8cc));
            kd_la_r(_cx + _tr[2] - 1, _tr[1], _cx + _tr[2], _tr[0], kd_la_c(0x7ab8cc));
            for (var _wy = _tr[1] + 2; _wy < _tr[0]; _wy += 3) for (var _wx = _cx - _tr[2] + 2; _wx < _cx + _tr[2] - 2; _wx += 3)
                if (random(1) < 0.55) kd_la_r(_wx, _wy, _wx + 1, _wy + 1, (random(1) < 0.7) ? kd_la_c(0xa8e0f0) : kd_la_c(0xf0d890));
        }
        kd_la_r(_cx, 72, _cx + 1, 94, kd_la_c(0xc8e8f0));                       // spire
    }
    kd_la_r(491, 200, 517, 205, kd_la_c(0x7ab8cc));                             // the sky bridge
    // nearer buildings at the sides, with neon
    var _near = [[350, 120, 40], [392, 180, 30], [600, 140, 30], [626, 100, 30]];
    for (var _i = 0; _i < array_length(_near); _i++)
    {
        var _n = _near[_i];
        kd_la_r(_n[0], _n[1], min(_x2, _n[0] + _n[2]), 360, kd_la_c(0x0f212b));
        for (var _wy = _n[1] + 6; _wy < 356; _wy += 6) for (var _wx = _n[0] + 3; _wx < _n[0] + _n[2] - 3; _wx += 5)
            if (_wx < _x2 && random(1) < 0.3) kd_la_r(_wx, _wy, _wx + 2, _wy + 3, kd_la_c(0x3a6a7a));
    }
    kd_la_r(352, 150, 366, 180, kd_la_c(0xa03090)); kd_la_r(396, 196, 402, 222, kd_la_c(0x30c0c0));
    kd_la_r(604, 160, 622, 166, kd_la_c(0xc04080)); kd_la_r(630, 120, 636, 150, kd_la_c(0x40a0e0));
    // monorail tracks + pillars
    kd_la_r(_x1, 228, _x2, 236, kd_la_c(0x233540)); kd_la_r(_x1, 228, _x2, 229, kd_la_c(0x5a7a88));
    kd_la_r(392, 236, 404, 340, kd_la_c(0x1c2c36)); kd_la_r(596, 236, 608, 340, kd_la_c(0x1c2c36));
    kd_la_r(_x1, 330, _x2, 336, kd_la_c(0x1c2c36)); kd_la_r(_x1, 330, _x2, 331, kd_la_c(0x46606c));
    kd_la_back_detail_city();
    // haze at street level
    draw_set_alpha(0.6);
    draw_rectangle_colour(_x1, 340, _x2, _y2, kd_la_c(0x14303a), kd_la_c(0x14303a), kd_la_c(0x0c1a22), kd_la_c(0x0c1a22), false);
    draw_set_alpha(1);
    surface_reset_target();
    randomize();
}

/// the building in front (built once into a surface; the window stays see-through)
function kd_la_build_front()
{
    var _W = room_width, _H = room_height;
    global.kd_la_front = surface_create(_W, _H);
    surface_set_target(global.kd_la_front);
    draw_clear_alpha(c_black, 0);
    // outside + back wall
    kd_la_rh(0, 0, _W, _H, kd_la_c(0x10151b));
    kd_la_rh(36, 34, 846, 432, kd_la_c(0x222932));
    for (var _x = 60; _x < 846; _x += 48) { kd_la_rh(_x, 34, _x + 1, 432, kd_la_c(0x1a2028)); }
    kd_la_rh(36, 220, 846, 221, kd_la_c(0x1a2028)); kd_la_rh(36, 360, 846, 361, kd_la_c(0x1a2028));
    kd_la_front_grain();
    // outside pipes, roof, basement
    for (var _s = 0; _s < 2; _s++)
    {
        var _px = (_s == 0) ? 6 : 852;
        kd_la_r(_px, 0, _px + 6, _H, kd_la_c(0x2e3740)); kd_la_r(_px + 1, 0, _px + 2, _H, kd_la_c(0x4a5660));
        kd_la_r(_px + 12, 0, _px + 16, _H, kd_la_c(0x2a323a));
        for (var _y = 40; _y < _H; _y += 60) kd_la_r(_px - 1, _y, _px + 18, _y + 3, kd_la_c(0x3a4550));
    }
    kd_la_r(0, 8, _W, 14, kd_la_c(0x2e3740)); kd_la_r(0, 9, _W, 10, kd_la_c(0x4a5660));
    kd_la_r(0, 20, _W, 24, kd_la_c(0x2a323a));
    kd_la_r(0, 442, _W, _H, kd_la_c(0x12171d));
    kd_la_r(0, 456, _W, 461, kd_la_c(0x2e3740)); kd_la_r(0, 468, _W, 472, kd_la_c(0x2a323a));
    kd_la_box(282, 446, 310, 474, kd_la_c(0x3a434c), kd_la_c(0x59636e));
    draw_set_colour(kd_la_c(0x1e242a)); draw_circle(296, 460, 9, false);
    // building frame
    kd_la_rh(32, 30, 850, 34, kd_la_c(0x3a4550)); kd_la_r(32, 30, 36, 442, kd_la_c(0x3a4550)); kd_la_r(846, 30, 850, 442, kd_la_c(0x3a4550));
    // ceiling pipes + cables + lights
    kd_la_rh(36, 36, 846, 40, kd_la_c(0x303942));
    kd_la_cable(40, 42, 340, 44, 14, kd_la_c(0x6a2a5a)); kd_la_cable(660, 42, 840, 44, 12, kd_la_c(0x2a5a6a));
    kd_la_cable(40, 168, 330, 170, 10, kd_la_c(0x2a6a3a)); kd_la_cable(560, 168, 840, 170, 10, kd_la_c(0x6a2a3a));
    kd_la_cable(40, 308, 340, 310, 12, kd_la_c(0x5a2a6a)); kd_la_cable(420, 308, 840, 310, 14, kd_la_c(0x2a4a6a));
    kd_la_r(96, 50, 122, 52, kd_la_c(0x7ff0ff)); kd_la_r(740, 50, 770, 52, kd_la_c(0x7ff0ff));
    // the big window frame (mullions in front of the glass)
    kd_la_r(341, 36, 349, 432, kd_la_c(0x3a4550)); kd_la_r(651, 36, 659, 432, kd_la_c(0x3a4550));
    kd_la_r(446, 40, 449, 432, kd_la_c(0x34404a)); kd_la_r(549, 40, 552, 432, kd_la_c(0x34404a));
    kd_la_r(345, 40, 655, 44, kd_la_c(0x3a4550)); kd_la_r(345, 236, 655, 239, kd_la_c(0x34404a));
    // floors
    kd_la_slab(36, 200, 154, 8, 8);  kd_la_slab(570, 846, 154, 8, 8);
    kd_la_slab(36, 386, 284, 12, 10); kd_la_slab(414, 846, 284, 12, 10);
    kd_la_r(0, 432, _W, 442, kd_la_c(0x3e4852)); kd_la_r(0, 432, _W, 433, kd_la_c(0x7a8692));
    for (var _x = 0; _x < _W; _x += 32) kd_la_r(_x, 433, _x + 1, 442, kd_la_c(0x2e363e));
    kd_la_hazard(48, 135, 284); kd_la_hazard(420, 512, 284); kd_la_hazard(574, 668, 154);
    kd_la_r(440, 306, 466, 432, kd_la_c(0x39434d)); kd_la_r(440, 306, 442, 432, kd_la_c(0x55616c));  // pillar under the bridge
    kd_la_r(436, 306, 470, 312, kd_la_c(0x46505b));
    // railings, stairs, ladders
    kd_la_railing(420, 660, 284); kd_la_railing(574, 700, 154);
    kd_la_stairs(322, 284, 190, 154);
    kd_la_stairs(472, 432, 662, 284);
    kd_la_ladder(398, 413, 262, 432); kd_la_ladder(673, 689, 132, 284);
    // ---- top left: the lift, a fan, AC, neon batik panels ----
    kd_la_door(80, 98, 126, 154);
    kd_la_plant(60, 154, 11);
    draw_set_colour(kd_la_c(0x4a5560)); draw_line(160, 40, 160, 56);
    kd_la_r(144, 56, 176, 58, kd_la_c(0x59636e)); kd_la_r(157, 55, 164, 59, kd_la_c(0x7a8692));
    kd_la_box(178, 86, 202, 104, kd_la_c(0x59636e), kd_la_c(0x7a8692));
    for (var _y = 89; _y < 102; _y += 3) kd_la_r(181, _y, 199, _y + 1, kd_la_c(0x3a434c));
    kd_la_box(210, 60, 240, 120, kd_la_c(0x24102e), kd_la_c(0xff4fd8));
    kd_la_box(303, 105, 334, 192, kd_la_c(0x0c2428), kd_la_c(0x3ff0e0));
    for (var _y = 66; _y < 116; _y += 10) { draw_set_colour(kd_la_c(0xc040c0)); draw_triangle(225, _y, 219, _y + 5, 231, _y + 5, false); draw_triangle(225, _y + 10, 219, _y + 5, 231, _y + 5, false); }
    for (var _y = 112; _y < 186; _y += 12) { draw_set_colour(kd_la_c(0x2ab0a8)); draw_triangle(318, _y, 310, _y + 6, 326, _y + 6, false); draw_triangle(318, _y + 12, 310, _y + 6, 326, _y + 6, false); }
    kd_la_plant(262, 134, 12); kd_la_r(244, 134, 282, 138, kd_la_c(0x46505b));
    // ---- middle left: KEDAI KOPI CYBER ----
    kd_la_box(86, 196, 166, 222, kd_la_c(0x0c2430), kd_la_c(0x48d8f0));
    kd_la_r(86, 226, 166, 284, kd_la_c(0x4a535c));
    for (var _y = 228; _y < 284; _y += 3) kd_la_r(86, _y, 166, _y + 1, kd_la_c(0x3a424a));
    kd_la_box(48, 206, 70, 222, kd_la_c(0x59636e), kd_la_c(0x7a8692));
    kd_la_plant(60, 284, 13); kd_la_plant(194, 284, 14); kd_la_plant(226, 284, 11); kd_la_plant(336, 284, 13);
    kd_la_cat(252, 284, kd_la_c(0x8a8a90), 1);
    // ---- street left: MAMAK 2099 ----
    kd_la_box(164, 318, 278, 350, kd_la_c(0x1a0d24), kd_la_c(0xff50c8));
    kd_la_r(167, 340, 275, 341, kd_la_c(0x50ff9a));
    kd_la_flag(282, 326, 36, 22);
    for (var _i = 0; _i < 6; _i++) kd_la_r(128 + _i * 7, 334, 135 + _i * 7, 344, (_i mod 2 == 0) ? kd_la_c(0xc03030) : kd_la_c(0xe8e0d8));
    var _menu = [0x2a6aa0, 0xc06030, 0x3a9a50, 0xa040a0, 0x2a6aa0];
    for (var _i = 0; _i < 5; _i++) kd_la_box(170 + _i * 19, 354, 186 + _i * 19, 374, kd_la_c(_menu[_i]), kd_la_c(0x101418));
    kd_la_r(150, 396, 302, 400, kd_la_c(0x8a6040)); kd_la_r(150, 400, 302, 432, kd_la_c(0x4a3222));
    for (var _x = 154; _x < 300; _x += 16) kd_la_r(_x, 404, _x + 12, 428, kd_la_c(0x5a3d2a));
    draw_set_colour(kd_la_c(0x9aa2aa)); draw_ellipse(158, 386, 176, 396, false); draw_ellipse(182, 388, 198, 396, false);
    kd_la_r(240, 384, 252, 396, kd_la_c(0xc89a50)); kd_la_r(258, 388, 266, 396, kd_la_c(0x6a8aa0));
    var _stool = [0xc03030, 0xc03030, 0x3050c0, 0xc03030, 0x3050c0, 0x3050c0];
    for (var _i = 0; _i < 6; _i++) { var _sx = 138 + _i * 28; kd_la_r(_sx, 418, _sx + 12, 422, kd_la_c(_stool[_i])); kd_la_r(_sx + 2, 422, _sx + 10, 432, kd_la_c(_stool[_i] & 0x7f7f7f)); }
    kd_la_plant(60, 432, 14);
    kd_la_box(48, 326, 72, 342, kd_la_c(0x59636e), kd_la_c(0x7a8692));
    kd_la_plant(470, 432, 13);
    kd_la_cat(384, 432, kd_la_c(0xd08a3a), -1); kd_la_cat(574, 432, kd_la_c(0xd08a3a), 1);
    // ---- top right: the balcony + lounge ----
    kd_la_flag(612, 62, 54, 34);
    kd_la_box(686, 64, 734, 90, kd_la_c(0x24180c), kd_la_c(0xffa030));
    kd_la_r(735, 138, 779, 154, kd_la_c(0x8a2a30)); kd_la_r(735, 130, 741, 154, kd_la_c(0x7a2228)); kd_la_r(773, 130, 779, 154, kd_la_c(0x7a2228));
    kd_la_r(741, 134, 773, 140, kd_la_c(0xa03a40));
    kd_la_box(704, 116, 726, 142, kd_la_c(0x2a5a3a), kd_la_c(0x8a6a40));
    kd_la_r(798, 104, 840, 154, kd_la_c(0x5a3d2a));
    for (var _y = 116; _y < 154; _y += 13) kd_la_r(798, _y, 840, _y + 2, kd_la_c(0x8a6040));
    kd_la_r(804, 106, 814, 116, kd_la_c(0xc89a50)); kd_la_r(820, 120, 834, 129, kd_la_c(0x6a8aa0)); kd_la_r(806, 132, 816, 142, kd_la_c(0xa05050));
    // ---- middle right: LOBI UTAMA + its lift ----
    kd_la_box(704, 194, 766, 212, kd_la_c(0x0c2030), kd_la_c(0x48b8f0));
    kd_la_door(778, 228, 822, 284);
    kd_la_cat(716, 284, kd_la_c(0xd08a3a), 1);
    // ---- street right: KEDAI RUNCIT, KAUNTER ----
    kd_la_box(694, 316, 798, 346, kd_la_c(0x24180c), kd_la_c(0xd8a040));
    kd_la_r(690, 350, 794, 432, kd_la_c(0x2a3038));
    for (var _x = 692; _x < 794; _x += 4) kd_la_r(_x, 350, _x + 1, 432, kd_la_c(0x6a737c));
    for (var _y = 360; _y < 432; _y += 18) kd_la_r(690, _y, 794, _y + 1, kd_la_c(0x6a737c));
    kd_la_box(822, 350, 868, 364, kd_la_c(0x0c2030), kd_la_c(0x48d8f0));
    kd_la_r(812, 400, 846, 432, kd_la_c(0x4a545e)); kd_la_r(812, 400, 846, 402, kd_la_c(0x7a8692));
    kd_la_box(820, 374, 838, 398, kd_la_c(0x5a8aa0), kd_la_c(0x2a323a));
    kd_la_plant(638, 432, 17);
    kd_la_plant(806, 284, 10);
    surface_reset_target();
    kd_la_front_detail_pass();
}

/// lanterns: [x, y-top, string length]
function kd_la_lanterns() { return [[300, 40, 34], [328, 40, 30], [358, 40, 34], [72, 306, 30], [110, 306, 30], [358, 306, 26], [430, 312, 22], [300, 352, 12]]; }

/// Background layer script (set in kd_lobby_build): draws the whole lobby
function kd_lobby_art_draw()
{
    if (event_type != ev_draw || event_number != 0) return;
    // the still art is pixel-drawn offline by tools/lobby_front.py (textures, shading, lighting) -> spr_lobby_back / spr_lobby_front
    var _t = current_time / 1000;
    draw_sprite(spr_lobby_back, 0, 0, 0);
    kd_la_live_window(_t);
    var _x1 = KD_LA_WX1, _x2 = KD_LA_WX2;
    // the monorail sliding across
    var _tx = _x1 - 140 + ((current_time / 30) mod (_x2 - _x1 + 280));
    var _l = max(_x1, _tx), _r = min(_x2, _tx + 120);
    if (_r > _l)
    {
        kd_la_r(_l, 214, _r, 228, kd_la_c(0xc8ccc0));
        kd_la_r(_l, 224, _r, 228, kd_la_c(0x3a4a58));
        for (var _w = _tx + 6; _w < _tx + 114; _w += 8) { var _wl = max(_x1, _w), _wr = min(_x2, _w + 5); if (_wr > _wl) kd_la_r(_wl, 217, _wr, 221, kd_la_c(0xf0c860)); }
        if (_tx + 120 > _x1 && _tx + 120 < _x2) kd_la_r(_tx + 120, 220, min(_x2, _tx + 124), 228, kd_la_c(0xc8ccc0));
    }
    // rain
    draw_set_colour(kd_la_c(0x7fb3c8));
    draw_set_alpha(0.35);
    for (var _i = 0; _i < 70; _i++)
    {
        var _rx = _x1 + ((_i * 53 + floor(current_time / 40)) mod (_x2 - _x1));
        var _ry = KD_LA_WY1 + ((_i * 97 + floor(current_time / 6)) mod (KD_LA_WY2 - KD_LA_WY1 - 8));
        draw_line(_rx, _ry, _rx - 1, _ry + 6);
    }
    // glass: a faint tint and two slanted reflections
    draw_set_colour(kd_la_c(0x5ac8e0));
    draw_set_alpha(0.07);
    draw_rectangle(_x1, KD_LA_WY1, _x2, KD_LA_WY2, false);
    draw_set_alpha(0.05);
    draw_set_colour(c_white);
    draw_triangle(370, 40, 400, 40, 330, 200, false); draw_triangle(560, 40, 575, 40, 520, 160, false);
    draw_set_alpha(1);
    draw_sprite(spr_lobby_front, 0, 0, 0);
    kd_lobby_light_base();     // (scr_kd_lobbylight) night ambient, shadows and light pools
    kd_pond_lobby_door(_t);    // (scr_kd_pond) the way out to the pond, bottom left
    kd_stop_lobby_door(_t);    // (scr_kd_busstop) the way out to the bus stop, bottom right
    kd_la_live_front(_t);
    // lanterns (a little sway + glow)
    var _ln = kd_la_lanterns();
    for (var _i = 0; _i < array_length(_ln); _i++)
    {
        var _lx = _ln[_i][0], _top = _ln[_i][1], _len = _ln[_i][2];
        var _sw = sin(_t * 1.3 + _i) * 1.2, _cx = _lx + _sw, _cy = _top + _len;
        draw_set_colour(kd_la_c(0x2a2a2a)); draw_line(_lx, _top, _cx, _cy - 6);
        gpu_set_blendmode(bm_add);
        draw_set_alpha(0.18 + 0.05 * sin(_t * 3 + _i));
        draw_set_colour(kd_la_c(0xff6a20)); draw_circle(_cx, _cy, 14, false);
        gpu_set_blendmode(bm_normal);
        draw_set_alpha(1);
        draw_set_colour(kd_la_c(0xd83a1a)); draw_ellipse(_cx - 6, _cy - 6, _cx + 6, _cy + 6, false);
        draw_set_colour(kd_la_c(0xff8a3a)); draw_ellipse(_cx - 3, _cy - 6, _cx + 3, _cy + 6, false);
        kd_la_r(_cx - 3, _cy - 8, _cx + 3, _cy - 5, kd_la_c(0xd8a040)); kd_la_r(_cx - 3, _cy + 5, _cx + 3, _cy + 8, kd_la_c(0xd8a040));
    }
    // steam over the mamak pots
    draw_set_colour(c_white);
    for (var _i = 0; _i < 6; _i++)
    {
        var _k = ((_t * 0.6 + _i / 6) mod 1);
        draw_set_alpha(0.25 * (1 - _k));
        draw_circle(167 + (_i mod 2) * 22 + sin(_t * 2 + _i) * 2, 384 - _k * 22, 2 + _k * 3, false);
    }
    draw_set_alpha(1);
    // neon glow (a flicker now and then)
    var _fl = (frac(_t * 0.37) < 0.03) ? 0.3 : 1;
    gpu_set_blendmode(bm_add);
    var _neon = [[210, 60, 240, 120, 0xff4fd8, 1], [303, 105, 334, 192, 0x3ff0e0, 1], [86, 196, 166, 222, 0x48d8f0, 1], [156, 314, 286, 352, 0xff50c8, _fl],
                 [686, 64, 734, 90, 0xffa030, 1], [704, 194, 766, 212, 0x48b8f0, 1], [694, 316, 798, 346, 0xd8a040, 1], [813, 349, 845, 361, 0x48d8f0, 1]];
    for (var _i = 0; _i < array_length(_neon); _i++)
    {
        var _n = _neon[_i];
        draw_set_alpha(0.16 * _n[5]);
        draw_set_colour(kd_la_c(_n[4]));
        draw_roundrect_ext(_n[0] - 5, _n[1] - 5, _n[2] + 5, _n[3] + 5, 8, 8, false);
    }
    draw_set_alpha(0.12); draw_set_colour(kd_la_c(0x7ff0ff));
    draw_rectangle(90, 52, 128, 70, false); draw_rectangle(734, 52, 776, 70, false);
    gpu_set_blendmode(bm_normal);
    draw_set_alpha(1);
    if (_fl < 1) { draw_set_alpha(0.55); draw_set_colour(c_black); draw_rectangle(157, 315, 285, 351, false); draw_set_alpha(1); }
    kd_lobby_light_glow(_t);   // (scr_kd_lobbylight) bloom, window shafts, haze
    draw_set_halign(fa_left); draw_set_valign(fa_top);
    draw_set_colour(c_white);
}

// ================================================================ MORE DETAIL
/// (back surface) the sky + a far skyline layer, before the main city
function kd_la_back_detail_sky()
{
    var _x1 = KD_LA_WX1, _x2 = KD_LA_WX2;
    for (var _i = 0; _i < 60; _i++) { var _sx = irandom_range(_x1, _x2), _sy = irandom_range(46, 160); kd_la_r(_sx, _sy, _sx + 1, _sy + 1, choose(kd_la_c(0x6a8a9a), kd_la_c(0xa0c0d0), kd_la_c(0x40607a))); }
    draw_set_colour(kd_la_c(0x1a3442)); draw_circle(404, 76, 12, false);          // moon behind the clouds
    draw_set_colour(kd_la_c(0x8aa8b4)); draw_circle(404, 76, 8, false);
    draw_set_colour(kd_la_c(0xb8d0d8)); draw_circle(402, 74, 6, false);
    for (var _i = 0; _i < 9; _i++)                                                // cloud streaks
    {
        var _cy = 88 + _i * 9 + irandom(4), _cx = irandom_range(_x1 - 20, _x2 - 40), _cw = irandom_range(40, 110);
        kd_la_r(max(_x1, _cx), _cy, min(_x2, _cx + _cw), _cy + 2, kd_la_c(0x183442));
        kd_la_r(max(_x1, _cx + 8), _cy - 1, min(_x2, _cx + _cw - 12), _cy, kd_la_c(0x1e3e4c));
    }
    for (var _x = _x1; _x < _x2; _x += irandom_range(6, 12))                     // the far skyline
    {
        var _top = irandom_range(230, 290), _bw = irandom_range(6, 14);
        kd_la_r(_x, _top, min(_x2, _x + _bw), 340, kd_la_c(0x102833));
        if (random(1) < 0.4) kd_la_r(_x + 2, _top - 6, _x + 3, _top, kd_la_c(0x102833));      // antennas
        for (var _wy = _top + 3; _wy < 336; _wy += 4) if (random(1) < 0.25) kd_la_r(_x + 2, _wy, _x + 3, _wy + 1, kd_la_c(0x2e5a66));
    }
}
/// (back surface) after the main city: tower crowns, a billboard, street lights
function kd_la_back_detail_city()
{
    for (var _t = 0; _t < 2; _t++)
    {
        var _cx = (_t == 0) ? 478 : 530;
        for (var _y = 214; _y < 340; _y += 14) kd_la_r(_cx - 12, _y, _cx + 13, _y + 1, kd_la_c(0x4a7a8c));   // floor bands
        kd_la_r(_cx - 9, 158, _cx + 10, 160, kd_la_c(0xc8f0ff)); kd_la_r(_cx - 6, 126, _cx + 7, 128, kd_la_c(0xc8f0ff));
        kd_la_r(_cx - 3, 104, _cx + 4, 106, kd_la_c(0xc8f0ff));
    }
    kd_la_box(604, 246, 648, 270, kd_la_c(0x2a0a2a), kd_la_c(0xff4fb0));        // billboard (text drawn live)
    kd_la_r(624, 270, 627, 300, kd_la_c(0x1c2c36));
    for (var _x = KD_LA_WX1 + 6; _x < KD_LA_WX2; _x += 26) { kd_la_r(_x, 342, _x + 1, 356, kd_la_c(0x2a3a44)); kd_la_r(_x - 2, 341, _x + 3, 342, kd_la_c(0xf0d890)); }
    kd_la_r(KD_LA_WX1, 356, KD_LA_WX2, 358, kd_la_c(0x2a3a44));                   // street rail
}
/// (front surface) wall texture, posters, lamps, more props
function kd_la_front_grain()
{
    random_set_seed(4521);
    var _wa = kd_la_c(0x1d232b), _wb = kd_la_c(0x283039);
    repeat (2600)                                                                  // wall grain
    {
        var _x = irandom_range(37, 845), _y = irandom_range(35, 431);
        if (_x >= KD_LA_WX1 && _x < KD_LA_WX2) continue;
        kd_la_r(_x, _y, _x + choose(1, 2), _y + 1, choose(_wa, _wb));
    }
    for (var _x = 60; _x < 846; _x += 48) for (var _y = 50; _y < 430; _y += 60)  // rivets
        if (_x < KD_LA_WX1 || _x >= KD_LA_WX2) kd_la_r(_x - 2, _y, _x - 1, _y + 1, kd_la_c(0x3a434c));
    // grime under the slabs
    for (var _x = 40; _x < 846; _x += irandom_range(5, 14))
    {
        if (_x >= KD_LA_WX1 - 4 && _x < KD_LA_WX2 + 4) continue;
        kd_la_r(_x, 172, _x + 1, 172 + irandom(10), _wa);
        kd_la_r(_x, 306, _x + 1, 306 + irandom(12), _wa);
    }
    randomize();
}
function kd_la_front_detail()
{
    random_set_seed(4522);
    // ceiling light bars on every floor (the glow is drawn live)
    var _lb = [[96, 170], [250, 170], [716, 170], [96, 308], [236, 308], [736, 308]];
    for (var _i = 0; _i < array_length(_lb); _i++) { kd_la_r(_lb[_i][0], _lb[_i][1], _lb[_i][0] + 26, _lb[_i][1] + 2, kd_la_c(0x7ff0ff)); kd_la_r(_lb[_i][0] - 1, _lb[_i][1] - 2, _lb[_i][0] + 27, _lb[_i][1], kd_la_c(0x3a434c)); }
    // CCTV, EXIT sign, KD neon box
    kd_la_r(40, 44, 50, 49, kd_la_c(0xb0b8c0)); kd_la_r(48, 45, 54, 48, kd_la_c(0x59636e)); kd_la_r(42, 40, 44, 44, kd_la_c(0x59636e));
    kd_la_box(130, 70, 152, 80, kd_la_c(0x0a3018), kd_la_c(0x40e070));
    kd_la_box(248, 66, 290, 92, kd_la_c(0x0a2014), kd_la_c(0x5aff8a));
    // vending machine (top left)
    kd_la_r(132, 116, 152, 154, kd_la_c(0xa02030)); kd_la_r(132, 116, 152, 118, kd_la_c(0xd04050));
    kd_la_r(135, 120, 146, 144, kd_la_c(0x1a2a34));
    for (var _y = 122; _y < 142; _y += 5) for (var _x = 136; _x < 145; _x += 3) kd_la_r(_x, _y, _x + 2, _y + 3, choose(kd_la_c(0xe04040), kd_la_c(0x40a0e0), kd_la_c(0xe0c040), kd_la_c(0x40c060)));
    kd_la_r(147, 124, 150, 132, kd_la_c(0x2a2a2a)); kd_la_r(136, 147, 146, 151, kd_la_c(0x101010));
    // KOPI corner: a little table + chairs + cups, a poster, a vent
    kd_la_r(262, 268, 284, 270, kd_la_c(0x8a6040)); kd_la_r(272, 270, 274, 284, kd_la_c(0x4a3222)); kd_la_r(266, 282, 280, 284, kd_la_c(0x4a3222));
    kd_la_r(256, 272, 260, 284, kd_la_c(0x5a3d2a)); kd_la_r(256, 266, 258, 274, kd_la_c(0x5a3d2a));
    kd_la_r(286, 272, 290, 284, kd_la_c(0x5a3d2a)); kd_la_r(288, 266, 290, 274, kd_la_c(0x5a3d2a));
    kd_la_r(266, 264, 269, 268, c_white); kd_la_r(277, 264, 280, 268, kd_la_c(0xc89a50));
    kd_la_box(176, 194, 196, 222, kd_la_c(0x3a2a5a), kd_la_c(0x8a7ab0)); kd_la_r(180, 200, 192, 208, kd_la_c(0xe0c040)); kd_la_r(180, 212, 192, 213, kd_la_c(0xc0c0d0)); kd_la_r(180, 216, 189, 217, kd_la_c(0xc0c0d0));
    kd_la_box(206, 230, 230, 244, kd_la_c(0x2a323a), kd_la_c(0x59636e)); for (var _y = 233; _y < 242; _y += 3) kd_la_r(208, _y, 228, _y + 1, kd_la_c(0x101418));
    // street left: posters, string-light hooks, drinks fridge, glasses on the counter
    kd_la_box(80, 356, 104, 388, kd_la_c(0xd8c8a0), kd_la_c(0x6a5a40)); kd_la_r(84, 360, 100, 372, kd_la_c(0x3a4a5a)); kd_la_r(84, 376, 100, 377, kd_la_c(0x6a5a40)); kd_la_r(84, 380, 96, 381, kd_la_c(0x6a5a40));
    kd_la_box(108, 362, 124, 384, kd_la_c(0xc03a3a), kd_la_c(0x5a1a1a)); kd_la_r(111, 366, 121, 368, kd_la_c(0xf0e0a0)); kd_la_r(111, 372, 121, 380, kd_la_c(0x2a1a1a));
    kd_la_r(306, 376, 336, 432, kd_la_c(0xd8dce0)); kd_la_r(309, 379, 333, 426, kd_la_c(0x2a4a5a));
    for (var _y = 382; _y < 424; _y += 8) { kd_la_r(309, _y + 6, 333, _y + 7, kd_la_c(0x8a9aa4)); for (var _x = 311; _x < 331; _x += 4) kd_la_r(_x, _y, _x + 3, _y + 6, choose(kd_la_c(0xe04040), kd_la_c(0x40c060), kd_la_c(0xe0c040), kd_la_c(0x4080e0), kd_la_c(0xf08030))); }
    kd_la_r(334, 390, 335, 410, kd_la_c(0x8a9aa4));
    for (var _x = 206; _x < 236; _x += 8) { kd_la_r(_x, 390, _x + 4, 396, kd_la_c(0xc8a070)); kd_la_r(_x, 390, _x + 4, 391, c_white); }
    kd_la_r(270, 392, 290, 396, c_white); kd_la_r(274, 389, 286, 392, kd_la_c(0xd8b060));   // roti canai on a plate
    // top right: bench on the balcony, TV + floor lamp + rug in the lounge
    kd_la_r(598, 144, 634, 147, kd_la_c(0x8a6040)); kd_la_r(600, 147, 602, 154, kd_la_c(0x4a3222)); kd_la_r(630, 147, 632, 154, kd_la_c(0x4a3222));
    kd_la_box(742, 98, 784, 122, kd_la_c(0x0a1018), kd_la_c(0x3a434c)); kd_la_r(760, 122, 766, 126, kd_la_c(0x3a434c));
    kd_la_r(788, 120, 790, 154, kd_la_c(0x59636e)); kd_la_r(784, 114, 795, 121, kd_la_c(0xe0c890)); kd_la_r(784, 152, 795, 154, kd_la_c(0x59636e));
    kd_la_r(728, 152, 788, 154, kd_la_c(0x5a2a4a));
    // middle right: info screen + benches
    kd_la_box(716, 222, 762, 252, kd_la_c(0x061420), kd_la_c(0x48b8f0));
    kd_la_r(728, 272, 772, 275, kd_la_c(0x6a7682)); kd_la_r(730, 275, 732, 284, kd_la_c(0x4a545e)); kd_la_r(768, 275, 770, 284, kd_la_c(0x4a545e));
    kd_la_r(728, 264, 772, 266, kd_la_c(0x4a545e));
    // street right: bin, shop shelves behind the grill (redraw the grill on top), a newspaper stand
    kd_la_r(666, 412, 680, 432, kd_la_c(0x2a6a3a)); kd_la_r(664, 410, 682, 413, kd_la_c(0x3a8a4a));
    kd_la_r(690, 350, 794, 432, kd_la_c(0x1a2026));
    for (var _y = 362; _y < 430; _y += 17)
    {
        kd_la_r(694, _y + 12, 790, _y + 14, kd_la_c(0x5a3d2a));
        for (var _x = 696; _x < 788; _x += irandom_range(5, 9)) { var _h = irandom_range(5, 11); kd_la_r(_x, _y + 12 - _h, _x + irandom_range(3, 6), _y + 12, choose(kd_la_c(0xc04040), kd_la_c(0x4080c0), kd_la_c(0xe0c040), kd_la_c(0x40a060), kd_la_c(0xe08030), kd_la_c(0xd0d0d0))); }
    }
    for (var _x = 692; _x < 794; _x += 4) kd_la_r(_x, 350, _x + 1, 432, kd_la_c(0x6a737c));
    for (var _y = 360; _y < 432; _y += 18) kd_la_r(690, _y, 794, _y + 1, kd_la_c(0x6a737c));
    kd_la_r(798, 396, 808, 432, kd_la_c(0x3a5a8a)); for (var _y = 400; _y < 430; _y += 6) kd_la_r(799, _y, 807, _y + 4, kd_la_c(0xd8d8c8));
    // floor speckle
    for (var _i = 0; _i < 300; _i++) { var _x = irandom(room_width), _y = irandom_range(434, 441); kd_la_r(_x, _y, _x + 1, _y + 1, choose(kd_la_c(0x4a545e), kd_la_c(0x343c45))); }
    randomize();
}

/// live extras drawn in the window (after the back surface): blinking tips, flying cars, searchlights
function kd_la_live_window(_t)
{
    var _x1 = KD_LA_WX1, _x2 = KD_LA_WX2;
    gpu_set_blendmode(bm_add);
    for (var _i = 0; _i < 2; _i++)                                                // searchlights
    {
        var _bx = (_i == 0) ? 420 : 590, _a = 90 + sin(_t * 0.5 + _i * 2) * 25;
        var _tx = clamp(_bx + lengthdir_x(300, _a), _x1, _x2), _ty = max(KD_LA_WY1, 340 + lengthdir_y(300, _a));
        draw_set_alpha(0.06); draw_set_colour(kd_la_c(0x9ad8ff));
        draw_triangle(_bx, 340, clamp(_tx - 18, _x1, _x2), _ty, clamp(_tx + 18, _x1, _x2), _ty, false);
    }
    draw_set_alpha(1);
    gpu_set_blendmode(bm_normal);
    var _bl = (frac(_t) < 0.5);                                                    // tower tips blink
    if (_bl) { kd_la_r(478, 70, 479, 72, kd_la_c(0xff3030)); kd_la_r(530, 70, 531, 72, kd_la_c(0xff3030)); }
    for (var _i = 0; _i < 4; _i++)                                                // flying cars
    {
        var _dir = (_i mod 2 == 0) ? 1 : -1, _y = 112 + _i * 26;
        var _span = _x2 - _x1 + 40, _p = (_t * (14 + _i * 5) + _i * 77) mod _span;
        var _cx = (_dir == 1) ? _x1 - 20 + _p : _x2 + 20 - _p;
        if (_cx > _x1 + 2 && _cx < _x2 - 6)
        {
            kd_la_r(_cx, _y, _cx + 5, _y + 2, kd_la_c(0x2a3a48));
            kd_la_r((_dir == 1) ? _cx + 5 : _cx - 1, _y, (_dir == 1) ? _cx + 6 : _cx, _y + 1, kd_la_c(0xfff0b0));
            kd_la_r((_dir == 1) ? _cx - 1 : _cx + 5, _y + 1, (_dir == 1) ? _cx : _cx + 6, _y + 2, kd_la_c(0xff3030));
        }
    }
}

/// live extras over the building: light cones, string lights, TV, info screen, CCTV, puddles, dust, rain outside
function kd_la_live_front(_t)
{
    gpu_set_blendmode(bm_add);
    // string lights over the mamak
    var _cols = [0xff5050, 0xffd040, 0x50ff80, 0x50c0ff, 0xff60e0];
    for (var _i = 0; _i <= 16; _i++)
    {
        var _k = _i / 16, _lx = lerp(126, 336, _k), _ly = lerp(314, 314, _k) + sin(_k * pi) * 10;
        var _on = (floor(_t * 3 + _i * 0.7) mod 3) != 0;
        draw_set_alpha(_on ? 0.5 : 0.15); draw_set_colour(kd_la_c(_cols[_i mod 5])); draw_circle(_lx, _ly + 2, 3, false);
        draw_set_alpha(1); draw_point(_lx, _ly + 2);
    }
    // TV glow, info screen, KD neon
    draw_set_alpha(0.25 + 0.1 * sin(_t * 9)); draw_set_colour(kd_la_c(0x4a90ff)); draw_rectangle(743, 99, 782, 120, false);
    draw_set_alpha(0.15); draw_rectangle(736, 92, 790, 130, false);
    draw_set_alpha(0.12); draw_set_colour(kd_la_c(0x5aff8a)); draw_roundrect_ext(242, 60, 296, 98, 8, 8, false);
    draw_set_alpha(0.1); draw_set_colour(kd_la_c(0xffe0a0)); draw_circle(789, 118, 12, false);             // lamp
    draw_set_alpha(0.1); draw_set_colour(kd_la_c(0xff4fb0)); draw_roundrect_ext(598, 240, 654, 276, 6, 6, false);   // billboard
    // puddles on the street: neon reflections
    var _pd = [[250, 0xff50c8], [420, 0x48d8f0], [600, 0xffa030], [760, 0xd8a040]];
    for (var _i = 0; _i < array_length(_pd); _i++)
    {
        draw_set_alpha(0.18 + 0.08 * sin(_t * 2 + _i)); draw_set_colour(kd_la_c(_pd[_i][1]));
        draw_ellipse(_pd[_i][0] - 16, 434, _pd[_i][0] + 16, 440, false);
    }
    draw_set_alpha(1);
    gpu_set_blendmode(bm_normal);
    // TV picture: bars that shift
    for (var _i = 0; _i < 5; _i++) kd_la_r(746 + _i * 7, 104 + floor(abs(sin(_t * 2 + _i)) * 8), 751 + _i * 7, 118, kd_la_c(choose(0x3a70c0, 0x5aa0e0)));
    // info screen: train times scrolling
    for (var _i = 0; _i < 4; _i++)
    {
        var _ry = 226 + _i * 6;
        kd_la_r(720, _ry, 724, _ry + 3, kd_la_c(0xf0c040));
        kd_la_r(727, _ry, 727 + 12 + ((_i * 7 + floor(_t)) mod 14), _ry + 3, kd_la_c(0x48b8f0));
        kd_la_r(752, _ry, 758, _ry + 3, ((floor(_t * 2) + _i) mod 4 == 0) ? kd_la_c(0x50ff80) : kd_la_c(0x2a5a7a));
    }
    // CCTV + vending lights
    if (frac(_t * 0.8) < 0.5) kd_la_r(51, 46, 53, 48, kd_la_c(0xff2020));
    kd_la_r(150, 124, 151, 125, (frac(_t) < 0.5) ? kd_la_c(0x50ff80) : kd_la_c(0x205030));
    // dust floating in the light
    draw_set_colour(kd_la_c(0xc8f0ff));
    for (var _i = 0; _i < 40; _i++)
    {
        var _dx = 40 + ((_i * 131 + _t * (3 + _i mod 4)) mod 800), _dy = 50 + ((_i * 71 + sin(_t + _i) * 6 + _t * 2) mod 380);
        if (_dx >= KD_LA_WX1 && _dx < KD_LA_WX2) continue;
        draw_set_alpha(0.3 + 0.3 * sin(_t * 2 + _i)); draw_point(_dx, _dy);
    }
    // rain outside the walls
    draw_set_colour(kd_la_c(0x7fb3c8)); draw_set_alpha(0.3);
    for (var _i = 0; _i < 24; _i++)
    {
        var _rx = (_i < 12) ? (_i * 7 + floor(current_time / 60)) mod 30 : 850 + (_i * 7 + floor(current_time / 60)) mod 29;
        var _ry = (_i * 89 + floor(current_time / 5)) mod 440;
        draw_line(_rx, _ry, _rx - 1, _ry + 6);
    }
    draw_set_alpha(1);
}

/// (after the front surface is built) the detail pass draws straight into it - it needs to read the wall colour back
function kd_la_front_detail_pass()
{
    surface_set_target(global.kd_la_front);
    kd_la_front_detail();
    surface_reset_target();
}
