/// scr_kd_boss_intro - the cinematic boss introduction banner ("system breach" style)
///
/// Dark bars close in to a slightly tilted green terminal band across the middle of the screen (scrolling stripes,
/// scanlines, neon edges). The name is typed in letter by letter with a blinking cursor (a small RGB glitch while
/// typing), a "> WARNING" tag sits above it, and an outlined portrait of the boss is on the right. A light
/// squash & stretch when things land, then it all slides away. About 2 seconds.
/// The player can't move or shoot while it shows.
///
///     kd_boss_intro_start("TITAN", "STEEL", spr_robot_head, 0, [[20, 46], [40, 46]], KD_ROBOT_NEON, "> SYSTEM THREAT DETECTED");
///
/// Called by the robot boss when it lands for the first time (scr_kd_robot, state "enter").
/// obj_game steps it (kd_boss_intro_step) and draws it over the HUD (kd_boss_intro_draw_gui).

#macro KD_BI_LENGTH     125                             // frames on screen (60 = 1 second)
#macro KD_BI_IN         16                              // frames to slide in
#macro KD_BI_OUT        18                              // frames to slide out
#macro KD_BI_TILT       4                               // the band's tilt in degrees (it slopes down to the right)
#macro KD_BI_BAND_Y     360                             // the band's centre height (GUI px, the GUI is 1280 x 720)
#macro KD_BI_BAND_H     210                             // band thickness
#macro KD_BI_BAR_H      360                             // letterbox bars: 360 = they close all the way to the band (full cover)
#macro KD_BI_SQUASH     0.14                            // squash & stretch strength (0 = off)
#macro KD_BI_BAND_COL   make_colour_rgb(14, 46, 28)     // dark green band
#macro KD_BI_STRIPE     make_colour_rgb(22, 66, 38)     // the scrolling stripes on it
#macro KD_BI_EDGE       make_colour_rgb(150, 255, 90)   // neon green edges / text glow
#macro KD_BI_BAR_COL    make_colour_rgb(8, 14, 10)      // the bars
#macro KD_BI_SHADOW     make_colour_rgb(6, 28, 14)      // the name's drop shadow
#macro KD_BI_TEXT_H     68                              // height of one line of the name
#macro KD_BI_PORTRAIT   3.4                             // portrait scale

global.kd_boss_intro = -1;      // -1 = off, otherwise the intro struct

/// start the banner. _eyes = glow points in the sprite's own pixels (or []), _eye_col = their colour,
/// _tag = the small line above the name (optional)
function kd_boss_intro_start(_line1, _line2, _spr, _frame, _eyes, _eye_col, _tag = "> SYSTEM THREAT DETECTED")
{
    global.kd_boss_intro = { t : 0, l1 : _line1, l2 : _line2, spr : _spr, fr : _frame, eyes : _eyes, ec : _eye_col, tag : _tag };
    // (no ominous sting any more - the intro plays silently; sounds/snd_boss is kept in case it comes back)
}

function kd_boss_intro_active() { return is_struct(global.kd_boss_intro); }

/// the player can't move until the banner starts sliding out
function kd_boss_intro_blocks() { return kd_boss_intro_active() && global.kd_boss_intro.t < KD_BI_LENGTH - KD_BI_OUT; }

function kd_boss_intro_step()
{
    if (!kd_boss_intro_active()) return;
    var _b = global.kd_boss_intro;
    _b.t += 1;
    if (_b.t == KD_BI_IN) kd_shake(2);                              // the band slams in
    if (_b.t >= KD_BI_LENGTH) global.kd_boss_intro = -1;
}

// easing helpers (0..1)
function kd_bi_ease_out_back(_k) { var _c = 0.8; _k -= 1; return 1 + (_c + 1) * _k * _k * _k + _c * _k * _k; }
function kd_bi_ease_in(_k) { return _k * _k * _k; }

/// squash & stretch: the y scale of something that slams in at frame _land (x scale = 1 / this).
/// Thin and long while it whips in, squashed flat on impact, then it wobbles back to 1.
function kd_bi_squash(_t, _land)
{
    var _s = KD_BI_SQUASH;
    if (_t < _land) return 1 - _s * clamp(1 - _t / _land, 0, 1);                    // stretched while flying in
    var _k = _t - _land;
    return 1 - _s * sin(_k * 0.55) * exp(-_k * 0.11);                               // squash, overshoot, settle
}

/// a point on the tilted band: _u = along it, _v = across it (down = +), from (_cx, _cy)
function kd_bi_pt(_cx, _cy, _u, _v)
{
    var _a = -KD_BI_TILT;
    return [_cx + lengthdir_x(_u, _a) + lengthdir_x(_v, _a - 90), _cy + lengthdir_y(_u, _a) + lengthdir_y(_v, _a - 90)];
}

/// a filled quad on the band, corners given in band coordinates
function kd_bi_quad(_cx, _cy, _u0, _v0, _u1, _v1, _u2, _v2, _u3, _v3, _col, _alpha)
{
    var _a = kd_bi_pt(_cx, _cy, _u0, _v0), _b = kd_bi_pt(_cx, _cy, _u1, _v1);
    var _c = kd_bi_pt(_cx, _cy, _u2, _v2), _d = kd_bi_pt(_cx, _cy, _u3, _v3);
    draw_primitive_begin(pr_trianglestrip);
    draw_vertex_colour(_a[0], _a[1], _col, _alpha);
    draw_vertex_colour(_b[0], _b[1], _col, _alpha);
    draw_vertex_colour(_c[0], _c[1], _col, _alpha);
    draw_vertex_colour(_d[0], _d[1], _col, _alpha);
    draw_primitive_end();
}

/// text with a black outline + drop shadow, tilted with the band
function kd_bi_text(_x, _y, _s, _sx, _sy, _col, _ang)
{
    var _o = max(1, min(_sx, _sy) * 0.8);
    draw_set_colour(KD_BI_SHADOW);
    draw_text_transformed(_x + _o * 2, _y + _o * 3, _s, _sx, _sy, _ang);
    draw_set_colour(c_black);
    for (var _ox = -1; _ox <= 1; _ox++) for (var _oy = -1; _oy <= 1; _oy++)
        if (_ox != 0 || _oy != 0) draw_text_transformed(_x + _ox * _o, _y + _oy * _o, _s, _sx, _sy, _ang);
    draw_set_colour(_col);
    draw_text_transformed(_x, _y, _s, _sx, _sy, _ang);
}

function kd_boss_intro_draw_gui()
{
    if (!kd_boss_intro_active()) return;
    var _b = global.kd_boss_intro;
    var _t = _b.t;
    var _W = 1280, _H = 720;
    var _ang = -KD_BI_TILT;
    // squash & stretch (y scale; x scale = 1 / it): band lands first, the name a moment later, the portrait last
    var _out0 = clamp((_t - (KD_BI_LENGTH - KD_BI_OUT)) / KD_BI_OUT, 0, 1);
    var _ex_s = 1 - 0.5 * _out0;                            // stretched thin again as it leaves
    var _syb = kd_bi_squash(_t, KD_BI_IN) * _ex_s;
    var _syt = kd_bi_squash(_t, KD_BI_IN + 4) * _ex_s;
    var _syp = kd_bi_squash(_t, KD_BI_IN + 8) * _ex_s;
    var _hh = KD_BI_BAND_H / 2 * _syb;

    // how far in: 0 -> 1 on the way in, 1 -> 0 on the way out
    var _out = clamp((_t - (KD_BI_LENGTH - KD_BI_OUT)) / KD_BI_OUT, 0, 1);
    var _bars = clamp(_t / 10, 0, 1) * (1 - kd_bi_ease_in(_out));
    var _band_in = kd_bi_ease_out_back(clamp(_t / KD_BI_IN, 0, 1));
    var _port_in = kd_bi_ease_out_back(clamp((_t - 8) / KD_BI_IN, 0, 1));
    var _leave = kd_bi_ease_in(_out) * 1700;               // everything flies off to the right at the end

    // ---- letterbox bars that close in until they meet the band (the whole screen is covered)
    var _bh = KD_BI_BAR_H * _bars;
    if (_bh >= 1)
    {
        draw_set_colour(KD_BI_BAR_COL);
        draw_rectangle(0, 0, _W, _bh, false);
        draw_rectangle(0, _H - _bh, _W, _H, false);
    }
    if (_bh >= 1 && _bars > 0.05)
    {
        draw_set_alpha(0.6 * _bars);
        draw_set_colour(KD_BI_EDGE);
        draw_rectangle(0, _bh - 2, _W, _bh, false);
        draw_rectangle(0, _H - _bh, _W, _H - _bh + 2, false);
        draw_set_alpha(1);
    }

    // ---- the tilted terminal band across the middle (whips in from the left)
    var _cx = _W / 2 - (1 - _band_in) * 1600 + _leave;
    var _cy = KD_BI_BAND_Y;
    kd_bi_quad(_cx, _cy, -1100, -_hh, 1100, -_hh, -1100, _hh, 1100, _hh, KD_BI_BAND_COL, 0.94);
    // scrolling hazard stripes (slanted, moving right)
    var _scroll = (_t * 3) mod 60;
    for (var _u = -1140; _u < 1100; _u += 60)
    {
        var _s0 = _u + _scroll;
        kd_bi_quad(_cx, _cy, _s0 + 20, -_hh, _s0 + 42, -_hh, _s0, _hh, _s0 + 22, _hh, KD_BI_STRIPE, 0.55);
    }
    // scanlines
    for (var _v = -_hh + 2; _v < _hh; _v += 4) kd_bi_quad(_cx, _cy, -1100, _v, 1100, _v, -1100, _v + 1, 1100, _v + 1, c_black, 0.18);
    // neon edges, top and bottom (with a dim inner line)
    kd_bi_quad(_cx, _cy, -1100, -_hh - 3, 1100, -_hh - 3, -1100, -_hh + 1, 1100, -_hh + 1, KD_BI_EDGE, 1);
    kd_bi_quad(_cx, _cy, -1100, _hh - 1, 1100, _hh - 1, -1100, _hh + 3, 1100, _hh + 3, KD_BI_EDGE, 1);
    kd_bi_quad(_cx, _cy, -1100, -_hh + 6, 1100, -_hh + 6, -1100, -_hh + 7, 1100, -_hh + 7, KD_BI_EDGE, 0.35);
    kd_bi_quad(_cx, _cy, -1100, _hh - 7, 1100, _hh - 7, -1100, _hh - 6, 1100, _hh - 6, KD_BI_EDGE, 0.35);

    // ---- the text: a blinking "> WARNING" tag, then the name TYPED in letter by letter with a cursor
    draw_set_font(KD_FONT_TITLE);
    draw_set_halign(fa_left);
    draw_set_valign(fa_middle);
    var _sc = KD_BI_TEXT_H / max(1, string_height("A"));
    var _tx = _cx - _W / 2;                                 // the text rides on the band
    // tag
    if ((_t div 10) mod 2 == 0 || _t > KD_BI_IN + 40)
    {
        var _tg = kd_bi_pt(_W / 2 + _tx, _cy, -500, (-KD_BI_BAND_H / 2 + 18) * _syt);
        kd_bi_text(_tg[0], _tg[1], _b.tag, _sc * 0.3 / _syt, _sc * 0.3 * _syt, KD_BI_EDGE, _ang);
    }
    // name (typed)
    var _typed = max(0, (_t - (KD_BI_IN + 2)) div 2);
    var _n1 = min(_typed, string_length(_b.l1));
    var _n2 = clamp(_typed - string_length(_b.l1), 0, string_length(_b.l2));
    var _lines = [string_copy(_b.l1, 1, _n1), string_copy(_b.l2, 1, _n2)];
    var _done = (_n2 >= string_length(_b.l2));
    for (var i = 0; i < 2; i++)
    {
        var _q = kd_bi_pt(_W / 2 + _tx, _cy, -500 + i * 26, (-26 + i * KD_BI_TEXT_H) * _syt);
        var _sx = _sc / _syt, _sy = _sc * _syt;
        // RGB glitch: for a moment after each letter, red / cyan copies jump around
        var _gl = !_done && irandom(3) == 0;          // only while typing
        if (_gl && _lines[i] != "")
        {
            gpu_set_blendmode(bm_add);
            draw_set_colour(make_colour_rgb(255, 40, 60));
            draw_text_transformed(_q[0] - irandom_range(3, 7), _q[1] + irandom_range(-2, 2), _lines[i], _sx, _sy, _ang);
            draw_set_colour(make_colour_rgb(40, 220, 255));
            draw_text_transformed(_q[0] + irandom_range(3, 7), _q[1] + irandom_range(-2, 2), _lines[i], _sx, _sy, _ang);
            gpu_set_blendmode(bm_normal);
        }
        kd_bi_text(_q[0], _q[1], _lines[i], _sx, _sy, c_white, _ang);
        // the blinking block cursor after the last typed letter
        var _here = (i == 0 && _n2 == 0) || (i == 1 && _n2 > 0);
        if (_here && (_t div 8) mod 2 == 0)
        {
            var _cw = string_width(_lines[i]) * _sx + 6;
            var _c0 = kd_bi_pt(_q[0], _q[1], _cw, -KD_BI_TEXT_H * 0.4);
            var _c1 = kd_bi_pt(_q[0], _q[1], _cw + KD_BI_TEXT_H * 0.45, KD_BI_TEXT_H * 0.4);
            draw_set_colour(KD_BI_EDGE);
            draw_primitive_begin(pr_trianglestrip);
            var _c2 = kd_bi_pt(_q[0], _q[1], _cw + KD_BI_TEXT_H * 0.45, -KD_BI_TEXT_H * 0.4);
            var _c3 = kd_bi_pt(_q[0], _q[1], _cw, KD_BI_TEXT_H * 0.4);
            draw_vertex(_c0[0], _c0[1]); draw_vertex(_c2[0], _c2[1]); draw_vertex(_c3[0], _c3[1]); draw_vertex(_c1[0], _c1[1]);
            draw_primitive_end();
        }
    }

    // ---- the portrait on the right: neon outer outline, black inner outline, the sprite, glowing eyes
    if (sprite_exists(_b.spr))
    {
        var _ps = KD_BI_PORTRAIT;
        var _psx = _ps / _syp, _psy = _ps * _syp;                               // squash & stretch
        var _pp = kd_bi_pt(_W / 2 + (1 - _port_in) * 900 + _leave, _cy, 360, 0);
        var _sw = sprite_get_width(_b.spr), _shh = sprite_get_height(_b.spr);
        var _dx = (sprite_get_xoffset(_b.spr) - _sw / 2) * _psx;
        var _dy = (sprite_get_yoffset(_b.spr) - _shh / 2) * _psy - 4 * _ps;   // pokes up out of the band
        var _o = kd_bi_pt(_pp[0], _pp[1], _dx, _dy);
        var _px = _o[0], _py = _o[1] + ((_t div 8) mod 2) * 2;                 // a retro 2-frame bob
        gpu_set_fog(true, KD_BI_EDGE, 0, 1);
        for (var _a2 = 0; _a2 < 360; _a2 += 45) draw_sprite_ext(_b.spr, _b.fr, _px + lengthdir_x(_ps * 2, _a2), _py + lengthdir_y(_ps * 2, _a2), _psx, _psy, _ang, c_white, 1);
        gpu_set_fog(true, c_black, 0, 1);
        for (var _a3 = 0; _a3 < 360; _a3 += 45) draw_sprite_ext(_b.spr, _b.fr, _px + lengthdir_x(_ps, _a3), _py + lengthdir_y(_ps, _a3), _psx, _psy, _ang, c_white, 1);
        gpu_set_fog(false, c_white, 0, 0);
        draw_sprite_ext(_b.spr, _b.fr, _px, _py, _psx, _psy, _ang, c_white, 1);
        if (array_length(_b.eyes) > 0)
        {
            gpu_set_blendmode(bm_add);
            var _pulse = 0.6 + 0.4 * ((_t div 6) mod 2);
            for (var _e = 0; _e < array_length(_b.eyes); _e++)
            {
                var _ex = (_b.eyes[_e][0] - sprite_get_xoffset(_b.spr)) * _psx;
                var _ey = (_b.eyes[_e][1] - sprite_get_yoffset(_b.spr)) * _psy;
                var _ep = [_px + lengthdir_x(_ex, _ang) + lengthdir_x(_ey, _ang - 90), _py + lengthdir_y(_ex, _ang) + lengthdir_y(_ey, _ang - 90)];
                draw_circle_colour(_ep[0], _ep[1], 5 * _ps, merge_colour(c_black, _b.ec, _pulse), c_black, false);
            }
            gpu_set_blendmode(bm_normal);
        }
    }

    draw_set_colour(c_white);
    draw_set_halign(fa_left);
    draw_set_valign(fa_top);
}
