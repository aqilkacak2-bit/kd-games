/// NEON UI (Neon Abyss style)
///   WEAPON LOCKER      TAB (or click the weapon slot): every weapon as an icon card, details, filters, E = equip
///   CHARACTER CREATOR  opens right after START (before the KD Lobby intro) and at the Character Lab station:
///                      tabs Hair / Face / Top / Bottom / Presets, every option drawn with the real character sprites
/// These run in obj_game's scope (wp_open, wp_sel, cz_look, cz_tab ... are obj_game variables).

global.kd_nx_green = false;     // true while the character creator draws: the same UI helpers use the green palette

function kd_nx()
{
    static c = undefined;
    static g = undefined;
    if (global.kd_nx_green)
    {
        // CHARACTER CREATOR: a simpler green theme (same keys, so every helper just works)
        if (is_undefined(g)) g = {
            bg      : make_colour_rgb(10, 24, 16),
            bg2     : make_colour_rgb(14, 32, 22),
            card    : make_colour_rgb(18, 40, 28),
            card_hi : make_colour_rgb(26, 58, 40),
            hover   : make_colour_rgb(22, 50, 34),
            line    : make_colour_rgb(40, 84, 58),
            pink    : make_colour_rgb(110, 236, 120),     // the accent (selection, titles)
            teal    : make_colour_rgb(110, 236, 120),
            teal_dk : make_colour_rgb(46, 120, 70),
            lav     : make_colour_rgb(150, 210, 160),
            red     : make_colour_rgb(214, 54, 84),
            text    : make_colour_rgb(220, 240, 224),
            dim     : make_colour_rgb(120, 160, 132),
            ink     : make_colour_rgb(6, 16, 10)
        };
        return g;
    }
    if (is_undefined(c))
    {
        c = {
            bg      : make_colour_rgb(22, 12, 42),
            bg2     : make_colour_rgb(30, 17, 56),
            card    : make_colour_rgb(38, 22, 70),
            card_hi : make_colour_rgb(54, 32, 98),
            hover   : make_colour_rgb(46, 28, 86),
            line    : make_colour_rgb(82, 50, 138),
            pink    : make_colour_rgb(255, 64, 170),
            teal    : make_colour_rgb(44, 226, 168),
            teal_dk : make_colour_rgb(28, 150, 116),
            lav     : make_colour_rgb(156, 136, 226),
            red     : make_colour_rgb(214, 54, 84),
            text    : make_colour_rgb(222, 214, 246),
            dim     : make_colour_rgb(136, 120, 178),
            ink     : make_colour_rgb(14, 8, 28)
        };
    }
    return c;
}

function kd_array_index(_a, _v)
{
    for (var _i = 0; _i < array_length(_a); _i++) if (_a[_i] == _v) return _i;
    return -1;
}

// ---------------- drawing helpers ----------------
function kd_nx_panel(_x1, _y1, _x2, _y2, _a)
{
    var _c = kd_nx();
    draw_set_alpha(_a);
    draw_set_colour(_c.bg);
    draw_roundrect_ext(_x1, _y1, _x2, _y2, 14, 14, false);
    draw_set_alpha(global.kd_nx_green ? 0 : 0.16);          // (green theme: plain, no grid)
    draw_set_colour(_c.line);
    if (!global.kd_nx_green) for (var _gx = _x1 + 22; _gx < _x2; _gx += 22) draw_line(_gx, _y1 + 4, _gx, _y2 - 4);
    draw_set_alpha(1);
    draw_roundrect_ext(_x1, _y1, _x2, _y2, 14, 14, true);
    draw_roundrect_ext(_x1 + 1, _y1 + 1, _x2 - 1, _y2 - 1, 13, 13, true);
    draw_set_colour(_c.pink);
    draw_line_width(_x1 + 20, _y1 + 1, _x2 - 20, _y1 + 1, 2);
}

/// a key cap; returns its width
function kd_nx_key(_x, _y, _label)
{
    var _c = kd_nx();
    var _w = max(26, string_width(_label) * 0.75 + 14);
    draw_set_colour(_c.text);
    draw_roundrect_ext(_x, _y, _x + _w, _y + 26, 5, 5, false);
    draw_set_colour(_c.ink);
    draw_set_halign(fa_center);
    draw_text_transformed(_x + _w / 2, _y + 4, _label, kd_ts(0.75), kd_ts(0.75), 0);
    draw_set_halign(fa_left);
    return _w;
}

/// "[E] CONFIRM"
function kd_nx_hint(_x, _y, _key, _label)
{
    var _w = kd_nx_key(_x, _y, _key);
    draw_set_colour(kd_nx().text);
    draw_text_transformed(_x + _w + 8, _y + 4, _label, kd_ts(0.8), kd_ts(0.8), 0);
}

/// a coloured tag; returns its width
function kd_nx_chip(_x, _y, _label, _col, _ink)
{
    var _w = string_width(_label) * 0.72 + 18;
    draw_set_colour(_col);
    draw_roundrect_ext(_x, _y, _x + _w, _y + 24, 4, 4, false);
    draw_set_colour(_ink);
    draw_text_transformed(_x + 9, _y + 4, _label, kd_ts(0.72), kd_ts(0.72), 0);
    return _w;
}

/// 5 pink diamonds, _n of them filled
function kd_nx_diamonds(_x, _y, _n)
{
    draw_set_colour(kd_nx().pink);
    for (var _i = 0; _i < 5; _i++)
    {
        var _cx = _x + _i * 20;
        var _cy = _y + 9;
        if (_i < _n)
        {
            draw_triangle(_cx, _cy - 7, _cx + 7, _cy, _cx - 7, _cy, false);
            draw_triangle(_cx, _cy + 7, _cx + 7, _cy, _cx - 7, _cy, false);
        }
        else
        {
            draw_line(_cx, _cy - 7, _cx + 7, _cy);
            draw_line(_cx + 7, _cy, _cx, _cy + 7);
            draw_line(_cx, _cy + 7, _cx - 7, _cy);
            draw_line(_cx - 7, _cy, _cx, _cy - 7);
        }
    }
}

/// an option card; _on = selected (pink + white edge, a little bigger)
function kd_nx_card(_x1, _y1, _x2, _y2, _on, _hover)
{
    var _c = kd_nx();
    if (global.kd_nx_green)
    {
        // simple card: flat fill, a 2px accent edge when selected
        draw_set_colour(_on ? _c.card_hi : (_hover ? _c.hover : _c.card));
        draw_roundrect_ext(_x1, _y1, _x2, _y2, 8, 8, false);
        draw_set_colour(_on ? _c.pink : (_hover ? _c.lav : _c.line));
        draw_roundrect_ext(_x1, _y1, _x2, _y2, 8, 8, true);
        if (_on) draw_roundrect_ext(_x1 + 1, _y1 + 1, _x2 - 1, _y2 - 1, 7, 7, true);
        return;
    }
    var _g = _on ? 4 : 0;
    if (_on)
    {
        draw_set_alpha(0.35);
        draw_set_colour(_c.pink);
        draw_roundrect_ext(_x1 - _g - 5, _y1 - _g - 5, _x2 + _g + 5, _y2 + _g + 5, 14, 14, false);
        draw_set_alpha(1);
    }
    draw_set_colour(_on ? _c.card_hi : (_hover ? _c.hover : _c.card));
    draw_roundrect_ext(_x1 - _g, _y1 - _g, _x2 + _g, _y2 + _g, 10, 10, false);
    if (_on)
    {
        draw_set_colour(_c.pink);
        for (var _k = 0; _k < 3; _k++) draw_roundrect_ext(_x1 - _g + _k, _y1 - _g + _k, _x2 + _g - _k, _y2 + _g - _k, 10, 10, true);
        draw_set_colour(c_white);
        draw_roundrect_ext(_x1 - _g + 4, _y1 - _g + 4, _x2 + _g - 4, _y2 + _g - 4, 8, 8, true);
    }
    else
    {
        draw_set_colour(_hover ? _c.lav : _c.line);
        draw_roundrect_ext(_x1, _y1, _x2, _y2, 10, 10, true);
    }
}

function kd_nx_star(_cx, _cy, _r)
{
    for (var _i = 0; _i < 10; _i++)
    {
        var _a1 = -90 + _i * 36;
        var _a2 = -90 + (_i + 1) * 36;
        var _r1 = (_i mod 2 == 0) ? _r : _r * 0.45;
        var _r2 = (_i mod 2 == 0) ? _r * 0.45 : _r;
        draw_triangle(_cx, _cy, _cx + lengthdir_x(_r1, -_a1), _cy + lengthdir_y(_r1, -_a1), _cx + lengthdir_x(_r2, -_a2), _cy + lengthdir_y(_r2, -_a2), false);
    }
}

function kd_nx_close(_x1, _y1, _x2, _y2, _hover)
{
    var _c = kd_nx();
    draw_set_colour(_hover ? _c.card_hi : _c.card);
    draw_roundrect_ext(_x1, _y1, _x2, _y2, 8, 8, false);
    draw_set_colour(_c.pink);
    draw_roundrect_ext(_x1, _y1, _x2, _y2, 8, 8, true);
    var _cx = (_x1 + _x2) / 2;
    var _cy = (_y1 + _y2) / 2;
    draw_set_colour(c_white);
    draw_line_width(_cx - 7, _cy - 7, _cx + 7, _cy + 7, 3);
    draw_line_width(_cx + 7, _cy - 7, _cx - 7, _cy + 7, 3);
}

/// a weapon sprite centred in a box with a coloured outline (_outline = -1: none). Not owned = dark silhouette.
function kd_nx_weapon_icon(_key, _cx, _cy, _maxw, _maxs, _outline, _owned, _alpha, _maxh = 100000)
{
    var _wpd = kd_weapon_get(_key);
    var _spr = _wpd.sprite;
    var _bl = sprite_get_bbox_left(_spr);
    var _bt = sprite_get_bbox_top(_spr);
    var _bw = sprite_get_bbox_right(_spr) - _bl + 1;
    var _bh = sprite_get_bbox_bottom(_spr) - _bt + 1;
    var _s = min(_maxs, _maxw / _bw, _maxh / _bh);          // fits the width AND the height (tall axes)
    var _x = _cx - (_bl + _bw / 2 - sprite_get_xoffset(_spr)) * _s;
    var _y = _cy - (_bt + _bh / 2 - sprite_get_yoffset(_spr)) * _s;
    if (!_owned)
    {
        gpu_set_fog(true, make_colour_rgb(56, 36, 92), 0, 1);
        draw_sprite_ext(_spr, 0, _x, _y, _s, _s, 0, c_white, 0.8);
        gpu_set_fog(false, c_white, 0, 1);
        return;
    }
    if (_outline != -1)
    {
        gpu_set_fog(true, _outline, 0, 1);
        draw_sprite_ext(_spr, 0, _x - 2, _y, _s, _s, 0, c_white, _alpha);
        draw_sprite_ext(_spr, 0, _x + 2, _y, _s, _s, 0, c_white, _alpha);
        draw_sprite_ext(_spr, 0, _x, _y - 2, _s, _s, 0, c_white, _alpha);
        draw_sprite_ext(_spr, 0, _x, _y + 2, _s, _s, 0, c_white, _alpha);
        gpu_set_fog(false, c_white, 0, 1);
    }
    draw_sprite_ext(_spr, 0, _x, _y, _s, _s, 0, c_white, _alpha);
}

// =====================================================================
// WEAPON HOTBAR (HUD, bottom centre) - spr_hud_hotbar
// =====================================================================
/// slot centres in the hotbar art (art pixels; the sprite's origin 129,99 = bottom centre). The art box is 13..245 x 47..99
function kd_hud_hotbar_slots()
{
    static s = [[30, 74], [51, 74], [72, 74], [92, 74], [166, 74], [187, 74], [207, 74], [228, 74]];
    return s;
}

/// draws the hotbar with its bottom centre at (_x, _y), _sc = scale. Returns its rectangle (for clicks).
function kd_hud_hotbar_draw(_x, _y, _sc)
{
    var _ox = sprite_get_xoffset(spr_hud_hotbar), _oy = sprite_get_yoffset(spr_hud_hotbar);
    draw_sprite_ext(spr_hud_hotbar, 0, _x, _y, _sc, _sc, 0, c_white, 1);
    var _order = kd_weapon_order();
    var _slots = kd_hud_hotbar_slots();
    var _green = make_colour_rgb(110, 236, 120);

    // slots 1-8
    for (var i = 0; i < array_length(_slots) && i < array_length(_order); i++)
    {
        var _k  = _order[i];
        var _cx = _x + (_slots[i][0] - _ox) * _sc;
        var _cy = _y + (_slots[i][1] - _oy) * _sc;
        var _on = (_k == global.kd_weapon);
        if (_on)
        {
            // selected: a bright frame round the slot
            draw_set_colour(_green);
            draw_rectangle(_cx - 8 * _sc, _cy - 10 * _sc, _cx + 8 * _sc, _cy + 10 * _sc, true);
            draw_rectangle(_cx - 8 * _sc + 1, _cy - 10 * _sc + 1, _cx + 8 * _sc - 1, _cy + 10 * _sc - 1, true);
        }
        if (kd_weapon_owned(_k)) kd_nx_weapon_icon(_k, _cx, _cy, 14 * _sc, _sc, -1, true, _on ? 1 : 0.85);
    }

    // the round window: the weapon in your hand (faded when holstered) + its name above the bar
    if (global.kd_weapon != "")
    {
        var _mx = _x + (129.5 - _ox) * _sc, _my = _y + (74 - _oy) * _sc;      // the centre window (x 112-147)
        var _a  = global.kd_weapon_out ? 1 : 0.45;
        kd_nx_weapon_icon(global.kd_weapon, _mx, _my, 30 * _sc, _sc * 1.5, make_colour_rgb(20, 40, 28), true, _a);
        var _wp  = kd_weapon_get(global.kd_weapon);
        var _txt = _wp.name;
        if (!global.kd_weapon_out) _txt += "  (holstered - Q)";
        draw_set_font(KD_FONT_TEXT);
        draw_set_halign(fa_center);
        draw_set_valign(fa_bottom);
        var _ty = _y + (47 - _oy) * _sc - 4;
        draw_set_colour(c_black);
        draw_text_transformed(_mx + 1, _ty + 1, _txt, kd_ts(0.85), kd_ts(0.85), 0);
        draw_set_colour(c_white);
        draw_text_transformed(_mx, _ty, _txt, kd_ts(0.85), kd_ts(0.85), 0);
        draw_set_halign(fa_left);
        draw_set_valign(fa_top);
    }
    draw_set_colour(c_white);
    return [_x + (13 - _ox) * _sc, _y + (47 - _oy) * _sc, _x + (245 - _ox) * _sc, _y + (99 - _oy) * _sc];
}

// =====================================================================
// WEAPON LOCKER
// =====================================================================
/// [class, element, element chip colour, fire mode, damage, fire rate, range (1-5), filter group, flavour line]
function kd_weapon_info(_key)
{
    static info = undefined;
    if (is_undefined(info))
    {
        var _c = kd_nx();
        var _energy = make_colour_rgb(90, 200, 255);
        info = {
            smg       : ["Ranged Weapon", "Physical", _c.lav, "Full auto", 2, 5, 3, "guns", "Ship fast, fix later."],
            shotgun   : ["Ranged Weapon", "Physical", _c.lav, "Spread", 4, 2, 1, "guns", "One hotfix, six problems solved."],
            sniper    : ["Ranged Weapon", "Pierce", _c.lav, "Single shot", 5, 1, 5, "guns", "Deployed straight to production."],
            burst     : ["Ranged Weapon", "Physical", _c.lav, "3-round burst", 3, 3, 4, "guns", "Small commits, often."],
            ricochet  : ["Ranged Weapon", "Energy", _energy, "Bounce", 2, 4, 4, "energy", "To understand recursion, see recursion."],
            keris     : ["Melee Weapon", "Blade", make_colour_rgb(255, 196, 80), "Slash", 4, 3, 1, "melee", "A keris never misses a deadline."],
            laser     : ["Ranged Weapon", "Energy", _energy, "Beam", 3, 5, 5, "energy", "Never test in prod. Unless it is a laser."],
            lightning : ["Ranged Weapon", "Shock", make_colour_rgb(150, 220, 255), "Chain", 4, 2, 3, "elemental", "Error: maximum call stack size exceeded."],
            flame     : ["Ranged Weapon", "Fire", make_colour_rgb(255, 140, 60), "Spray", 2, 5, 1, "elemental", "This build is on fire."],
            rocket    : ["Ranged Weapon", "Explosive", _c.red, "Single shot", 5, 1, 4, "explosive", "Resolve conflicts the loud way."],
            grenade   : ["Ranged Weapon", "Explosive", _c.red, "Lob", 5, 2, 2, "explosive", "Throw it over the wall and walk away."],
            freeze    : ["Ranged Weapon", "Ice", make_colour_rgb(170, 240, 255), "Full auto", 1, 4, 3, "elemental", "Cold start: everyone waits."],
            magnet    : ["Ranged Weapon", "Magnetic", _energy, "Pull / fling", 3, 3, 3, "energy", "Pull requests, literally."],
            grapple   : ["Tool", "Grapple", make_colour_rgb(200, 208, 220), "Hook / swing", 1, 2, 5, "guns", "Hooks into anything. Pre-commit included."],
            woodsplitter : ["Melee Weapon", "Blade", make_colour_rgb(220, 200, 160), "Chop / crate breaker", 3, 4, 1, "melee", "Splits crates like a monolith."],
            ember        : ["Melee Weapon", "Fire", make_colour_rgb(255, 140, 60), "Slash / burn", 4, 3, 2, "melee", "Hot reload, literally."],
            frost        : ["Melee Weapon", "Ice", make_colour_rgb(170, 240, 255), "Slash / freeze", 3, 3, 2, "melee", "Freeze the branch."],
            thunder      : ["Melee Weapon", "Shock", make_colour_rgb(150, 200, 255), "Cleave / chain stun", 4, 2, 2, "melee", "One hit, three tickets closed."],
            blood        : ["Melee Weapon", "Lifesteal", make_colour_rgb(230, 40, 60), "Slash / heal", 4, 3, 2, "melee", "Takes what it needs from prod."],
            exec         : ["Melee Weapon", "Execute", make_colour_rgb(200, 205, 215), "Heavy cleave", 5, 1, 3, "melee", "kill -9."],
            tomahawk     : ["Thrown Weapon", "Blade", make_colour_rgb(255, 214, 90), "Throw / returns", 3, 2, 4, "melee", "Always returns. Unlike borrowed chargers."],
            venom        : ["Melee Weapon", "Poison", make_colour_rgb(120, 255, 90), "Slash / poison", 3, 4, 2, "melee", "Memory leak: slow, but it never stops."],
            void         : ["Melee Weapon", "Void", make_colour_rgb(170, 90, 255), "Heavy cleave / stun", 5, 2, 3, "melee", "rm -rf / --no-preserve-root"],
            neon         : ["Melee Weapon", "Shock", make_colour_rgb(255, 80, 200), "Rapid slash", 2, 5, 2, "melee", "Runs at 144 swings a second. Allegedly."],
            solar        : ["Melee Weapon", "Fire", make_colour_rgb(255, 210, 90), "Cleave / burn / heal", 4, 3, 3, "melee", "Ships at sunrise. Always."]
        };
    }
    if (variable_struct_exists(info, _key)) return variable_struct_get(info, _key);
    // a weapon with no entry above (the newer ones): a generic card from its stats, so the WEAPONS screen can't crash
    var _w = kd_weapon_get(_key);
    var _nm = is_undefined(_w) ? "Weapon" : _w.name;
    return ["Ranged Weapon", "Energy", make_colour_rgb(90, 200, 255), (!is_undefined(_w) && _w.auto) ? "Full auto" : "Single shot", 3, 3, 3, "energy", _nm + ": fresh off the build server."];
}

function kd_wp_filters()
{
    static f = [["all", "All"], ["guns", "Guns"], ["melee", "Melee"], ["energy", "Energy"], ["elemental", "Elemental"], ["explosive", "Explosive"]];
    return f;
}

/// the weapons shown with the current filter
function kd_wp_list()
{
    var _order  = kd_weapon_order();
    var _filter = kd_wp_filters();
    var _f = _filter[wp_filter][0];
    var _out = [];
    for (var _i = 0; _i < array_length(_order); _i++)
    {
        var _info = kd_weapon_info(_order[_i]);
        if (_f == "all" || _info[7] == _f) array_push(_out, _order[_i]);
    }
    return _out;
}

function kd_wp_card_rect(_i)
{
    var _x = 84 + (_i mod 4) * 118;
    var _y = 140 + (_i div 4) * 118;
    return [_x, _y, _x + 104, _y + 104];
}

function kd_wp_open()
{
    var _order = kd_weapon_order();
    wp_open   = true;
    wp_t      = 0;
    wp_filter = 0;
    wp_sel    = (global.kd_weapon != "") ? global.kd_weapon : _order[0];
    kd_sfx(snd_ui_open);
}

function kd_wp_equip(_key)
{
    if (!kd_weapon_owned(_key)) { kd_toast("Not found yet", make_colour_rgb(255, 110, 110)); kd_sfx(snd_ui_close); return; }
    var _p = instance_find(obj_player, 0);
    if (_p != noone) kd_equip(_p, _key);
    global.kd_weapon_out = true;
    kd_sfx(snd_holster, 0.05);
    kd_sfx(snd_confirm);
    kd_toast("Equipped: " + kd_weapon_get(_key).name, kd_nx().teal);
    wp_open = false;
}

function kd_wp_step(_mx, _my, _click)
{
    wp_t += 1;
    var _in_main = point_in_rectangle(_mx, _my, 56, 36, 1060, 684);
    var _in_side = point_in_rectangle(_mx, _my, 1076, 96, 1240, 420);
    if (kd_key_pressed(vk_escape) || kd_key_pressed(vk_tab)
        || (_click && (point_in_rectangle(_mx, _my, 1012, 48, 1046, 82) || point_in_rectangle(_mx, _my, 930, 640, 1046, 668) || (!_in_main && !_in_side))))
    {
        wp_open = false;
        kd_sfx(snd_ui_close);
        return;
    }
    // the star tab = skill tree
    if (_click && point_in_rectangle(_mx, _my, 560, 70, 640, 106))
    {
        wp_open = false;
        skills_open = true;          // the CHARACTER menu (scr_kd_inv), on its Skills tab
        inv_tab  = 1;
        inv_sel  = undefined;
        st_hover = "";
        kd_sfx(snd_ui_open);
        return;
    }
    // filters
    var _filters = kd_wp_filters();
    for (var _i = 0; _i < array_length(_filters); _i++)
    {
        var _fy = 110 + _i * 50;
        if (_click && wp_filter != _i && point_in_rectangle(_mx, _my, 1088, _fy, 1228, _fy + 40))
        {
            wp_filter = _i;
            kd_sfx(snd_ui_click, 0.1);
            var _l = kd_wp_list();
            if (kd_array_index(_l, wp_sel) < 0) wp_sel = _l[0];
        }
    }
    // keyboard: move around the grid
    var _list = kd_wp_list();
    var _n = array_length(_list);
    var _sel = max(0, kd_array_index(_list, wp_sel));
    var _mv = 0;
    if (kd_key_pressed(vk_left)  || kd_key_pressed(ord("A"))) _mv -= 1;
    if (kd_key_pressed(vk_right) || kd_key_pressed(ord("D"))) _mv += 1;
    if (kd_key_pressed(vk_up)    || kd_key_pressed(ord("W"))) _mv -= 4;
    if (kd_key_pressed(vk_down)  || kd_key_pressed(ord("S"))) _mv += 4;
    if (_mv != 0)
    {
        _sel = clamp(_sel + _mv, 0, _n - 1);
        wp_sel = _list[_sel];
        kd_sfx(snd_ui_click, 0.1);
    }
    // mouse: hover looks, click equips
    for (var _j = 0; _j < _n; _j++)
    {
        var _r = kd_wp_card_rect(_j);
        if (!point_in_rectangle(_mx, _my, _r[0], _r[1], _r[2], _r[3])) continue;
        if (wp_sel != _list[_j]) { wp_sel = _list[_j]; kd_sfx(snd_ui_click, 0.1); }
        if (_click) { kd_wp_equip(_list[_j]); return; }
    }
    if (kd_key_pressed(ord("E")) || kd_key_pressed(vk_enter)
        || (_click && point_in_rectangle(_mx, _my, 796, 640, 920, 668))) kd_wp_equip(wp_sel);
}

function kd_wp_draw(_mx, _my)
{
    var _c = kd_nx();
    draw_set_font(KD_FONT_TEXT);
    draw_set_halign(fa_left);
    draw_set_valign(fa_top);
    draw_set_alpha(0.6);
    draw_set_colour(c_black);
    draw_rectangle(0, 0, 1280, 720, false);
    draw_set_alpha(1);
    kd_nx_panel(56, 36, 1060, 684, 0.97);
    kd_nx_panel(1076, 96, 1240, 420, 0.97);

    // header: WEAPONS + tab capsule (weapons / skill tree)
    draw_set_colour(_c.teal);
    kd_title_text(84, 70, "WEAPONS", 1.2, 1.2, 0);
    draw_set_colour(_c.ink);
    draw_roundrect_ext(468, 66, 648, 110, 12, 12, false);
    draw_set_colour(_c.line);
    draw_roundrect_ext(468, 66, 648, 110, 12, 12, true);
    draw_set_colour(_c.teal_dk);
    draw_roundrect_ext(476, 70, 556, 106, 9, 9, false);
    kd_nx_weapon_icon("keris", 516, 88, 46, 2, -1, true, 1);
    draw_set_colour(point_in_rectangle(_mx, _my, 560, 70, 640, 106) ? c_white : _c.dim);
    kd_nx_star(600, 88, 12);
    kd_nx_key(420, 75, "TAB");
    kd_nx_key(662, 75, "K");
    draw_set_colour(_c.dim);
    draw_text_transformed(704, 80, "skill tree", kd_ts(0.7), kd_ts(0.7), 0);
    draw_set_colour(_c.line);
    draw_line_width(76, 124, 1040, 124, 1.5);

    // grid
    var _order = kd_weapon_order();
    var _labels = kd_weapon_key_labels();
    var _list = kd_wp_list();
    for (var _j = 0; _j < max(12, min(16, array_length(_list))); _j++)     // 4 x 3 cards, a 4th row when there are more
    {
        var _r = kd_wp_card_rect(_j);
        if (_j >= array_length(_list))
        {
            draw_set_alpha(0.4);
            draw_set_colour(_c.card);
            draw_roundrect_ext(_r[0], _r[1], _r[2], _r[3], 10, 10, false);
            draw_set_alpha(1);
            continue;
        }
        var _k = _list[_j];
        var _on = (_k == wp_sel);
        kd_nx_card(_r[0], _r[1], _r[2], _r[3], _on, point_in_rectangle(_mx, _my, _r[0], _r[1], _r[2], _r[3]));
        var _bob = _on ? sin(wp_t / 10) * 2 : 0;
        kd_nx_weapon_icon(_k, (_r[0] + _r[2]) / 2, (_r[1] + _r[3]) / 2 + _bob, 78, 4, _on ? _c.teal : _c.teal_dk, kd_weapon_owned(_k), 1);
        if (_k == global.kd_weapon)
        {
            draw_set_colour(_c.teal);
            draw_roundrect_ext(_r[0] + 6, _r[1] + 6, _r[0] + 18, _r[1] + 18, 3, 3, false);
        }
        draw_set_colour(_c.dim);
        draw_set_halign(fa_right);
        draw_text_transformed(_r[2] - 6, _r[3] - 20, _labels[kd_array_index(_order, _k)], kd_ts(0.6), kd_ts(0.6), 0);
        draw_set_halign(fa_left);
    }

    // in hand (under the grid)
    if (global.kd_weapon != "")
    {
        draw_set_colour(_c.dim);
        draw_text_transformed(84, 520, "IN HAND", kd_ts(0.7), kd_ts(0.7), 0);
        draw_set_colour(_c.card);
        draw_roundrect_ext(84, 546, 160, 610, 8, 8, false);
        kd_nx_weapon_icon(global.kd_weapon, 122, 578, 60, 3, _c.teal_dk, true, 1);
        draw_set_colour(_c.text);
        draw_text_transformed(176, 556, kd_weapon_get(global.kd_weapon).name, kd_ts(0.9), kd_ts(0.9), 0);
        draw_set_colour(_c.dim);
        draw_text_transformed(176, 582, global.kd_weapon_out ? "drawn" : "holstered", kd_ts(0.7), kd_ts(0.7), 0);
    }
    var _found = 0;
    for (var _i = 0; _i < array_length(_order); _i++) if (kd_weapon_owned(_order[_i])) _found += 1;
    draw_set_colour(_c.dim);
    draw_text_transformed(84, 640, string(array_length(_list)) + " of " + string(array_length(_order)) + " weapons  |  " + string(_found) + " found", 0.7, 0.7, 0);

    // detail pane
    var _wp = kd_weapon_get(wp_sel);
    var _info = kd_weapon_info(wp_sel);
    var _dx = 576;
    var _dw = 460;
    draw_set_colour(_c.ink);
    kd_title_text(_dx + 2, 142, string_upper(_wp.name), 1.6, 1.6, 0);
    draw_set_colour(_c.teal);
    kd_title_text(_dx, 140, string_upper(_wp.name), 1.6, 1.6, 0);
    var _cx = _dx;
    _cx += kd_nx_chip(_cx, 186, _info[0], _c.teal, _c.ink) + 8;
    _cx += kd_nx_chip(_cx, 186, _info[1], _info[2], _c.ink) + 8;
    kd_nx_chip(_cx, 186, _info[3], _c.lav, _c.ink);
    draw_set_colour(_c.line);
    draw_line_width(_dx, 224, _dx + _dw, 224, 1.5);
    draw_set_colour(_c.text);
    draw_text_ext_transformed(_dx, 238, _wp.desc, 28, _dw / kd_ts(0.85), kd_ts(0.85), kd_ts(0.85), 0);
    var _rows = [["Damage", _info[4]], ["Fire rate", _info[5]], ["Range", _info[6]]];
    for (var _i = 0; _i < 3; _i++)
    {
        draw_set_colour(_c.pink);
        draw_text_transformed(_dx, 300 + _i * 32, _rows[_i][0], kd_ts(0.85), kd_ts(0.85), 0);
        kd_nx_diamonds(_dx + 130, 300 + _i * 32, _rows[_i][1]);
    }
    draw_set_colour(_c.line);
    draw_line_width(_dx, 404, _dx + _dw, 404, 1.5);
    draw_set_colour(_c.lav);
    draw_text_ext_transformed(_dx, 418, "Manual:  key " + _labels[kd_array_index(_order, wp_sel)] + " or the mouse wheel switches to it in game.", 28, _dw / kd_ts(0.85), kd_ts(0.85), kd_ts(0.85), 0);
    draw_set_colour(_c.line);
    draw_line_width(_dx, 478, _dx + _dw, 478, 1.5);
    draw_set_colour(_c.dim);
    draw_text_ext_transformed(_dx, 492, "\"" + _info[8] + "\"", 28, _dw / kd_ts(0.85), kd_ts(0.85), kd_ts(0.85), 0);
    draw_set_colour(_c.line);
    draw_line_width(_dx, 538, _dx + _dw, 538, 1.5);
    if (wp_sel == global.kd_weapon)
    {
        draw_set_colour(_c.teal);
        draw_text_transformed(_dx, 552, "IN YOUR HAND", kd_ts(0.8), kd_ts(0.8), 0);
    }

    // filters
    var _f = kd_wp_filters();
    for (var _i = 0; _i < array_length(_f); _i++)
    {
        var _fy = 110 + _i * 50;
        var _on = (_i == wp_filter);
        var _hv = point_in_rectangle(_mx, _my, 1088, _fy, 1228, _fy + 40);
        draw_set_colour(_on ? make_colour_rgb(36, 196, 150) : (_hv ? _c.card_hi : _c.card));
        draw_roundrect_ext(1088, _fy, 1228, _fy + 40, 6, 6, false);
        draw_set_colour(_on ? c_white : _c.line);
        draw_roundrect_ext(1088, _fy, 1228, _fy + 40, 6, 6, true);
        if (_on) draw_roundrect_ext(1089, _fy + 1, 1227, _fy + 39, 6, 6, true);
        draw_set_colour(_on ? _c.ink : _c.text);
        draw_text_transformed(1102, _fy + 11, _f[_i][1], kd_ts(0.85), kd_ts(0.85), 0);
    }

    // footer
    kd_nx_hint(796, 640, "E", "CONFIRM");
    kd_nx_hint(930, 640, "ESC", "BACK");
    kd_nx_close(1012, 48, 1046, 82, point_in_rectangle(_mx, _my, 1012, 48, 1046, 82));
    draw_set_colour(c_white);
    draw_set_alpha(1);
}

// =====================================================================
// CHARACTER CREATOR
// =====================================================================
/// [look key, colour key, tab name, colour label, icon focus]
function kd_cz_tabs()
{
    static t = [["hair", "hair_col", "HAIR", "Hair colour", "head"],
                ["face", "skin", "FACE", "Skin tone", "head"],
                ["top", "top_col", "TOP", "Top colour", "torso"],
                ["bottom", "bottom_col", "BOTTOM", "Bottom colour", "legs"],
                ["acc", "acc_col", "ACCESSORY", "Tint", "head"],
                ["hand", "hand_col", "HANDS", "Glow colour", "torso"],
                ["back", "back_col", "BACK", "Tint", "torso"],
                ["", "", "PRESETS", "", "full"]];
    return t;
}

function kd_cz_names(_key)
{
    var _d = kd_custom_data();
    switch (_key)
    {
        case "hair":       return _d.hair_names;
        case "face":       return _d.face_names;
        case "top":        return _d.top_names;
        case "bottom":     return _d.bottom_names;
        case "acc":        return _d.acc_names;
        case "acc_col":    return _d.acc_col_names;
        case "hand":       return _d.hand_names;
        case "hand_col":   return _d.hand_col_names;
        case "back":       return _d.back_names;
        case "back_col":   return _d.back_col_names;
        case "hair_col":   return _d.hair_col_names;
        case "skin":       return _d.skin_names;
        case "top_col":    return _d.top_col_names;
        case "bottom_col": return _d.bottom_col_names;
    }
    return [];
}

function kd_cz_cols(_key)
{
    var _d = kd_custom_data();
    switch (_key)
    {
        case "hair_col":   return _d.hair_cols;
        case "skin":       return _d.skin_cols;
        case "top_col":    return _d.top_cols;
        case "bottom_col": return _d.bottom_cols;
        case "acc_col":    return _d.acc_cols;
        case "hand_col":   return _d.hand_cols;
        case "back_col":   return _d.back_cols;
    }
    return [];
}

function kd_cz_tab_rect(_i)     { var _x = 640 - (array_length(kd_cz_tabs()) * 70 - 6) / 2 + _i * 70; return [_x, 66, _x + 64, 112]; }   // centred, however many tabs
/// option cards: 4 big ones a row, or 6 smaller ones when there are more than 12 options (so they all fit)
function kd_cz_grid(_n)          { return (_n > 24) ? [8, 50, 55] : ((_n > 12) ? [6, 64, 72] : [4, 100, 112]); }   // (long lists: 8 a row)     // [per row, card size, step]
function kd_cz_card_rect(_i, _n = 0) { var _g = kd_cz_grid(_n); var _x = 436 + (_i mod _g[0]) * _g[2]; var _y = 140 + (_i div _g[0]) * _g[2]; return [_x, _y, _x + _g[1], _y + _g[1]]; }
function kd_cz_preset_rect(_i)  { var _x = 436 + (_i mod 4) * 116; var _y = 192 + (_i div 4) * 184; return [_x, _y, _x + 110, _y + 172]; }
function kd_cz_gender_rect(_i) { var _x = 436 + _i * 228; return [_x, 140, _x + 220, 180]; }   // BOY (preset 0, KD) / GIRL (preset 1, Maya)
/// a tap / click on rect _r, its area grown by _px / _py so the gaps between cards don't swallow taps (phones: a bit more)
function kd_cz_hit(_mx, _my, _r, _px, _py)
{
    if (kd_touch_on()) _py += 6;
    if (!point_in_rectangle(_mx, _my, _r[0] - _px, _r[1] - _py, _r[2] + _px, _r[3] + _py)) return false;
    cz_tapfx = select_t; cz_taprect = _r;          // (kd_cz_draw flashes the target that was hit)
    return true;
}
function kd_cz_pick_preset(_i)
{
    cz_preset = _i;
    cz_look = kd_look_copy(kd_preset_get(_i).look);
    // still on a preset's name? take the new one (a name you typed yourself is kept)
    for (var _k = 0; _k < kd_preset_count(); _k++) if (global.kd_name == kd_preset_get(_k).name) { global.kd_name = kd_preset_get(_i).name; kd_name_save(); break; }
}
function kd_cz_swatch_rect(_i, _y) { var _x = 436 + _i * 44; return [_x, _y, _x + 36, _y + 36]; }
function kd_cz_summary_rect(_i) { return [904, 252 + _i * 64, 1210, 304 + _i * 64]; }
function kd_cz_swatch_y(_n)     { var _g = kd_cz_grid(_n); return 140 + ((_n + _g[0] - 1) div _g[0]) * _g[2] + 34; }

/// the character cropped to one part (head / torso / legs / full): the sprite icon of an option
function kd_cz_icon(_x, _y, _w, _h, _look, _focus)
{
    if (!variable_global_exists("kd_cz_surfs")) global.kd_cz_surfs = {};
    var _sw = ceil(_w);
    var _sh = ceil(_h);
    var _key = string(_sw) + "x" + string(_sh);
    var _surf = -1;
    if (variable_struct_exists(global.kd_cz_surfs, _key)) _surf = variable_struct_get(global.kd_cz_surfs, _key);
    if (!surface_exists(_surf))
    {
        _surf = surface_create(_sw, _sh);
        variable_struct_set(global.kd_cz_surfs, _key, _surf);
    }
    var _s, _feet;
    switch (_focus)
    {
        case "head":  _s = 4.6 * min(_w, _h) / 100; _feet = _sh / 2 + 21 * _s; break;
        case "torso": _s = 6 * min(_w, _h) / 100;   _feet = _sh / 2 + 11 * _s; break;
        case "legs":  _s = 6 * min(_w, _h) / 100;   _feet = _sh / 2 + 5 * _s;  break;
        default:      _s = _h / 34;                 _feet = _sh * 0.94;        break;
    }
    surface_set_target(_surf);
    draw_clear_alpha(c_black, 0);
    kd_draw(_sw / 2, _feet, 1, "idle", 0, _look, _s, c_white, 1, false);
    surface_reset_target();
    draw_surface(_surf, _x, _y);
}

/// just ONE part's sprite (no rest of the body), fitted and centred in the box: the option icons.
/// _key = "hair" / "face" / "top" / "bottom". The part layers all share one canvas + origin, so they line up.
function kd_cz_part_icon(_x, _y, _w, _h, _look, _key)
{
    var _d = kd_custom_data();
    var _parts = [];                                            // [sprite, frame] back to front
    if (_key == "hand")
    {
        // the hand itself (sleeve + fist + details + glow), big and crisp: the hand art spans cols 11-19, rows 18-26
        var _hd = kd_custom_data(), _hti = variable_struct_exists(_look, "hand") ? _look.hand : 0;
        if (_hti < array_length(_hd.hand_full_spr) && _hd.hand_full_spr[_hti] != -1)
        {
            // a full-size hand (the gauntlet, ~16 px tall): fit its whole height, fist low in the card
            var _fs = max(1, floor(min(_w, _h) * 0.85 / 17));
            kd_draw_hand(round(_x + _w / 2), round(_y + _h * 0.8), 1, 1, 0, _look, _fs, 1);
            return;
        }
        var _hs = max(1, floor(min(_w, _h) * 0.8 / 11));
        kd_draw_hand(round(_x + _w / 2 - 2 * _hs), round(_y + _h / 2 + 2 * _hs), 1, 1, 0, _look, _hs, 1);
        return;
    }
    switch (_key)
    {
        case "hair":
            var _hb = _d.hair_back_spr[_look.hair];
            if (_hb != -1) array_push(_parts, [_hb, _look.hair_col * 2]);
            array_push(_parts, [_d.hair_spr[_look.hair], _look.hair_col]);
            if (_look.hair < array_length(_d.hair_bang_spr) && _d.hair_bang_spr[_look.hair] != -1) array_push(_parts, [_d.hair_bang_spr[_look.hair], _look.hair_col]);   // + its bang
            break;
        case "face":   array_push(_parts, [_d.face_spr[_look.face], _look.skin]); break;
        case "top":    array_push(_parts, [_d.top_spr[_look.top], _look.top_col]); break;
        case "back":
            // the back item on its own: all of a tail's pieces (they line up unturned), one wing, the backpack...
            var _bk = variable_struct_exists(_look, "back") ? _look.back : 0;
            if (_bk > 0 && _d.back_spr[_bk] != -1) { for (var _bf = 0; _bf < sprite_get_number(_d.back_spr[_bk]); _bf++) array_push(_parts, [_d.back_spr[_bk], _bf]); }
            else
            {
                draw_set_colour(make_colour_rgb(120, 160, 132));
                draw_circle(_x + _w / 2, _y + _h / 2, min(_w, _h) * 0.22, true);
                draw_line_width(_x + _w / 2 - min(_w, _h) * 0.16, _y + _h / 2 + min(_w, _h) * 0.16, _x + _w / 2 + min(_w, _h) * 0.16, _y + _h / 2 - min(_w, _h) * 0.16, 2);
                draw_set_colour(c_white);
            }
            break;
        case "acc":
            var _ai = variable_struct_exists(_look, "acc") ? _look.acc : 0;
            if (_ai > 0 && _d.acc_spr[_ai] != -1) array_push(_parts, [_d.acc_spr[_ai], 0]);
            else
            {
                // "None": a crossed-out circle
                draw_set_colour(make_colour_rgb(120, 160, 132));
                draw_circle(_x + _w / 2, _y + _h / 2, min(_w, _h) * 0.22, true);
                draw_line_width(_x + _w / 2 - min(_w, _h) * 0.16, _y + _h / 2 + min(_w, _h) * 0.16, _x + _w / 2 + min(_w, _h) * 0.16, _y + _h / 2 - min(_w, _h) * 0.16, 2);
                draw_set_colour(c_white);
            }
            break;
        case "bottom":
            array_push(_parts, [spr_cz_legs, _look.bottom_col * 7]);
            if (_d.leg_skin_spr[_look.bottom] != -1) array_push(_parts, [_d.leg_skin_spr[_look.bottom], 0, _d.skin_cols[_look.skin]]);   // bare legs, in skin tone
            if (_d.leg_fx_spr[_look.bottom] != -1)   array_push(_parts, [_d.leg_fx_spr[_look.bottom], 0]);
            var _sk = _d.skirt_spr[_look.bottom];
            if (_sk != -1) array_push(_parts, [_sk, _look.bottom_col]);
            break;
    }
    if (array_length(_parts) == 0) return;
    // the box round all the layers, relative to the shared origin
    var _l = 99999, _t = 99999, _r = -99999, _b = -99999;
    for (var i = 0; i < array_length(_parts); i++)
    {
        var _s0 = _parts[i][0];
        var _ox = sprite_get_xoffset(_s0), _oy = sprite_get_yoffset(_s0);
        _l = min(_l, sprite_get_bbox_left(_s0) - _ox);
        _r = max(_r, sprite_get_bbox_right(_s0) + 1 - _ox);
        _t = min(_t, sprite_get_bbox_top(_s0) - _oy);
        _b = max(_b, sprite_get_bbox_bottom(_s0) + 1 - _oy);
    }
    var _bw = _r - _l, _bh = _b - _t;
    var _sc = floor(min(_w * 0.8 / _bw, _h * 0.8 / _bh));      // whole-number scale = crisp pixels
    if (_sc < 1) _sc = min(_w * 0.8 / _bw, _h * 0.8 / _bh);
    var _dx = round(_x + _w / 2 - (_l + _r) / 2 * _sc);
    var _dy = round(_y + _h / 2 - (_t + _b) / 2 * _sc);
    var _tint = c_white;                                        // a mask shows in its chosen tint
    if (_key == "acc" && variable_struct_exists(_look, "acc_col")) _tint = kd_custom_data().acc_cols[_look.acc_col];
    if (_key == "back" && variable_struct_exists(_look, "back_col")) _tint = kd_custom_data().back_cols[_look.back_col];
    for (var j = 0; j < array_length(_parts); j++) draw_sprite_ext(_parts[j][0], _parts[j][1], _dx, _dy, _sc, _sc, 0, (array_length(_parts[j]) > 2) ? _parts[j][2] : _tint, 1);   // (a part can bring its own tint)
}

/// a copy of the look being edited with one part changed
// ---------------------------------------------------------------- USERNAME (in the creator's right column)
// Click the box to type (it uses obj_game's name_editing: Enter saves, Esc cancels, clicking elsewhere saves).
// The name shows on your name plate / HUD / chat and is kept between sessions (KD_GEAR_FILE, [player] name).
#macro KD_NAME_MAX 16
function kd_cz_name_rect() { return [70, 84, 316, 124]; }
function kd_cz_img_rect()  { return [84, 556, 344, 590]; }     // HEAD IMAGE button: bottom of the character preview (web only)
function kd_cz_img_x()     { return [352, 556, 396, 590]; }    // remove the head image      // right under the "CREATE YOUR BUILDER" title
function kd_name_save()
{
    ini_open(KD_GEAR_FILE);
    ini_write_string("player", "name", global.kd_name);
    ini_close();
}
function kd_name_load()
{
    ini_open(KD_GEAR_FILE);
    var _n = ini_read_string("player", "name", "");
    ini_close();
    if (string_replace_all(_n, " ", "") != "") global.kd_name = string_copy(_n, 1, KD_NAME_MAX);
}
/// (obj_game) start typing into the username box
function kd_cz_name_begin()
{
    name_editing    = true;
    keyboard_string = global.kd_name;
    chat_text       = global.kd_name;
    kd_sfx(snd_ui_click);
}

function kd_cz_with(_key, _v)
{
    var _l = kd_look_copy(cz_look);
    kd_look_set(_l, _key, _v);
    return _l;
}

/// _mode "start" = right after START (no Back; the KD Lobby intro plays when you confirm), "lab" = Character Lab station
function kd_cz_open(_mode)
{
    select_open = true;
    cz_mode     = _mode;
    cz_tab      = 0;
    cz_preset   = -1;
    cz_tapfx    = -100;
    cz_taprect  = [0, 0, 0, 0];
    // a new run starts with no gear: take off the mask / hat a past run left on
    if (_mode == "start" || _mode == "single")
    {
        global.kd_equip = { head : 0, face : 0 };
        kd_gear_sync_look();
        kd_gear_save();
    }
    cz_look     = kd_look_copy(global.kd_look);
    cz_look.acc2 = 0;       // the creator shows you without worn gear (it stays worn - kd_gear_sync_look puts it back on confirm)
    if (_mode == "start" || _mode == "single") { cz_look.acc = 0; }
    kd_sfx(snd_ui_open);
}

function kd_cz_confirm()
{
    global.kd_look = kd_look_copy(cz_look);
    // the accessory picked here is worn as gear (scr_kd_gear): its basic version in its slot, found gear is kept
    kd_gear_from_creator(global.kd_look.acc, global.kd_look.acc_col);
    with (obj_player) { kd_apply_look(id, global.kd_look); kd_skills_apply(id); }   // (an accessory's power-up applies now)
    kd_toast("New look saved!", make_colour_rgb(64, 226, 110));
    kd_sfx(snd_confirm);
    if (first_select)
    {
        first_select = false;
        kd_add_exp(20, "Customised your builder");
    }
    select_open = false;
    if (cz_mode == "start") global.kd_intro_wait = false;          // now drop into the KD Lobby
    else if (cz_mode == "single") { }                               // Singleplayer: straight into the robot room
    else
    {
        global.kd_arrive_fx = true;                                 // Character Lab: on to the Showcase Hall
        kd_use_door("door_lab");
    }
}

function kd_cz_step(_mx, _my, _click)
{
    var _tabs = kd_cz_tabs();
    var _nt = array_length(_tabs);
    var _t = _tabs[cz_tab];
    var _snd = false;
    if (kd_key_pressed(ord("Q"))) { cz_tab = (cz_tab - 1 + _nt) mod _nt; _snd = true; }
    if (kd_key_pressed(ord("E"))) { cz_tab = (cz_tab + 1) mod _nt; _snd = true; }
    var _left  = kd_key_pressed(vk_left)  || kd_key_pressed(ord("A"));
    var _right = kd_key_pressed(vk_right) || kd_key_pressed(ord("D"));
    var _up    = kd_key_pressed(vk_up)    || kd_key_pressed(ord("W"));
    var _down  = kd_key_pressed(vk_down)  || kd_key_pressed(ord("S"));
    if (_t[0] != "")
    {
        var _n  = array_length(kd_cz_names(_t[0]));
        var _nc = array_length(kd_cz_cols(_t[1]));
        if (_left)  { kd_look_set(cz_look, _t[0], (kd_look_get(cz_look, _t[0]) - 1 + _n) mod _n); _snd = true; }
        if (_right) { kd_look_set(cz_look, _t[0], (kd_look_get(cz_look, _t[0]) + 1) mod _n); _snd = true; }
        if (_up)    { kd_look_set(cz_look, _t[1], (kd_look_get(cz_look, _t[1]) - 1 + _nc) mod _nc); _snd = true; }
        if (_down)  { kd_look_set(cz_look, _t[1], (kd_look_get(cz_look, _t[1]) + 1) mod _nc); _snd = true; }
    }
    else
    {
        var _np = kd_preset_count();
        var _p = cz_preset;
        if (_left)  _p = (_p - 1 + _np) mod _np;
        if (_right) _p = (_p + 1) mod _np;
        if (_up)    _p = (_p - 4 + _np * 2) mod _np;
        if (_down)  _p = (_p + 4) mod _np;
        if (_p != cz_preset && _p >= 0) { kd_cz_pick_preset(_p); _snd = true; }
    }
    if (kd_key_pressed(ord("R"))) { cz_look = kd_look_random(); cz_preset = -1; _snd = true; }
    if (_click)
    {
        var _nr = kd_cz_name_rect();
        if (kd_cz_hit(_mx, _my, _nr, 4, 4)) { kd_cz_name_begin(); return; }
        for (var _i = 0; _i < _nt; _i++)
        {
            var _r = kd_cz_tab_rect(_i);
            if (kd_cz_hit(_mx, _my, _r, 3, 10)) { cz_tab = _i; _snd = true; }
        }
        if (_t[0] != "")
        {
            var _names = kd_cz_names(_t[0]);
            for (var _i = 0; _i < array_length(_names); _i++)
            {
                var _r = kd_cz_card_rect(_i, array_length(_names)), _gp = (kd_cz_grid(array_length(_names))[2] - kd_cz_grid(array_length(_names))[1]) div 2;
                if (kd_cz_hit(_mx, _my, _r, _gp, _gp)) { kd_look_set(cz_look, _t[0], _i); cz_preset = -1; _snd = true; }
            }
            var _cols = kd_cz_cols(_t[1]);
            var _sy = kd_cz_swatch_y(array_length(_names));
            for (var _i = 0; _i < array_length(_cols); _i++)
            {
                var _r = kd_cz_swatch_rect(_i, _sy);
                if (kd_cz_hit(_mx, _my, _r, 4, 8)) { kd_look_set(cz_look, _t[1], _i); cz_preset = -1; _snd = true; }
            }
        }
        else
        {
            for (var _i = 0; _i < kd_preset_count(); _i++)
            {
                var _r = kd_cz_preset_rect(_i);
                if (kd_cz_hit(_mx, _my, _r, 3, 6)) { kd_cz_pick_preset(_i); _snd = true; }
            }
            for (var _i = 0; _i < 2; _i++)
            {
                var _r = kd_cz_gender_rect(_i);
                if (kd_cz_hit(_mx, _my, _r, 4, 0)) { kd_cz_pick_preset(_i); _snd = true; }
            }
        }
        if (kd_cz_hit(_mx, _my, [70, 612, 236, 660], 4, 6))  { cz_look = kd_look_random(); cz_preset = -1; _snd = true; }
        if (kd_cz_hit(_mx, _my, [244, 612, 410, 660], 4, 6)) { cz_look = kd_look_copy(global.kd_look); cz_preset = -1; _snd = true; }
        if (cz_mode != "start" && cz_mode != "single" && kd_cz_hit(_mx, _my, [858, 612, 1000, 660], 5, 6)) { select_open = false; kd_sfx(snd_ui_close); return; }
        if (kd_cz_hit(_mx, _my, [1010, 612, 1210, 660], 5, 10)) { kd_cz_confirm(); return; }
    }
    if (_snd) kd_sfx(snd_ui_click, 0.1);
    if (kd_key_pressed(vk_enter)) { kd_cz_confirm(); return; }
    if (kd_key_pressed(vk_escape) && cz_mode != "start" && cz_mode != "single") { select_open = false; kd_sfx(snd_ui_close); }
}

/// a creator button in the inventory style: outlined; the main one solid teal. Hover = glow (+ fill).
function kd_cz_button(_x1, _y1, _x2, _y2, _label, _main, _mx, _my)
{
    var _h = point_in_rectangle(_mx, _my, _x1, _y1, _x2, _y2);
    if (_main || _h) kd_glow_rect(_x1, _y1, _x2, _y2, KD_INV_GREEN, _main ? (_h ? 1.2 : 0.7) : 0.8);
    draw_set_colour(_main ? (_h ? merge_colour(KD_INV_GREEN, c_white, 0.25) : KD_INV_GREEN) : (_h ? merge_colour(KD_INV_PANEL, KD_INV_GREEN, 0.25) : KD_INV_INK));
    draw_rectangle(_x1, _y1, _x2, _y2, false);
    draw_set_colour(_main ? KD_INV_GREEN : (_h ? KD_INV_GREEN : KD_INV_LINE));
    draw_rectangle(_x1, _y1, _x2, _y2, true);
    draw_set_halign(fa_center);
    draw_set_valign(fa_middle);
    draw_set_colour(_main ? KD_INV_INK : (_h ? KD_INV_TITLE : KD_INV_DIM));
    if (kd_touch_on()) { var _kb = string_pos("  [", _label); if (_kb > 0) _label = string_copy(_label, 1, _kb - 1); }   // (phones: no key hints)
    var _ls = kd_fit_scale(_label, _main ? 1 : kd_ts(0.8), _x2 - _x1 - 14);     // (shrinks only if it wouldn't fit)
    draw_text_transformed((_x1 + _x2) / 2, (_y1 + _y2) / 2 + 1, _label, _ls, _ls, 0);
    draw_set_valign(fa_top);
    draw_set_halign(fa_left);
}

/// "Messy" -> the tab name with a capital first letter only ("HAIR" -> "Hair")
function kd_cz_title_case(_s) { return string_upper(string_char_at(_s, 1)) + string_lower(string_delete(_s, 1, 1)); }

/// a label + value row for the creator's right column (value in pink; an optional colour swatch before it)
function kd_cz_info_row(_y, _label, _val, _swatch = -1)
{
    draw_set_colour(kd_touch_on() ? KD_INV_TITLE : KD_INV_DIM);
    var _ls = kd_fit_scale(_label, kd_ts(0.72), 100);
    draw_text_transformed(904, _y, _label, _ls, _ls, 0);
    var _vx = 1010;
    if (_swatch != -1)
    {
        draw_set_colour(_swatch);
        draw_rectangle(_vx, _y + 1, _vx + 12, _y + 13, false);
        draw_set_colour(KD_INV_LINE);
        draw_rectangle(_vx, _y + 1, _vx + 12, _y + 13, true);
        _vx += 20;
    }
    draw_set_colour(KD_INV_YEL);
    var _vs = kd_fit_scale(_val, kd_ts(0.8), 1206 - _vx);
    draw_text_transformed(_vx, _y, _val, _vs, _vs, 0);
}

/// the CHARACTER CREATOR, in the same look as the inventory (scr_kd_inv): slate glass, grey frame, teal glows,
/// white titles, pink values. Every rectangle here is the one kd_cz_step clicks on.
function kd_cz_draw(_mx, _my)
{
    var _d = kd_custom_data();
    var _tabs = kd_cz_tabs();
    var _t = _tabs[cz_tab];
    var _start = (cz_mode == "start" || cz_mode == "single");     // first time: no Back button, "LET'S GO"
    draw_set_font(KD_FONT_TEXT);
    draw_set_halign(fa_left);
    draw_set_valign(fa_top);
    // backdrop: solid at the start, otherwise the game shows dimmed behind
    draw_set_alpha(_start ? 1 : 0.55);
    draw_set_colour(_start ? KD_INV_INK : c_black);
    draw_rectangle(0, 0, 1280, 720, false);
    draw_set_alpha(1);
    // the window
    draw_set_alpha(0.94);
    draw_set_colour(KD_INV_PANEL);
    draw_rectangle(40, 28, 1240, 692, false);
    draw_set_alpha(1);
    kd_glow_rect(40, 28, 1240, 692, KD_INV_GREEN, 0.4);
    draw_set_colour(make_colour_rgb(150, 158, 178));
    draw_rectangle(40, 28, 1240, 692, true);
    draw_rectangle(41, 29, 1239, 691, true);

    // ---------- title, top left ----------
    draw_set_font(KD_FONT_TITLE);
    kd_glow_text(70, 46, _start ? "CREATE YOUR BUILDER" : "CHARACTER LAB", KD_INV_TITLE, 1.2, 0.8, KD_INV_GREEN);
    draw_set_font(KD_FONT_TEXT);

    // ---------- tabs: a cell each with the part's sprite; the selected one glows pink, hover teal ----------
    for (var _i = 0; _i < array_length(_tabs); _i++)
    {
        var _r = kd_cz_tab_rect(_i);
        var _on = (_i == cz_tab), _hv = point_in_rectangle(_mx, _my, _r[0], _r[1], _r[2], _r[3]);
        var _edge = _on ? KD_INV_YEL : (_hv ? KD_INV_GREEN : KD_INV_LINE);
        kd_inv_cell(_r[0], _r[1], _r[2], _r[3], _edge, (_on || _hv) ? _edge : -1, _on ? 1 : 0.6);
        if (_tabs[_i][0] != "") kd_cz_part_icon(_r[0] + 10, _r[1] + 2, 44, 42, cz_look, _tabs[_i][0]);
        else kd_cz_icon(_r[0] + 10, _r[1] + 2, 44, 42, cz_look, _tabs[_i][4]);
    }
    var _t0 = kd_cz_tab_rect(0), _tl = kd_cz_tab_rect(array_length(_tabs) - 1), _ts = kd_cz_tab_rect(cz_tab);
    kd_tut_key(_t0[0] - 36, 78, "Q");                                   // (teal key chips, like BYTE's)
    kd_tut_key(_tl[2] + 12, 78, "E");
    // the selected tab's name, UNDER that tab
    draw_set_halign(fa_center);
    draw_set_colour(KD_INV_TITLE);
    draw_text_transformed((_ts[0] + _ts[2]) / 2, _ts[3] + 4, _t[2], kd_ts(0.7), kd_ts(0.7), 0);
    draw_set_halign(fa_left);

    // ---------- preview (left): a dark stage with a soft light behind the builder ----------
    draw_set_alpha(0.7);
    draw_set_colour(KD_INV_INK);
    draw_rectangle(70, 130, 410, 596, false);
    draw_set_alpha(1);
    draw_set_colour(KD_INV_LINE);
    draw_rectangle(70, 130, 410, 596, true);
    kd_glow_line(70, 130, 410, KD_INV_GREEN);
    kd_glow_dot(240, 400, 170, KD_INV_GREEN, 0.16 + 0.03 * sin(select_t / 30));
    if (cz_preset >= 0)
    {
        var _pr = kd_preset_get(cz_preset);
        draw_set_halign(fa_center);
        draw_set_colour(kd_touch_on() ? KD_INV_TITLE : KD_INV_DIM);
        draw_text_transformed(240, 146, _pr.name + "  -  " + _pr.role, kd_ts(0.72), kd_ts(0.72), 0);
        draw_set_halign(fa_left);
    }
    draw_set_colour(KD_INV_GREEN);                                     // a faint holo grid on the stage
    draw_set_alpha(0.05);
    for (var _gx = 94; _gx < 410; _gx += 24) draw_line(_gx, 160, _gx, 596);
    for (var _gy = 172; _gy < 596; _gy += 24) draw_line(70, _gy, 410, _gy);
    draw_set_alpha(1);
    gpu_set_blendmode(bm_add);                                         // the pedestal: a glowing disc under the feet
    draw_set_colour(KD_INV_GREEN);
    draw_set_alpha(0.16 + 0.04 * sin(select_t / 25)); draw_ellipse(126, 534, 354, 566, false);
    draw_set_alpha(0.22); draw_ellipse(160, 540, 320, 560, false);
    draw_set_alpha(0.6);  draw_ellipse(126, 534, 354, 566, true);
    gpu_set_blendmode(bm_normal);
    draw_set_alpha(1);
    kd_glow_line(130, 552, 350, KD_INV_GREEN);                          // the floor: a glowing line
    var _phase = (select_t div 150) mod 4;
    var _state = "idle";
    var _frame = select_t div 15;
    if (_phase == 0 || _phase == 2) { _state = "walk"; _frame = select_t div 6; }
    kd_draw(240, 540, (_phase >= 2) ? -1 : 1, _state, _frame, cz_look, 8, c_white, 1, false);

    // ---------- options (middle): sprite cards + colour swatches ----------
    if (_t[0] != "")
    {
        var _names = kd_cz_names(_t[0]);
        var _v = kd_look_get(cz_look, _t[0]);
        for (var _i = 0; _i < array_length(_names); _i++)
        {
            var _r = kd_cz_card_rect(_i, array_length(_names));
            var _on = (_v == _i), _hv = point_in_rectangle(_mx, _my, _r[0], _r[1], _r[2], _r[3]);
            var _edge = _on ? KD_INV_YEL : (_hv ? KD_INV_GREEN : KD_INV_LINE);
            kd_inv_cell(_r[0], _r[1], _r[2], _r[3], _edge, (_on || _hv) ? _edge : -1, _on ? 1.1 : 0.7);
            kd_cz_part_icon(_r[0] + 4, _r[1] + 4, _r[2] - _r[0] - 8, _r[3] - _r[1] - 8, kd_cz_with(_t[0], _i), _t[0]);   // only that part's sprite
        }
        var _cols = kd_cz_cols(_t[1]);
        var _cv = kd_look_get(cz_look, _t[1]);
        var _cnames = kd_cz_names(_t[1]);
        var _sy = kd_cz_swatch_y(array_length(_names));
        kd_inv_head(436, _sy - 30, 880, _t[3], _cnames[_cv]);
        for (var _i = 0; _i < array_length(_cols); _i++)
        {
            var _r = kd_cz_swatch_rect(_i, _sy);
            var _on = (_i == _cv), _hv = point_in_rectangle(_mx, _my, _r[0], _r[1], _r[2], _r[3]);
            if (_on || _hv) kd_glow_rect(_r[0], _r[1], _r[2], _r[3], _on ? KD_INV_YEL : KD_INV_GREEN, _on ? 1.1 : 0.7);
            draw_set_colour(_cols[_i]);
            draw_rectangle(_r[0], _r[1], _r[2], _r[3], false);
            draw_set_colour(_on ? KD_INV_YEL : (_hv ? KD_INV_GREEN : KD_INV_INK));
            draw_rectangle(_r[0], _r[1], _r[2], _r[3], true);
            if (_on) draw_rectangle(_r[0] + 1, _r[1] + 1, _r[2] - 1, _r[3] - 1, true);
        }
    }
    else
    {
        // BOY / GIRL: quick pick between KD and Maya
        for (var _i = 0; _i < 2; _i++)
        {
            var _r = kd_cz_gender_rect(_i);
            var _on = (_i == cz_preset), _hv = point_in_rectangle(_mx, _my, _r[0], _r[1], _r[2], _r[3]);
            var _edge = _on ? KD_INV_YEL : (_hv ? KD_INV_GREEN : KD_INV_LINE);
            kd_inv_cell(_r[0], _r[1], _r[2], _r[3], _edge, (_on || _hv) ? _edge : -1, _on ? 1.1 : 0.7);
            draw_set_halign(fa_center);
            draw_set_valign(fa_middle);
            draw_set_colour(_on ? KD_INV_TITLE : KD_INV_DIM);
            draw_text_transformed((_r[0] + _r[2]) / 2, (_r[1] + _r[3]) / 2, (_i == 0) ? "BOY - " + kd_preset_get(0).name : "GIRL - " + kd_preset_get(1).name, kd_ts(0.8), kd_ts(0.8), 0);
            draw_set_valign(fa_top);
            draw_set_halign(fa_left);
        }
        for (var _i = 0; _i < kd_preset_count(); _i++)
        {
            var _r = kd_cz_preset_rect(_i);
            var _pr = kd_preset_get(_i);
            var _on = (_i == cz_preset), _hv = point_in_rectangle(_mx, _my, _r[0], _r[1], _r[2], _r[3]);
            var _edge = _on ? KD_INV_YEL : (_hv ? KD_INV_GREEN : KD_INV_LINE);
            kd_inv_cell(_r[0], _r[1], _r[2], _r[3], _edge, (_on || _hv) ? _edge : -1, _on ? 1.1 : 0.7);
            if (_on) { draw_set_colour(KD_INV_YEL); draw_triangle(_r[2] - 20, _r[1], _r[2], _r[1], _r[2], _r[1] + 20, false); draw_set_colour(KD_INV_INK); draw_line_width(_r[2] - 11, _r[1] + 6, _r[2] - 8, _r[1] + 9, 2); draw_line_width(_r[2] - 8, _r[1] + 9, _r[2] - 3, _r[1] + 3, 2); }
            var _tch = kd_touch_on();
            kd_cz_icon(_r[0] + 8, _r[1] + 6, _r[2] - _r[0] - 16, _tch ? 96 : 112, _pr.look, "full");
            draw_set_halign(fa_center);
            if (!_tch)
            {
                draw_set_colour(_on ? KD_INV_TITLE : KD_INV_DIM);
                draw_text_transformed((_r[0] + _r[2]) / 2, _r[1] + 124, _pr.name, min(kd_ts(0.85), 100 / max(1, string_width(_pr.name))), min(kd_ts(0.85), 100 / max(1, string_width(_pr.name))), 0);
                draw_set_colour(KD_INV_FAINT);
                draw_text_transformed((_r[0] + _r[2]) / 2, _r[1] + 146, _pr.role, min(kd_ts(0.62), 100 / max(1, string_width(_pr.role))), min(kd_ts(0.62), 100 / max(1, string_width(_pr.role))), 0);
            }
            else
            {
                // phones: the name big and white, the role bright and WRAPPED onto two lines (shrinking it to one
                // line made "The Night Coder" unreadably small)
                var _ns2 = min(1.05, 104 / max(1, string_width(_pr.name)));
                draw_set_colour(_on ? KD_INV_YEL : KD_INV_TITLE);
                draw_text_transformed((_r[0] + _r[2]) / 2, _r[1] + 104, _pr.name, _ns2, _ns2, 0);
                var _rs = 0.8, _rl = string_replace(_pr.role, "The ", "");
                draw_set_colour(KD_INV_DIM);
                draw_text_ext_transformed((_r[0] + _r[2]) / 2, _r[1] + 130, _rl, 18 / _rs, 104 / _rs, _rs, _rs, 0);
            }
            draw_set_halign(fa_left);
        }
    }
    draw_set_colour(merge_colour(KD_INV_PANEL, KD_INV_LINE, 0.5));         // a faint divider before the right column
    draw_rectangle(888, 140, 888, 590, false);

    // ---------- right: the choice's name, then its details as clean rows (nothing overlapping) ----------
    var _title = "Presets";
    if (_t[0] != "") { var _tn = kd_cz_names(_t[0]); _title = _tn[kd_look_get(cz_look, _t[0])]; }
    else if (cz_preset >= 0) _title = kd_preset_get(cz_preset).name;
    draw_set_font(KD_FONT_TITLE);
    kd_glow_text(904, 140, string_upper(_title), KD_INV_TITLE, 1.1, 0.8, KD_INV_GREEN);
    draw_set_font(KD_FONT_TEXT);
    kd_glow_line(904, 168, 1210, KD_INV_GREEN);
    if (_t[0] != "")
    {
        var _ccols = kd_cz_cols(_t[1]);
        var _cnms  = kd_cz_names(_t[1]);
        var _ci = kd_look_get(cz_look, _t[1]);
        kd_cz_info_row(184, kd_cz_title_case(_t[2]), _title);
        kd_cz_info_row(210, kd_cz_title_case(_t[3]), _cnms[_ci], _ccols[_ci]);
        if (_t[0] == "acc")
        {
            var _ai = kd_look_get(cz_look, "acc");
            kd_cz_info_row(236, "Slot", (_ai > 0) ? string_upper(kd_gear_slot(_ai)) : "-");
            draw_set_colour((_ai > 0) ? KD_INV_GREEN : KD_INV_FAINT);
            draw_text_ext_transformed(904, 270, (_ai > 0) ? "POWER: " + kd_gear_text(kd_gear_current_for(_ai)) : "No bonus", 28, 300 / kd_ts(0.75), kd_ts(0.75), kd_ts(0.75), 0);
        }
        else if (_t[0] == "hand")
        {
            draw_set_colour(KD_INV_DIM);
            draw_text_ext_transformed(904, 244, _d.hand_desc[kd_look_get(cz_look, "hand")], 28, 300 / kd_ts(0.75), kd_ts(0.75), kd_ts(0.75), 0);
        }
        else if (_t[0] == "back")
        {
            draw_set_colour(KD_INV_DIM);
            draw_text_ext_transformed(904, 244, _d.back_desc[kd_look_get(cz_look, "back")], 28, 300 / kd_ts(0.75), kd_ts(0.75), kd_ts(0.75), 0);
        }
    }
    else
    {
        if (cz_preset >= 0) kd_cz_info_row(184, "Specialty", kd_preset_get(cz_preset).specialty);
        draw_set_colour(KD_INV_DIM);
        draw_text_transformed(904, (cz_preset >= 0) ? 214 : 184, "Start from a ready-made builder.", kd_ts(0.75), kd_ts(0.75), 0);
        // YOUR LOOK: every part and its colour, so the empty column shows what you're about to wear
        draw_set_colour(KD_INV_GREEN);
        draw_text_transformed(904, 254, "YOUR LOOK", kd_ts(0.72), kd_ts(0.72), 0);
        kd_glow_line(904, 276, 1210, KD_INV_GREEN);
        var _ry = 288;
        for (var _i = 0; _i < array_length(_tabs); _i++)
        {
            var _tt = _tabs[_i];
            if (_tt[0] == "") continue;
            var _pn = kd_cz_names(_tt[0]), _pc = kd_cz_cols(_tt[1]), _pv = kd_look_get(cz_look, _tt[0]), _cv2 = kd_look_get(cz_look, _tt[1]);
            kd_cz_info_row(_ry, kd_cz_title_case(_tt[2]), _pn[_pv], (_cv2 >= 0 && _cv2 < array_length(_pc)) ? _pc[_cv2] : -1);
            _ry += 28;
        }
    }

    // (the HEAD IMAGE is set in the KD Lobby now: the HEAD button next to PHOTO / MIC / SOUND, scr_kd_img)

    // ---------- USERNAME: a text box at the bottom of the right column ----------
    var _nr = kd_cz_name_rect();
    var _ed = name_editing, _nh = point_in_rectangle(_mx, _my, _nr[0], _nr[1], _nr[2], _nr[3]);
    var _edge = _ed ? KD_INV_YEL : (_nh ? KD_INV_GREEN : KD_INV_LINE);
    if (_ed || _nh) kd_glow_rect(_nr[0], _nr[1], _nr[2], _nr[3], _edge, _ed ? 1 : 0.6);
    draw_set_colour(KD_INV_INK);
    draw_rectangle(_nr[0], _nr[1], _nr[2], _nr[3], false);
    draw_set_colour(_edge);
    draw_rectangle(_nr[0], _nr[1], _nr[2], _nr[3], true);
    draw_set_valign(fa_middle);
    var _ny = (_nr[1] + _nr[3]) / 2 + 1;
    var _txt = _ed ? chat_text : global.kd_name;
    var _hint = _ed ? "ENTER" : (kd_touch_on() ? "TAP" : "EDIT");
    var _hs = kd_ts(0.6), _hw = string_width(_hint) * _hs + 14;
    var _ns = kd_fit_scale(_txt + " ", kd_ts(0.9), _nr[2] - _nr[0] - 24 - _hw);
    if (_txt == "" && _ed) { draw_set_colour(KD_INV_FAINT); draw_text_transformed(_nr[0] + 12, _ny, "your name", _ns, _ns, 0); }
    draw_set_colour(_ed ? KD_INV_TITLE : KD_INV_YEL);
    draw_text_transformed(_nr[0] + 12, _ny, _txt, _ns, _ns, 0);
    if (_ed && (select_t div 20) mod 2 == 0)                             // blinking caret
    {
        var _cx = _nr[0] + 13 + string_width(_txt) * _ns;
        draw_set_colour(KD_INV_GREEN);
        draw_rectangle(_cx, _ny - 9, _cx + 1, _ny + 8, false);
    }
    if (!_ed)
    {
        draw_set_halign(fa_right);
        draw_set_colour(_nh ? KD_INV_GREEN : KD_INV_FAINT);
        draw_text_transformed(_nr[2] - 10, _ny, _hint, _hs, _hs, 0);
        draw_set_halign(fa_left);
    }
    else
    {
        draw_set_halign(fa_right);
        draw_set_colour(KD_INV_GREEN);
        draw_text_transformed(_nr[2] - 10, _ny, _hint, _hs, _hs, 0);
        draw_set_halign(fa_left);
    }
    draw_set_valign(fa_top);

    // ---------- tap flash: the target that was just hit glows out for a moment ----------
    if (variable_instance_exists(id, "cz_taprect") && select_t - cz_tapfx < 14)
    {
        var _fk = (select_t - cz_tapfx) / 14, _fr = cz_taprect, _fg = 2 + _fk * 8;
        gpu_set_blendmode(bm_add);
        draw_set_colour(KD_INV_GREEN);
        draw_set_alpha(0.35 * (1 - _fk)); draw_rectangle(_fr[0], _fr[1], _fr[2], _fr[3], false);
        draw_set_alpha(0.9 * (1 - _fk));  draw_rectangle(_fr[0] - _fg, _fr[1] - _fg, _fr[2] + _fg, _fr[3] + _fg, true);
        gpu_set_blendmode(bm_normal);
        draw_set_alpha(1);
    }

    // ---------- buttons + controls ----------
    kd_cz_button(70, 612, 236, 660, "Random  [R]", false, _mx, _my);
    kd_cz_button(244, 612, 410, 660, "Reset", false, _mx, _my);
    if (!_start) kd_cz_button(858, 612, 1000, 660, "Back  [Esc]", false, _mx, _my);
    kd_cz_button(1010, 612, 1210, 660, _start ? "LET'S GO  [Enter]" : "WEAR  [Enter]", true, _mx, _my);
    var _hx = 436, _hy = 616;
    var _hk = [["A / D", "style"], ["W / S", "colour"], ["Q / E", "tab"], ["R", "random"]];
    for (var _i = 0; _i < (kd_touch_on() ? 0 : 4); _i++)            // (keyboard hints: not on a phone)
    {
        var _kx = _hx + (_i mod 2) * 200, _ky = _hy + (_i div 2) * 24;
        draw_set_colour(KD_INV_GREEN);
        draw_text_transformed(_kx, _ky, _hk[_i][0], kd_ts(0.68), kd_ts(0.68), 0);
        draw_set_colour(KD_INV_FAINT);
        draw_text_transformed(_kx + 64, _ky, _hk[_i][1], kd_ts(0.68), kd_ts(0.68), 0);
    }
    draw_set_colour(c_white);
    draw_set_alpha(1);
}
