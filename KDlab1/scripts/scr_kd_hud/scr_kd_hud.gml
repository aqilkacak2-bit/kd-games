/// scr_kd_hud - the in-game HUD in the same pixel style as the weapon hotbar (spr_hud_hotbar):
/// dark metal frames with a bevel, corner rivets and a coloured trim strip.
///   kd_hud_frame        any panel / button
///   kd_hud_player_card  top left: face, name, level, HP (segmented) and EXP in ONE card
///   kd_hud_abilities    bottom, left of the hotbar: F shield / H heal / G grenades with a sweep cooldown

#macro KD_HUD_FILL    make_colour_rgb(20, 26, 32)
#macro KD_HUD_EDGE    make_colour_rgb(8, 10, 14)
#macro KD_HUD_LIGHT   make_colour_rgb(70, 84, 92)
#macro KD_HUD_SHADE   make_colour_rgb(12, 16, 20)
#macro KD_HUD_RIVET   make_colour_rgb(96, 110, 118)
#macro KD_HUD_TRIM    make_colour_rgb(110, 236, 120)       // the green trim (like the hotbar's lights)
#macro KD_HUD_TEXT    make_colour_rgb(222, 232, 226)
#macro KD_HUD_DIM     make_colour_rgb(128, 146, 140)

// ---------------------------------------------------------------- title screen (obj_title)
/// a title-menu button (GUI rect): stacked on the left, under the logo
function kd_title_btn_rect(_i)
{
    var _y = 420 + _i * 50;                                  // the menu tags, 34 px tall (the click area of each)
    return [70, _y, 70 + 360, _y + 40];
}
/// a chunky orange pill button (title menu): dark red outline, light top, deeper orange bottom, a shine line
function kd_title_pill(_x1, _y1, _x2, _y2, _on)
{
    var _h = _y2 - _y1, _rad = _h * 0.5;
    var _top = _on ? make_colour_rgb(255, 214, 110) : make_colour_rgb(250, 186, 96);
    var _mid = _on ? make_colour_rgb(255, 160, 72)  : make_colour_rgb(242, 136, 70);
    var _bot = _on ? make_colour_rgb(240, 96, 64)   : make_colour_rgb(214, 82, 62);
    var _edge = make_colour_rgb(150, 34, 40);
    if (_on)
    {
        gpu_set_blendmode(bm_add);
        draw_set_alpha(0.25);
        draw_set_colour(make_colour_rgb(255, 150, 60));
        draw_roundrect_ext(_x1 - 6, _y1 - 6, _x2 + 6, _y2 + 6, _rad + 6, _rad + 6, false);
        draw_set_alpha(1);
        gpu_set_blendmode(bm_normal);
    }
    // drop shadow
    draw_set_alpha(0.45);
    draw_set_colour(c_black);
    draw_roundrect_ext(_x1 + 2, _y1 + 4, _x2 + 2, _y2 + 4, _rad, _rad, false);
    draw_set_alpha(1);
    // outline, then the body in three bands (bottom, middle, top)
    draw_set_colour(_edge);
    draw_roundrect_ext(_x1, _y1, _x2, _y2, _rad, _rad, false);
    draw_set_colour(_bot);
    draw_roundrect_ext(_x1 + 3, _y1 + 3, _x2 - 3, _y2 - 3, _rad - 3, _rad - 3, false);
    draw_set_colour(_mid);
    draw_roundrect_ext(_x1 + 3, _y1 + 3, _x2 - 3, _y2 - 8, _rad - 3, _rad - 5, false);
    draw_set_colour(_top);
    draw_roundrect_ext(_x1 + 3, _y1 + 3, _x2 - 3, _y1 + _h * 0.45, _rad - 3, _h * 0.2, false);
    // shine: a short white line near the top left
    draw_set_colour(c_white);
    draw_set_alpha(0.85);
    draw_rectangle(_x1 + _rad * 0.7, _y1 + 6, _x1 + _rad * 0.7 + 14, _y1 + 7, false);
    draw_rectangle(_x1 + _rad * 0.7 + 20, _y1 + 6, _x1 + _rad * 0.7 + 23, _y1 + 7, false);
    draw_set_alpha(1);
}

/// text with a solid outline all round (_sc = scale)
function kd_title_outline_text(_x, _y, _str, _sc, _col, _ocol)
{
    draw_set_colour(_ocol);
    for (var _ox = -2; _ox <= 2; _ox += 2)
        for (var _oy = -2; _oy <= 2; _oy += 2)
            if (_ox != 0 || _oy != 0) draw_text_transformed(_x + _ox, _y + _oy, _str, _sc, _sc, 0);
    draw_text_transformed(_x, _y + 3, _str, _sc, _sc, 0);          // a thicker bottom edge
    draw_set_colour(_col);
    draw_text_transformed(_x, _y, _str, _sc, _sc, 0);
}

/// one fire ember for the title screen (_anywhere = start it at a random height, for the first frame)
function kd_title_ember(_anywhere)
{
    var _l = irandom_range(90, 200);
    return {
        x : random(1280),
        y : _anywhere ? random_range(360, 720) : random_range(700, 740),
        vx : random_range(-0.4, 0.6),
        vy : -random_range(0.8, 2.6),
        size : choose(1, 1, 2, 2, 3),
        life : _l, max_life : _l,
        ph : random(100)
    };
}

/// a pixel metal panel. _trim = the colour of the strip along the top (-1 = none)
function kd_hud_frame(_x1, _y1, _x2, _y2, _trim = KD_HUD_TRIM, _alpha = 0.92)
{
    _x1 = round(_x1); _y1 = round(_y1); _x2 = round(_x2); _y2 = round(_y2);
    draw_set_alpha(_alpha);
    draw_set_colour(KD_HUD_FILL);
    draw_rectangle(_x1, _y1, _x2, _y2, false);
    draw_set_alpha(1);
    draw_set_colour(KD_HUD_EDGE);
    draw_rectangle(_x1, _y1, _x2, _y2, true);
    draw_set_colour(KD_HUD_LIGHT);                                   // bevel: light top-left, dark bottom-right
    draw_line(_x1 + 1, _y1 + 1, _x2 - 1, _y1 + 1);
    draw_line(_x1 + 1, _y1 + 1, _x1 + 1, _y2 - 1);
    draw_set_colour(KD_HUD_SHADE);
    draw_line(_x1 + 1, _y2 - 1, _x2 - 1, _y2 - 1);
    draw_line(_x2 - 1, _y1 + 1, _x2 - 1, _y2 - 1);
    if (_trim != -1)
    {
        draw_set_colour(_trim);
        draw_rectangle(_x1 + 8, _y1 + 2, _x2 - 8, _y1 + 3, false);
    }
    if (_x2 - _x1 > 24 && _y2 - _y1 > 20)
    {
        draw_set_colour(KD_HUD_RIVET);
        draw_rectangle(_x1 + 3, _y2 - 4, _x1 + 4, _y2 - 3, false);
        draw_rectangle(_x2 - 4, _y2 - 4, _x2 - 3, _y2 - 3, false);
    }
    draw_set_colour(c_white);
}

/// a segmented bar (pixel blocks): _frac filled, _segs blocks
function kd_hud_bar(_x1, _y1, _x2, _y2, _frac, _col, _segs)
{
    draw_set_colour(KD_HUD_EDGE);
    draw_rectangle(_x1 - 1, _y1 - 1, _x2 + 1, _y2 + 1, false);
    var _w = (_x2 - _x1 + 1) / _segs;
    var _fill = clamp(_frac, 0, 1) * _segs;
    for (var i = 0; i < _segs; i++)
    {
        var _a = _x1 + floor(i * _w), _b = _x1 + floor((i + 1) * _w) - 2;
        var _k = clamp(_fill - i, 0, 1);
        draw_set_colour(make_colour_rgb(34, 42, 46));
        draw_rectangle(_a, _y1, _b, _y2, false);
        if (_k > 0)
        {
            draw_set_colour(_col);
            draw_rectangle(_a, _y1, _a + (_b - _a) * _k, _y2, false);
            draw_set_colour(merge_colour(_col, c_white, 0.45));      // shine on top
            draw_line(_a, _y1, _a + (_b - _a) * _k, _y1);
        }
    }
    draw_set_colour(c_white);
}

/// a sprite fitted (whole-pixel scale when it can) and centred in a box
function kd_hud_icon(_spr, _frame, _cx, _cy, _max)
{
    var _bl = sprite_get_bbox_left(_spr), _bt = sprite_get_bbox_top(_spr);
    var _bw = sprite_get_bbox_right(_spr) - _bl + 1, _bh = sprite_get_bbox_bottom(_spr) - _bt + 1;
    var _s = _max / max(_bw, _bh);
    if (_s >= 1) _s = floor(_s);
    var _x = _cx - (_bl + _bw / 2 - sprite_get_xoffset(_spr)) * _s;
    var _y = _cy - (_bt + _bh / 2 - sprite_get_yoffset(_spr)) * _s;
    draw_sprite_ext(_spr, _frame, round(_x), round(_y), _s, _s, 0, c_white, 1);
}

/// top left: one card with your face, name, level, HP and EXP
/// an inventory-style panel: dark fill, soft coloured glow, light frame
function kd_inv_panel(_x1, _y1, _x2, _y2, _col = KD_INV_GREEN, _glow = 0.3)
{
    draw_set_alpha(0.92);
    draw_set_colour(KD_INV_PANEL);
    draw_rectangle(_x1, _y1, _x2, _y2, false);
    draw_set_alpha(1);
    kd_glow_rect(_x1, _y1, _x2, _y2, _col, _glow);
    draw_set_colour(make_colour_rgb(150, 158, 178));
    draw_rectangle(_x1, _y1, _x2, _y2, true);
}

#macro KD_CARD_W (kd_touch_on() ? 360 : 300)
#macro KD_CARD_H (kd_touch_on() ? 136 : 92)       // phones: taller (bigger text, HP and XP on their own rows)
function kd_hud_player_card(_x, _y)
{
    var _pl = instance_find(obj_player, 0);
    if (_pl == noone) return;
    var _tch = kd_touch_on();
    var _w = KD_CARD_W, _h = KD_CARD_H;
    kd_inv_panel(_x, _y, _x + _w, _y + _h);
    // face in an inventory cell (flashes red when hit)
    var _fs = _tch ? 100 : 72;
    var _fy = _y + (_h - _fs) / 2;
    kd_inv_cell(_x + 10, _fy, _x + 10 + _fs, _fy + _fs, KD_INV_LINE, KD_INV_GREEN, 0.5);
    kd_draw_face_icon(_x + 16, _fy + 6, _pl.look, _fs - 12);
    if (_pl.hit_flash > 0)
    {
        draw_set_alpha(_pl.hit_flash / 14);
        draw_set_colour(make_colour_rgb(255, 70, 70));
        draw_rectangle(_x + 12, _fy + 2, _x + 8 + _fs, _fy + _fs - 2, false);
        draw_set_alpha(1);
    }
    var _lvl  = kd_level_from_exp(global.kd_exp);
    var _cur  = kd_exp_for_level(_lvl), _next = kd_exp_for_level(_lvl + 1);
    var _ef   = clamp((global.kd_exp - _cur) / max(1, _next - _cur), 0, 1);
    draw_set_font(KD_FONT_TEXT);
    draw_set_halign(fa_left);
    draw_set_valign(fa_top);
    var _tx = _x + _fs + 22, _rx = _x + _w - 10;
    var _lh = string_height("A");                                   // one line of text at scale 1
    var _ss = kd_ts(_tch ? 0.72 : 0.6), _sh = _lh * _ss;
    // LV badge (top right, pink cell), as tall as the name line
    var _lv = "LV " + string(_lvl);
    var _ls = kd_ts(_tch ? 0.75 : 0.62);
    var _lw = string_width(_lv) * _ls + 16, _lbh = _lh * _ls + 6;
    kd_inv_cell(_rx - _lw, _y + 10, _rx, _y + 10 + _lbh, KD_INV_YEL, KD_INV_YEL, 0.7);
    draw_set_halign(fa_center); draw_set_valign(fa_middle);
    draw_set_colour(KD_INV_YEL);
    draw_text_transformed(_rx - _lw / 2, _y + 10 + _lbh / 2, _lv, _ls, _ls, 0);
    draw_set_halign(fa_left); draw_set_valign(fa_top);
    // name (glowing title), never into the badge
    var _ns = kd_fit_scale(global.kd_name, _tch ? 1 : 0.85, _rx - _lw - 10 - _tx);
    kd_glow_text(_tx, _y + 9, global.kd_name, KD_INV_TITLE, _ns, 0.6, KD_INV_GREEN);
    var _ly = _y + 10 + max(_lbh, _lh * _ns) + 4;
    kd_glow_line(_tx, _ly, _rx, KD_INV_GREEN);
    // hearts
    kd_hud_hearts(_tx + 8, _ly + 14, _pl);
    var _row = _ly + (_tch ? 26 : 22);
    if (_tch)
    {
        // phones: HP on its own row, then the XP bar with its numbers to the right of it
        draw_set_colour(KD_INV_DIM);
        draw_text_transformed(_tx, _row, "HP " + string(ceil(_pl.hp)) + " / " + string(_pl.hp_max), _ss, _ss, 0);
        _row += _sh + 6;
        var _xt = string(global.kd_exp) + "/" + string(_next) + " XP";
        var _xw = string_width(_xt) * _ss;
        draw_set_halign(fa_right);
        draw_set_colour(make_colour_rgb(98, 200, 244));
        draw_text_transformed(_rx, _row, _xt, _ss, _ss, 0);
        draw_set_halign(fa_left);
        var _by = _row + _sh / 2 - 5;
        kd_hud_xpbar(_tx, _by, _rx - _xw - 10, _by + 10, _ef);
    }
    else
    {
        draw_set_colour(KD_INV_DIM);
        draw_text_transformed(_tx, _row, "HP " + string(ceil(_pl.hp)) + " / " + string(_pl.hp_max), _ss, _ss, 0);
        draw_set_halign(fa_right);
        draw_set_colour(make_colour_rgb(98, 200, 244));
        draw_text_transformed(_rx, _row, string(global.kd_exp) + " / " + string(_next) + " XP", _ss, _ss, 0);
        draw_set_halign(fa_left);
        kd_hud_xpbar(_tx, _y + _h - 13, _rx, _y + _h - 6, _ef);
    }
    draw_set_colour(c_white);
}

/// the XP bar: a dark cell, a blue fill, a grey edge
function kd_hud_xpbar(_x1, _y1, _x2, _y2, _ef)
{
    draw_set_colour(KD_INV_INK);
    draw_rectangle(_x1, _y1, _x2, _y2, false);
    draw_set_colour(make_colour_rgb(98, 200, 244));
    if (_ef > 0) draw_rectangle(_x1 + 2, _y1 + 2, _x1 + 2 + (_x2 - _x1 - 4) * _ef, _y2 - 2, false);
    draw_set_colour(KD_INV_LINE);
    draw_rectangle(_x1, _y1, _x2, _y2, true);
}

/// bottom: three square ability slots, right edge at _x2, bottom at _y2. A dark sweep shows the cooldown.
function kd_hud_abilities(_x2, _y2)
{
    var _pa = instance_find(obj_player, 0);
    if (_pa == noone) return;
    var _sz = 38, _gap = 6;
    var _ab = [
        ["F", spr_item, 2, _pa.shield_cd, 8 * 60, make_colour_rgb(98, 200, 244), kd_shield_up(_pa.shield_fx), ""],
        ["H", spr_item_health, 0, _pa.heal_cd, 10 * 60, make_colour_rgb(98, 226, 106), false, ""],
        ["G", spr_item_grenade, 0, _pa.grenade_cd, 50, make_colour_rgb(150, 220, 120), false, "x" + string(global.kd_grenades)]
    ];
    var _x1 = _x2 - (3 * _sz + 2 * _gap);
    for (var i = 0; i < 3; i++)
    {
        var _a = _ab[i];
        var _bx = _x1 + i * (_sz + _gap), _by = _y2 - _sz;
        var _ready = (_a[3] <= 0) && !(i == 2 && global.kd_grenades <= 0);
        kd_hud_frame(_bx, _by, _bx + _sz, _by + _sz, _ready ? _a[5] : KD_HUD_SHADE, 0.95);
        kd_hud_icon(_a[1], _a[2], _bx + _sz / 2, _by + _sz / 2 + 2, 24);
        // cooldown: a dark sweep that shrinks clockwise from 12 o'clock
        if (_a[3] > 0 || !_ready)
        {
            var _left = (_a[3] > 0) ? clamp(_a[3] / _a[4], 0, 1) : 1;
            var _cx = _bx + _sz / 2, _cy = _by + _sz / 2;
            draw_set_alpha(0.62);
            draw_set_colour(c_black);
            draw_primitive_begin(pr_trianglelist);
            var _n = 24, _span = 360 * _left, _r = _sz / 2 - 3;       // a round sweep inside the square
            for (var k = 0; k < _n; k++)
            {
                var _d1 = 90 - _span * k / _n, _d2 = 90 - _span * (k + 1) / _n;
                draw_vertex(_cx, _cy);
                draw_vertex(_cx + lengthdir_x(_r, _d1), _cy + lengthdir_y(_r, _d1));
                draw_vertex(_cx + lengthdir_x(_r, _d2), _cy + lengthdir_y(_r, _d2));
            }
            draw_primitive_end();
            draw_set_alpha(1);
        }
        // shield active: glowing frame
        if (_a[6])
        {
            draw_set_colour(_a[5]);
            draw_rectangle(_bx + 1, _by + 1, _bx + _sz - 1, _by + _sz - 1, true);
        }
        // key in the corner, seconds left / grenade count
        draw_set_font(KD_FONT_TEXT);
        draw_set_colour(KD_HUD_EDGE);
        draw_rectangle(_bx + 2, _by + 4, _bx + 12, _by + 15, false);
        draw_set_colour(_ready ? c_white : KD_HUD_DIM);
        draw_set_halign(fa_center);
        draw_set_valign(fa_top);
        draw_text_transformed(_bx + 7, _by + 4, _a[0], kd_ts(0.6), kd_ts(0.6), 0);
        var _sub = _a[7];
        if (i < 2 && _a[3] > 0) _sub = string(ceil(_a[3] / 60));
        if (_sub != "")
        {
            draw_set_halign(fa_right);
            draw_set_valign(fa_bottom);
            draw_set_colour(c_black);
            draw_text_transformed(_bx + _sz - 2, _by + _sz - 1, _sub, kd_ts(0.65), kd_ts(0.65), 0);
            draw_set_colour(c_white);
            draw_text_transformed(_bx + _sz - 3, _by + _sz - 2, _sub, kd_ts(0.65), kd_ts(0.65), 0);
        }
        draw_set_halign(fa_left);
        draw_set_valign(fa_top);
    }
    draw_set_colour(c_white);
}

// ---------------------------------------------------------------- HP as hearts (spr_hud_heart: 0 full, 1 empty)
#macro KD_HEART_MAX   9       // most hearts in the row (each heart is a share of your max HP)
#macro KD_HEART_HP    20      // HP per heart (more max HP = more hearts, up to KD_HEART_MAX)
global.kd_hearts_prev = -1;   // last frame's HP, to spot a hit
global.kd_hearts_hurt = 0;    // > 0 right after a hit: shake + white flash
global.kd_hearts_lost = -1;   // which heart just lost HP (it pops)

/// a row of hearts starting at (_x, _y): they bob in a wave, shake + flash when you are hit,
/// the heart that lost HP pops, and the last one beats when you are low
function kd_hud_hearts(_x, _y, _pl)
{
    var _per = max(KD_HEART_HP, _pl.hp_max / KD_HEART_MAX);
    var _n   = ceil(_pl.hp_max / _per);
    var _hp  = max(0, _pl.hp);
    // a hit: remember it
    if (global.kd_hearts_prev >= 0 && _hp < global.kd_hearts_prev - 0.01)
    {
        global.kd_hearts_hurt = 22;
        global.kd_hearts_lost = clamp(floor(_hp / _per), 0, _n - 1);
    }
    global.kd_hearts_prev = _hp;
    if (global.kd_hearts_hurt > 0) global.kd_hearts_hurt -= 1;
    var _hk  = global.kd_hearts_hurt / 22;                           // 1 = just hit, 0 = calm
    var _t   = current_time / 1000;
    var _low = (_hp / max(1, _pl.hp_max)) < 0.3;
    var _gap = 22;
    for (var i = 0; i < _n; i++)
    {
        var _hx = _x + i * _gap, _hy = _y;
        _hy += round(sin(_t * 4 + i * 0.7) * 2);                     // the bounce: a wave along the row
        if (_hk > 0) { _hx += irandom_range(-2, 2) * _hk; _hy += irandom_range(-2, 2) * _hk; }   // shaken by the hit
        var _fill = clamp((_hp - i * _per) / _per, 0, 1);            // how full this heart is
        var _sc = 1.5;
        if (i == global.kd_hearts_lost && _hk > 0) _sc *= 1 + 0.5 * _hk;                              // the hit heart pops
        if (_low && _fill > 0 && i == ceil(_hp / _per) - 1) _sc *= 1 + 0.18 * max(0, sin(_t * 9));   // low: it beats
        // empty heart, then the full one cut to how full it is (from the left)
        draw_sprite_ext(spr_hud_heart, 1, _hx, _hy, _sc, _sc, 0, c_white, 1);
        if (_fill > 0)
        {
            var _xo = sprite_get_xoffset(spr_hud_heart), _yo = sprite_get_yoffset(spr_hud_heart);
            var _pw = sprite_get_width(spr_hud_heart);
            var _cut = ceil(1 + 13 * _fill);                         // the art spans columns 1..13
            draw_sprite_part_ext(spr_hud_heart, 0, 0, 0, _cut, sprite_get_height(spr_hud_heart), _hx - _xo * _sc, _hy - _yo * _sc, _sc, _sc, c_white, 1);
        }
        // white flash on a hit
        if (_hk > 0.4)
        {
            gpu_set_fog(true, c_white, 0, 1);
            draw_sprite_ext(spr_hud_heart, 0, _hx, _hy, _sc, _sc, 0, c_white, (_hk - 0.4) * 1.4);
            gpu_set_fog(false, c_white, 0, 0);
        }
    }
}
// ---------------------------------------------------------------- GEAR: what you wear (head + face) and its attributes
/// a card per worn item (rarity colour, attributes, DROP button) - drawn by kd_hud_gear (scr_kd_gear)
function kd_hud_buffs(_x, _y)
{
    kd_hud_gear(_x, _y, kd_gui_mx(0), kd_gui_my(0));
}

// ---------------- KD PIXEL FONT: a hand-made chunky 5x7 font drawn with rectangles (same on PC and web) ----------------
function kd_block_glyphs()
{
    static _g = undefined;
    if (_g != undefined) return _g;
    _g = {
        A : ["01110","11011","11011","11111","11011","11011","11011"],
        B : ["11110","11011","11011","11110","11011","11011","11110"],
        C : ["01111","11000","11000","11000","11000","11000","01111"],
        D : ["11110","11011","11011","11011","11011","11011","11110"],
        E : ["11111","11000","11000","11110","11000","11000","11111"],
        F : ["11111","11000","11000","11110","11000","11000","11000"],
        G : ["01111","11000","11000","11011","11011","11011","01111"],
        H : ["11011","11011","11011","11111","11011","11011","11011"],
        I : ["11111","01110","01110","01110","01110","01110","11111"],
        J : ["00111","00011","00011","00011","11011","11011","01110"],
        K : ["11011","11011","11110","11100","11110","11011","11011"],
        L : ["11000","11000","11000","11000","11000","11000","11111"],
        M : ["10001","11011","11111","11111","11011","11011","11011"],
        N : ["11001","11101","11111","11111","11011","11011","11011"],
        O : ["01110","11011","11011","11011","11011","11011","01110"],
        P : ["11110","11011","11011","11110","11000","11000","11000"],
        Q : ["01110","11011","11011","11011","11011","11110","01111"],
        R : ["11110","11011","11011","11110","11110","11011","11011"],
        S : ["01111","11000","11000","01110","00011","00011","11110"],
        T : ["11111","01110","01110","01110","01110","01110","01110"],
        U : ["11011","11011","11011","11011","11011","11011","01110"],
        V : ["11011","11011","11011","11011","11011","01110","00100"],
        W : ["11011","11011","11011","11111","11111","11011","10001"],
        X : ["11011","11011","01110","00100","01110","11011","11011"],
        Y : ["11011","11011","11011","01110","01110","01110","01110"],
        Z : ["11111","00011","00110","01100","11000","11000","11111"],
        "0" : ["01110","11011","11011","11011","11011","11011","01110"],
        "1" : ["01100","11100","01100","01100","01100","01100","11110"],
        "2" : ["11110","00011","00011","01110","11000","11000","11111"],
        "3" : ["11110","00011","00011","01110","00011","00011","11110"],
        "4" : ["11011","11011","11011","11111","00011","00011","00011"],
        "5" : ["11111","11000","11110","00011","00011","00011","11110"],
        "6" : ["01110","11000","11110","11011","11011","11011","01110"],
        "7" : ["11111","00011","00011","00110","01100","01100","01100"],
        "8" : ["01110","11011","11011","01110","11011","11011","01110"],
        "9" : ["01110","11011","11011","01111","00011","00011","01110"],
        "!" : ["01100","01100","01100","01100","01100","00000","01100"],
        "?" : ["11110","00011","00011","01110","01100","00000","01100"],
        "." : ["00000","00000","00000","00000","00000","00000","01100"],
        "-" : ["00000","00000","00000","11111","00000","00000","00000"],
        "&" : ["01100","11010","11010","01100","11011","11010","01101"],
        "/" : ["00011","00011","00110","01100","11000","11000","00000"]
    };
    return _g;
}

/// width in GUI px of _str at pixel size _px
function kd_block_width(_str, _px)
{
    var _n = string_length(_str);
    return (_n <= 0) ? 0 : (_n * 6 - 1) * _px;
}

/// draws _str with its left edge at _x and vertically centred on _ym. _o = outline px, _ocol = outline colour.
/// The top of each letter is _col, the bottom rows are _col2 (a little two-tone shine).
function kd_block_text(_x, _ym, _str, _px, _col, _col2, _o, _ocol)
{
    var _g = kd_block_glyphs();
    var _y = round(_ym - 3.5 * _px);
    _str = string_upper(_str);
    for (var _pass = 0; _pass < 3; _pass++)       // 0 = drop shadow, 1 = outline, 2 = fill
    {
        var _cx = _x;
        for (var _i = 1; _i <= string_length(_str); _i++)
        {
            var _ch = string_char_at(_str, _i);
            if (variable_struct_exists(_g, _ch))
            {
                var _rows = variable_struct_get(_g, _ch);
                for (var _r = 0; _r < 7; _r++)
                {
                    var _row = _rows[_r];
                    if (_pass == 2) draw_set_colour(_r < 4 ? _col : _col2);
                    else draw_set_colour(_ocol);
                    for (var _c = 0; _c < 5; _c++)
                    {
                        if (string_char_at(_row, _c + 1) != "1") continue;
                        var _px1 = _cx + _c * _px, _py1 = _y + _r * _px;
                        if (_pass == 0) draw_rectangle(_px1 - _o, _py1 - _o + _o + 2, _px1 + _px - 1 + _o, _py1 + _px - 1 + _o + 2, false);
                        else if (_pass == 1) draw_rectangle(_px1 - _o, _py1 - _o, _px1 + _px - 1 + _o, _py1 + _px - 1 + _o, false);
                        else draw_rectangle(_px1, _py1, _px1 + _px - 1, _py1 + _px - 1, false);
                    }
                }
            }
            _cx += 6 * _px;
        }
    }
}
