/// FISHING at TAMAN NEON (rm_pond, scr_kd_pond): off the pier (x KD_FISH_X1..KD_FISH_X2, water from y KD_FISH_WY). Stand on the
/// pier and press E (or the touch USE button) to cast your rod. Wait for the bite - the bobber dips and a
/// "!" pops up - then press E in time to reel the fish in. Online: the others see your rod, line, bobber and catch
/// ({t:"fi", r, s, bx, by, k} - k = the fish caught), and the chat says what you caught.
///   kd_fish_step()        obj_game Step (the lobby only)
///   kd_fish_draw()        obj_game Draw End: your rod + line + bobber + a fish flying out
///   kd_fish_rod_draw(..)  draws one rod (yours or another player's, from kd_net_draw)
///   kd_fish_prompt()      obj_game Draw GUI: the E prompt text

#macro KD_FISH_X1 128      // (the robot fishes further left)
#macro KD_FISH_X2 440
#macro KD_FISH_WY 206          // the water surface
#macro KD_FISH_BITE_WIN 55     // steps you have to press E once it bites

/// [name, colour, min cm, max cm, weight (how common), exp, rarity label]
function kd_fish_list()
{
    static _l = [
        ["Ikan Keli",   make_colour_rgb(120, 110, 90),  20, 45, 30, 5,  "COMMON"],
        ["Tilapia",     make_colour_rgb(150, 160, 170), 15, 35, 30, 5,  "COMMON"],
        ["Old Boot",    make_colour_rgb(90, 70, 50),    25, 30, 12, 1,  "JUNK"],
        ["Ikan Patin",  make_colour_rgb(190, 200, 210), 30, 70, 16, 10, "UNCOMMON"],
        ["Siakap",      make_colour_rgb(170, 190, 150), 30, 80, 14, 10, "UNCOMMON"],
        ["Neon Tetra",  make_colour_rgb(80, 230, 255),  3,  6,  9,  15, "RARE"],
        ["Arowana",     make_colour_rgb(255, 200, 70),  50, 90, 5,  30, "EPIC"],
        ["Cyber Carp",  make_colour_rgb(255, 80, 200),  40, 99, 3,  50, "LEGENDARY"],
    ];
    return _l;
}
function kd_fish_pick()
{
    var _l = kd_fish_list(), _tot = 0;
    for (var _i = 0; _i < array_length(_l); _i++) _tot += _l[_i][4];
    var _r = random(_tot);
    for (var _i = 0; _i < array_length(_l); _i++) { _r -= _l[_i][4]; if (_r < 0) return _i; }
    return 0;
}
function kd_fish_rcol(_lab)
{
    switch (_lab)
    {
        case "JUNK":      return make_colour_rgb(150, 150, 160);
        case "UNCOMMON":  return make_colour_rgb(110, 230, 120);
        case "RARE":      return make_colour_rgb(90, 200, 255);
        case "EPIC":      return make_colour_rgb(200, 120, 255);
        case "LEGENDARY": return make_colour_rgb(255, 200, 60);
    }
    return make_colour_rgb(220, 225, 235);
}

/// s: 0 idle, 1 cast (the bobber flying), 2 waiting, 3 BITE, 4 caught (fish flying to you), 5 got away
function kd_fish_state()
{
    if (!variable_global_exists("kd_fish")) global.kd_fish = { s : 0, t : 0, wait : 0, bx : 0, by : 0, k : -1, cm : 0, fx : 0, fy : 0 };
    return global.kd_fish;
}
/// can you fish where you stand?
function kd_fish_spot(_p)
{
    return room == rm_pond && instance_exists(_p) && _p.on_ground && _p.y >= 192 && _p.y <= 198 && _p.x > KD_FISH_X1 + 14 && _p.x < KD_FISH_X2 - 14;
}
function kd_fish_send(_f)
{
    if (!variable_global_exists("kd_net") || !global.kd_net.on) return;
    kd_net_send({ t : "fi", r : kd_net_room(), s : _f.s, bx : round(_f.bx), by : round(_f.by), k : _f.k, cm : _f.cm });
}
function kd_fish_set(_f, _s) { _f.s = _s; _f.t = 0; kd_fish_send(_f); }

function kd_fish_step()
{
    var _f = kd_fish_state();
    global.kd_fish_hide = (_f.s > 0 && _f.s < 4);
    if (room != rm_pond) { if (_f.s != 0) kd_fish_set(_f, 0); global.kd_fish_hide = false; return; }
    _f.t += 1;
    var _p = instance_exists(obj_player) ? instance_find(obj_player, 0) : noone;
    if (_p == noone) return;
    var _busy = global.ui_block || (variable_instance_exists(id, "chat_typing") && chat_typing);
    // walking off, jumping or getting hit reels the line in
    if (_f.s >= 1 && _f.s <= 3 && (!kd_fish_spot(_p) || abs(_p.hsp) > 0.3)) { kd_fish_set(_f, 0); return; }
    switch (_f.s)
    {
        case 0:
            if (!_busy && kd_fish_spot(_p) && (!variable_instance_exists(id, "near_station") || near_station == noone) && kd_use_pressed())
            {
                _f.bx = clamp(_p.x + _p.facing * 30, KD_FISH_X1 + 6, 428);
                _f.by = KD_FISH_WY + 2;
                _f.k = -1; _f.wait = irandom_range(120, 360);
                kd_fish_set(_f, 1);
                kd_sfx_p(snd_dash, 1.4, 0.05, 0.5);
            }
            break;
        case 1:
            if (_f.t >= 20) { kd_fish_set(_f, 2); kd_sfx_p(snd_land, 1.8, 0.1, 0.35); kd_fish_splash(_f.bx, KD_FISH_WY, 6); }
            break;
        case 2:
            if (!_busy && kd_use_pressed()) { kd_fish_set(_f, 0); kd_sfx_p(snd_holster, 1.3, 0.05, 0.4); break; }   // reel in early
            if (_f.t >= _f.wait) { kd_fish_set(_f, 3); kd_sfx_p(snd_ui_click, 0.7, 0.05, 0.8); kd_fish_splash(_f.bx, KD_FISH_WY, 4); }
            break;
        case 3:
            if (!_busy && kd_use_pressed())
            {
                var _l = kd_fish_list(), _k = kd_fish_pick(), _e = _l[_k];
                _f.k = _k; _f.cm = irandom_range(_e[2], _e[3]);
                _f.fx = _f.bx; _f.fy = KD_FISH_WY;
                kd_fish_set(_f, 4);
                kd_fish_splash(_f.bx, KD_FISH_WY, 10);
                kd_sfx(snd_pickup);
                var _col = kd_fish_rcol(_e[6]);
                kd_toast(_e[6] + ": " + _e[0] + " " + string(_f.cm) + " cm  +" + string(_e[5]) + " EXP", _col, _e[6] == "EPIC" || _e[6] == "LEGENDARY");
                kd_add_exp(_e[5], "Fishing");
                if (!variable_global_exists("kd_fish_count")) global.kd_fish_count = 0;
                global.kd_fish_count += 1;
            }
            else if (_f.t >= KD_FISH_BITE_WIN)
            {
                kd_fish_set(_f, 5);
                kd_toast("MISSED  It got away...", make_colour_rgb(150, 160, 180), false, true);
            }
            break;
        case 4: if (_f.t >= 40) kd_fish_set(_f, 0); break;
        case 5: if (_f.t >= 20) kd_fish_set(_f, 0); break;
    }
}

// ---------------------------------------------------------------- water + splashes
function kd_fish_splash(_x, _y, _n)
{
    if (!variable_global_exists("kd_fish_drops")) global.kd_fish_drops = [];
    repeat (_n) array_push(global.kd_fish_drops, { x : _x + random_range(-3, 3), y : _y, vx : random_range(-1, 1), vy : random_range(-2.4, -0.8), t : 0 });
}

// ---------------------------------------------------------------- the rod, line, bobber, a fish
/// one fish drawn as pixels (a body, a tail, an eye), _dir 1 = facing right
function kd_fish_sprite(_x, _y, _k, _ang)
{
    var _e = kd_fish_list()[_k], _c = _e[1];
    if (_e[0] == "Old Boot")
    {
        kd_la_r(_x - 4, _y - 5, _x + 1, _y + 2, _c); kd_la_r(_x - 4, _y, _x + 5, _y + 3, _c);
        kd_la_r(_x - 4, _y + 3, _x + 5, _y + 4, make_colour_rgb(40, 30, 20));
        return;
    }
    var _s = (_e[3] > 60) ? 1.4 : ((_e[3] < 10) ? 0.7 : 1);
    var _dx = lengthdir_x(1, _ang), _dy = lengthdir_y(1, _ang);
    draw_set_colour(_c);
    draw_ellipse(_x - 6 * _s, _y - 3 * _s, _x + 6 * _s, _y + 3 * _s, false);
    draw_triangle(_x - 5 * _s, _y, _x - 10 * _s, _y - 4 * _s, _x - 10 * _s, _y + 4 * _s, false);
    draw_set_colour(merge_colour(_c, c_white, 0.45)); draw_line(_x - 4 * _s, _y - 2 * _s, _x + 4 * _s, _y - 2 * _s);
    draw_set_colour(c_black); draw_point(_x + 4 * _s, _y - 1);
    if (_e[6] == "RARE" || _e[6] == "LEGENDARY" || _e[6] == "EPIC")
    {
        gpu_set_blendmode(bm_add); draw_set_alpha(0.3); draw_set_colour(_c);
        draw_circle(_x, _y, 10 * _s, false); gpu_set_blendmode(bm_normal); draw_set_alpha(1);
    }
}

/// a rod held by a player standing at (_px, _py) facing _fc, in state _s with its bobber at (_bx, _by), _t steps in
function kd_fish_rod_draw(_px, _py, _fc, _s, _bx, _by, _t, _k)
{
    if (_s <= 0) return;
    var _hx = _px + _fc * 5, _hy = _py - 15;                         // the hands
    var _bend = (_s == 3) ? 6 + sin(_t * 0.9) * 3 : ((_s == 4) ? 8 : 0);
    var _tx = _hx + _fc * 20, _ty = _hy - 16 + _bend;                // the rod tip (bends when a fish pulls)
    if (_s == 1) { var _k1 = min(1, _t / 8); _tx = _hx + _fc * lerp(-10, 20, _k1); _ty = _hy - lerp(22, 16, _k1); }   // the cast swing
    // the rod: a dark handle, a lighter tapering blank, a reel
    draw_set_colour(make_colour_rgb(40, 30, 26)); draw_line_width(_hx, _hy, lerp(_hx, _tx, 0.3), lerp(_hy, _ty, 0.3), 2);
    draw_set_colour(make_colour_rgb(200, 180, 120)); draw_line(lerp(_hx, _tx, 0.3), lerp(_hy, _ty, 0.3), _tx, _ty);
    kd_la_r(_hx + _fc * 3 - 1, _hy - 3, _hx + _fc * 3 + 2, _hy, make_colour_rgb(160, 170, 190));
    // where the bobber is
    var _cx = _bx, _cy = _by;
    if (_s == 1) { var _k2 = min(1, _t / 20); _cx = lerp(_tx, _bx, _k2); _cy = lerp(_ty, _by, _k2) - sin(_k2 * pi) * 26; }
    else if (_s == 2) _cy = _by + round(sin(_t * 0.12));
    else if (_s == 3) _cy = _by + 3 + round(sin(_t * 0.8) * 2);
    else if (_s >= 4) { _cx = lerp(_bx, _tx, min(1, _t / 14)); _cy = lerp(_by, _ty, min(1, _t / 14)); }
    // the line: a gentle sag
    draw_set_colour(make_colour_rgb(210, 220, 235)); draw_set_alpha(0.75);
    var _sag = (_s == 3 || _s == 4) ? 2 : 10, _lx = _tx, _ly = _ty;
    for (var _i = 1; _i <= 8; _i++)
    {
        var _k3 = _i / 8, _nx = lerp(_tx, _cx, _k3), _ny = lerp(_ty, _cy, _k3) + sin(_k3 * pi) * _sag;
        draw_line(_lx, _ly, _nx, _ny); _lx = _nx; _ly = _ny;
    }
    draw_set_alpha(1);
    // the bobber: red top, white bottom (and the fish on the hook once caught)
    if (_s == 4 && _k >= 0) kd_fish_sprite(_cx, _cy + 6, _k, 270);
    else if (_s != 5)
    {
        kd_la_r(_cx - 1, _cy - 2, _cx + 2, _cy, make_colour_rgb(240, 60, 60));
        kd_la_r(_cx - 1, _cy, _cx + 2, _cy + 2, c_white);
        if (_s == 2 && (_t div 30) mod 3 == 0) { draw_set_colour(make_colour_rgb(110, 170, 240)); draw_set_alpha(0.6); draw_ellipse(_cx - 5, _cy + 1, _cx + 6, _cy + 3, true); draw_set_alpha(1); }
    }
    // BITE: a "!" over the player
    if (_s == 3 && (_t div 6) mod 2 == 0)
    {
        kd_la_r(_px - 1, _py - 46, _px + 2, _py - 38, make_colour_rgb(255, 220, 60));
        kd_la_r(_px - 1, _py - 36, _px + 2, _py - 33, make_colour_rgb(255, 220, 60));
    }
}

/// (Draw End) your rod, the splashes
function kd_fish_draw()
{
    if (room != rm_pond) return;
    var _f = kd_fish_state();
    if (instance_exists(obj_player))
    {
        var _p = instance_find(obj_player, 0);
        kd_fish_rod_draw(round(_p.x), round(_p.y), _p.facing, _f.s, _f.bx, _f.by, _f.t, _f.k);
    }
    if (variable_global_exists("kd_fish_drops"))
    {
        draw_set_colour(make_colour_rgb(140, 190, 255));
        for (var _i = array_length(global.kd_fish_drops) - 1; _i >= 0; _i--)
        {
            var _d = global.kd_fish_drops[_i];
            _d.x += _d.vx; _d.y += _d.vy; _d.vy += 0.15; _d.t += 1;
            if (_d.y > KD_FISH_WY + 1 || _d.t > 60) { array_delete(global.kd_fish_drops, _i, 1); continue; }
            draw_point(round(_d.x), round(_d.y));
        }
    }
}

/// the E prompt (empty = none)
function kd_fish_prompt()
{
    if (room != rm_pond || !instance_exists(obj_player)) return "";
    var _f = kd_fish_state();
    switch (_f.s)
    {
        case 0: return kd_fish_spot(instance_find(obj_player, 0)) ? "Fish" : "";
        case 2: return "Reel in";
        case 3: return "REEL IT IN!";
    }
    return "";
}

/// (net) someone's fishing message
function kd_fish_net(_o, _m)
{
    var _s = _m[$ "s"] ?? 0;
    if (!variable_struct_exists(_o, "fi")) _o.fi = { s : 0, t : 0, bx : 0, by : 0, k : -1 };
    _o.fi.s = _s; _o.fi.t = 0; _o.fi.bx = _m[$ "bx"] ?? 0; _o.fi.by = _m[$ "by"] ?? 0; _o.fi.k = _m[$ "k"] ?? -1;
    if (_s == 1 || _s == 4) kd_fish_splash(_o.fi.bx, KD_FISH_WY, (_s == 4) ? 8 : 4);
    if (_s == 4 && _o.fi.k >= 0 && _o.fi.k < array_length(kd_fish_list()))
    {
        var _e = kd_fish_list()[_o.fi.k];
        kd_chat_add("", _o.n + " caught a " + _e[0] + " (" + string(_m[$ "cm"] ?? 0) + " cm)!", kd_fish_rcol(_e[6]));
    }
}
