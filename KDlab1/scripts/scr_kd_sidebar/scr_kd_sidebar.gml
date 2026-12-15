/// scr_kd_sidebar - the Stats / Inventory / Equipment side panel (left, under the HUD) + item tooltips
///
///   -Stats-      6 stats with icons (hover = what they mean)
///   -Inventory-  every weapon you own (hover = full card, click = equip it)
///   -Equipment-  the weapon in your hands, your grenades, and this run's items (with how many you hold)
///   Hover any slot: a card pops up next to the panel (name, tag chips, numbers, description) like an RPG tooltip.
///   Minimise: the [-] button on the panel. The [+] button opens it again. (I = the CHARACTER menu, scr_kd_inv)
///
/// obj_game: Step -> kd_sidebar_step(mx, my, click)   Draw GUI -> kd_sidebar_draw(mx, my) + kd_sidebar_tooltip_draw(mx, my)

#macro KD_SB_X1      16
#macro KD_SB_Y1      (16 + KD_CARD_H + 8 + KD_SB_MIN_H + 8)          // just under the skill tree bar (which is under the player card)
#macro KD_SB_W       (kd_touch_on() ? 260 : 220)          // same width as the skill tree bar
#macro KD_SB_SLOT    36
#macro KD_SB_GAP     6
#macro KD_SB_HEAD    22           // height of a "-Section-" title
#macro KD_SB_MIN_H   (kd_touch_on() ? 36 : 30)           // height when minimised
#macro KD_SB_TIP_W   330          // tooltip width
#macro KD_SB_INV_ROWS 4            // inventory rows (4 weapons each)

if (!variable_global_exists("kd_sb_min")) global.kd_sb_min = true;     // starts minimised: I (or its [+]) opens it
global.kd_sb_hover = undefined;     // the slot under the mouse (set while drawing)

// ---------------------------------------------------------------- colours
function kd_sb_col(_name)
{
    switch (_name)
    {
        case "bg":      return make_colour_rgb(18, 22, 30);
        case "bg2":     return make_colour_rgb(28, 33, 44);
        case "edge":    return make_colour_rgb(92, 100, 118);
        case "edge2":   return make_colour_rgb(46, 52, 66);
        case "slot":    return make_colour_rgb(44, 49, 62);
        case "slot_hi": return make_colour_rgb(58, 64, 80);
        case "text":    return make_colour_rgb(214, 220, 230);
        case "grey":    return make_colour_rgb(140, 148, 162);
        case "green":   return make_colour_rgb(64, 226, 110);
        case "yellow":  return make_colour_rgb(255, 214, 70);
        case "red":     return make_colour_rgb(255, 96, 90);
        case "blue":    return make_colour_rgb(98, 200, 244);
        case "orange":  return make_colour_rgb(255, 150, 60);
        case "purple":  return make_colour_rgb(176, 120, 255);
    }
    return c_white;
}

// ---------------------------------------------------------------- is it showing at all?
function kd_sidebar_visible()
{
    if (room == rm_title || !instance_exists(obj_player)) return false;
    if (kd_intro_active()) return false;
    return !(select_open || skills_open || pets_open || shop_open || wp_open || settings_open || panel_open);
}

// ---------------------------------------------------------------- layout
/// full height of the open panel
function kd_sb_full_h()
{
    var _grid3 = KD_SB_INV_ROWS * KD_SB_SLOT + (KD_SB_INV_ROWS - 1) * KD_SB_GAP;
    var _grid2 = 2 * KD_SB_SLOT + 1 * KD_SB_GAP;
    return 8 + KD_SB_HEAD + 3 * 26 + 6 + KD_SB_HEAD + _grid3 + 6 + KD_SB_HEAD + _grid2 + 12;
}

/// the minimise / open button
function kd_sb_btn_rect()
{
    return [KD_SB_X1 + KD_SB_W - 28, KD_SB_Y1 + (KD_SB_MIN_H - 22) / 2, KD_SB_X1 + KD_SB_W - 6, KD_SB_Y1 + (KD_SB_MIN_H + 22) / 2];
}

/// every hoverable thing on the open panel: { x1, y1, x2, y2, kind, key }
///   kind "stat" (key = stat id), "weapon" (key = weapon key, in the inventory), "held" (the weapon in your hands),
///   "nade", "item" (key = run item key), "empty"
function kd_sb_slots()
{
    var _out = [];
    var _x1 = KD_SB_X1, _y = KD_SB_Y1 + 8 + KD_SB_HEAD;

    // stats: 2 columns x 3 rows
    var _stats = ["atk", "rate", "hp", "blast", "nade", "chips"];
    for (var _i = 0; _i < 6; _i++)
    {
        var _sx = _x1 + 12 + (_i mod 2) * 98;
        var _sy = _y + (_i div 2) * 26;
        array_push(_out, { x1 : _sx, y1 : _sy, x2 : _sx + 92, y2 : _sy + 22, kind : "stat", key : _stats[_i] });
    }
    _y += 3 * 26 + 6 + KD_SB_HEAD;

    // inventory: 4 x KD_SB_INV_ROWS = every weapon in weapon-key order
    var _gx = _x1 + (KD_SB_W - (4 * KD_SB_SLOT + 3 * KD_SB_GAP)) / 2;
    var _order = kd_weapon_order();
    for (var _i = 0; _i < 4 * KD_SB_INV_ROWS; _i++)
    {
        var _cx = _gx + (_i mod 4) * (KD_SB_SLOT + KD_SB_GAP);
        var _cy = _y + (_i div 4) * (KD_SB_SLOT + KD_SB_GAP);
        var _k  = (_i < array_length(_order) && kd_weapon_owned(_order[_i])) ? _order[_i] : "";
        array_push(_out, { x1 : _cx, y1 : _cy, x2 : _cx + KD_SB_SLOT, y2 : _cy + KD_SB_SLOT, kind : (_k == "") ? "empty" : "weapon", key : _k, idx : _i });
    }
    _y += KD_SB_INV_ROWS * KD_SB_SLOT + (KD_SB_INV_ROWS - 1) * KD_SB_GAP + 6 + KD_SB_HEAD;

    // equipment: held weapon, grenades, then this run's items
    var _eq = [];
    array_push(_eq, { kind : (global.kd_weapon_out && !is_undefined(kd_weapon_get(global.kd_weapon))) ? "held" : "empty", key : global.kd_weapon });
    array_push(_eq, { kind : "nade", key : "" });
    if (kd_run_active())
    {
        var _defs = kd_run_items();
        for (var _i = 0; _i < array_length(_defs) && array_length(_eq) < 8; _i++)
            if (kd_item_count(_defs[_i].key) > 0) array_push(_eq, { kind : "item", key : _defs[_i].key });
    }
    while (array_length(_eq) < 8) array_push(_eq, { kind : "empty", key : "" });
    for (var _i = 0; _i < 8; _i++)
    {
        var _cx = _gx + (_i mod 4) * (KD_SB_SLOT + KD_SB_GAP);
        var _cy = _y + (_i div 4) * (KD_SB_SLOT + KD_SB_GAP);
        array_push(_out, { x1 : _cx, y1 : _cy, x2 : _cx + KD_SB_SLOT, y2 : _cy + KD_SB_SLOT, kind : _eq[_i].kind, key : _eq[_i].key });
    }
    return _out;
}

/// the panel's whole rectangle (open or minimised)
function kd_sb_rect()
{
    var _h = global.kd_sb_min ? KD_SB_MIN_H : kd_sb_full_h();
    return [KD_SB_X1, KD_SB_Y1, KD_SB_X1 + KD_SB_W, KD_SB_Y1 + _h];
}

// ---------------------------------------------------------------- step (obj_game)
function kd_sidebar_step(_mx, _my, _click)
{
    if (!kd_sidebar_visible()) return;
    var _blocked = chat_typing || name_editing;

    // (I now opens the CHARACTER menu - scr_kd_inv; this panel opens / minimises with its own [+] / [-] button)

    var _r = kd_sb_rect();
    if (!point_in_rectangle(_mx, _my, _r[0], _r[1], _r[2], _r[3])) return;
    global.mouse_over_ui = true;                       // the gun does not fire while you point at the panel
    if (!_click) return;

    // the [-] / [+] button (the whole bar works when minimised)
    var _b = kd_sb_btn_rect();
    if (global.kd_sb_min || point_in_rectangle(_mx, _my, _b[0] - 4, _b[1] - 4, _b[2] + 4, _b[3] + 4))
    {
        global.kd_sb_min = !global.kd_sb_min;
        kd_sfx(global.kd_sb_min ? snd_ui_close : snd_ui_open);
        return;
    }

    // click a weapon in the inventory = equip it
    var _slots = kd_sb_slots();
    for (var _i = 0; _i < array_length(_slots); _i++)
    {
        var _s = _slots[_i];
        if (_s.kind != "weapon" || !point_in_rectangle(_mx, _my, _s.x1, _s.y1, _s.x2, _s.y2)) continue;
        var _p = instance_find(obj_player, 0);
        if (_p != noone && !(global.kd_weapon_out && global.kd_weapon == _s.key))
        {
            kd_equip(_p, _s.key);
            kd_sfx(snd_ui_click);
        }
        return;
    }
}

// ---------------------------------------------------------------- drawing helpers
/// a panel box: dark fill, light outer edge, darker inner edge (pixel-RPG style)
function kd_sb_box(_x1, _y1, _x2, _y2, _fill, _alpha)
{
    if (_fill == kd_sb_col("bg")) { kd_inv_panel(_x1, _y1, _x2, _y2); return; }   // the panel itself: inventory style   // the panel itself: HUD style
    draw_set_alpha(_alpha);
    draw_set_colour(_fill);
    draw_rectangle(_x1, _y1, _x2, _y2, false);
    draw_set_alpha(1);
    draw_set_colour(kd_sb_col("edge"));
    draw_rectangle(_x1, _y1, _x2, _y2, true);
    draw_rectangle(_x1 + 1, _y1 + 1, _x2 - 1, _y2 - 1, true);
    draw_set_colour(kd_sb_col("edge2"));
    draw_rectangle(_x1 + 3, _y1 + 3, _x2 - 3, _y2 - 3, true);
}

/// "-Title-" centred
function kd_sb_header(_cx, _y, _txt)
{
    draw_set_halign(fa_center);
    draw_set_colour(kd_sb_col("text"));
    draw_text_transformed(_cx, _y, "-" + _txt + "-", kd_ts(0.8), kd_ts(0.8), 0);
    draw_set_halign(fa_left);
}

/// a sprite centred in a box, scaled to fit (whole-number scale when it can)
function kd_sb_icon(_spr, _img, _cx, _cy, _max)
{
    var _bw = sprite_get_bbox_right(_spr) - sprite_get_bbox_left(_spr) + 1;
    var _bh = sprite_get_bbox_bottom(_spr) - sprite_get_bbox_top(_spr) + 1;
    var _s  = _max / max(_bw, _bh, 1);
    if (_s >= 1) _s = floor(_s);
    var _ox = ((sprite_get_bbox_left(_spr) + sprite_get_bbox_right(_spr) + 1) / 2 - sprite_get_xoffset(_spr)) * _s;
    var _oy = ((sprite_get_bbox_top(_spr) + sprite_get_bbox_bottom(_spr) + 1) / 2 - sprite_get_yoffset(_spr)) * _s;
    draw_sprite_ext(_spr, _img, round(_cx - _ox), round(_cy - _oy), _s, _s, 0, c_white, 1);
}

/// a small stat icon: coloured square + letter (or the chip / grenade art)
function kd_sb_stat_icon(_key, _x, _y)
{
    var _c = kd_sb_stat_info(_key).col;
    draw_set_colour(merge_colour(kd_sb_col("bg"), _c, 0.25));
    draw_rectangle(_x, _y, _x + 20, _y + 20, false);
    draw_set_colour(_c);
    draw_rectangle(_x, _y, _x + 20, _y + 20, true);
    if (_key == "chips")     kd_draw_chip(_x + 10, _y + 10, 6);
    else if (_key == "nade") kd_sb_icon(spr_item, 1, _x + 10, _y + 10, 14);
    else
    {
        draw_set_halign(fa_center);
        draw_text_transformed(_x + 10, _y + 2, kd_sb_stat_info(_key).glyph, kd_ts(0.7), kd_ts(0.7), 0);
        draw_set_halign(fa_left);
    }
}

/// name, value text, icon glyph, colour and explanation of a stat
function kd_sb_stat_info(_key)
{
    var _p = instance_find(obj_player, 0);
    switch (_key)
    {
        case "atk":   return { name : "Attack",     glyph : "A", col : kd_sb_col("orange"), val : string(round(kd_dmg_mult() * 100)) + "%",
                               desc : "Damage of every weapon. Raised by the Sharp Shooter skill and Hollow Points." };
        case "rate":  return { name : "Fire rate",  glyph : "R", col : kd_sb_col("yellow"), val : string(round(100 / kd_rate_mult())) + "%",
                               desc : "How fast you shoot and swing. Raised by the Rapid Deploy skill and Overclock." };
        case "hp":    return { name : "Health",     glyph : "+", col : kd_sb_col("red"),    val : (_p != noone) ? string(ceil(_p.hp)) + "/" + string(_p.hp_max) : "-",
                               desc : "Your health now / most health. Heal with H; Heap Memory adds more." };
        case "blast": return { name : "Blast size", glyph : "B", col : kd_sb_col("purple"), val : string(round(kd_blast_mult() * 100)) + "%",
                               desc : "Size of your explosions (rockets, grenades). Raised by the Big Bang skill." };
        case "nade":  return { name : "Grenades",   glyph : "G", col : kd_sb_col("green"),  val : string(global.kd_grenades) + "/" + string(kd_grenade_max()),
                               desc : "Grenades you carry / most you can carry. Throw with G. Deep Pockets lets you carry more." };
        case "chips": return { name : "Chips",      glyph : "C", col : kd_sb_col("yellow"), val : string(global.kd_chips),
                               desc : "Spend chips in the skill tree (K). You get them by levelling up and beating bosses." };
    }
    return { name : "?", glyph : "?", col : c_white, val : "", desc : "" };
}

// ---------------------------------------------------------------- the panel
function kd_sidebar_draw(_mx, _my)
{
    global.kd_sb_hover = undefined;
    if (!kd_sidebar_visible()) return;
    draw_set_font(KD_FONT_TEXT);
    draw_set_valign(fa_top);
    var _r  = kd_sb_rect();
    var _cx = (_r[0] + _r[2]) / 2;
    var _b  = kd_sb_btn_rect();
    var _bh = point_in_rectangle(_mx, _my, _r[0], _r[1], _r[2], global.kd_sb_min ? _r[3] : _b[3] + 4) && (global.kd_sb_min || point_in_rectangle(_mx, _my, _b[0] - 4, _b[1] - 4, _b[2] + 4, _b[3] + 4));

    kd_sb_box(_r[0], _r[1], _r[2], _r[3], kd_sb_col("bg"), 0.92);

    // the [-] / [+] button
    draw_set_colour(_bh ? kd_sb_col("slot_hi") : kd_sb_col("slot"));
    draw_rectangle(_b[0], _b[1], _b[2], _b[3], false);
    draw_set_colour(_bh ? kd_sb_col("green") : kd_sb_col("edge"));
    draw_rectangle(_b[0], _b[1], _b[2], _b[3], true);
    var _bx = (_b[0] + _b[2]) / 2, _by = (_b[1] + _b[3]) / 2;
    draw_rectangle(_bx - 5, _by - 1, _bx + 5, _by, false);                    // the "-"
    if (global.kd_sb_min) draw_rectangle(_bx - 1, _by - 5, _bx, _by + 5, false);   // + the "|" = "+"

    if (global.kd_sb_min)
    {
        draw_set_colour(kd_sb_col("text"));
        var _hint = kd_touch_on() ? "" : "[I]";                         // (no keyboard on a phone)
        var _hw = (_hint == "") ? 0 : string_width(_hint) * 0.7 + 8;
        var _ts = kd_fit_scale("STATS & GEAR", kd_ts(kd_touch_on() ? 0.9 : 0.72), _b[0] - 8 - (_r[0] + 12) - _hw);
        draw_set_colour(KD_INV_TITLE);
        draw_set_valign(fa_middle);
        draw_text_transformed(_r[0] + 12, (_r[1] + _r[3]) / 2, "STATS & GEAR", _ts, _ts, 0);
        draw_set_valign(fa_top);
        draw_set_colour(kd_sb_col("grey"));
        if (_hint != "") draw_text_transformed(_b[0] - 6 - _hw + 8, _r[1] + KD_SB_MIN_H / 2 - string_height(_hint) * 0.35, _hint, kd_ts(0.7), kd_ts(0.7), 0);
        draw_set_colour(c_white);
        return;
    }

    // section titles
    var _y = _r[1] + 8;
    kd_sb_header(_cx - 10, _y, "Stats");
    _y += KD_SB_HEAD + 3 * 26 + 6;
    kd_sb_header(_cx, _y, "Inventory");
    _y += KD_SB_HEAD + KD_SB_INV_ROWS * KD_SB_SLOT + (KD_SB_INV_ROWS - 1) * KD_SB_GAP + 6;
    kd_sb_header(_cx, _y, "Equipment");

    // slots
    var _slots = kd_sb_slots();
    var _keys  = kd_weapon_key_labels();
    for (var _i = 0; _i < array_length(_slots); _i++)
    {
        var _s   = _slots[_i];
        var _hov = point_in_rectangle(_mx, _my, _s.x1, _s.y1, _s.x2, _s.y2);
        if (_hov && _s.kind != "empty") global.kd_sb_hover = _s;

        if (_s.kind == "stat")
        {
            var _st = kd_sb_stat_info(_s.key);
            if (_hov)
            {
                draw_set_colour(kd_sb_col("slot"));
                draw_rectangle(_s.x1 - 2, _s.y1 - 1, _s.x2, _s.y2 + 1, false);
            }
            kd_sb_stat_icon(_s.key, _s.x1, _s.y1);
            draw_set_colour(_st.col);
            draw_text_transformed(_s.x1 + 28, _s.y1 + 2, _st.val, kd_ts(0.75), kd_ts(0.75), 0);
            continue;
        }

        // a slot box: lighter top edge, darker bottom edge
        var _held = (_s.kind == "weapon" && global.kd_weapon_out && global.kd_weapon == _s.key) || _s.kind == "held";
        draw_set_colour(_hov && _s.kind != "empty" ? kd_sb_col("slot_hi") : kd_sb_col("slot"));
        draw_rectangle(_s.x1, _s.y1, _s.x2, _s.y2, false);
        draw_set_colour(kd_sb_col("edge2"));
        draw_rectangle(_s.x1, _s.y2 - 2, _s.x2, _s.y2, false);
        draw_set_colour(_hov && _s.kind != "empty" ? kd_sb_col("green") : (_held ? kd_sb_col("yellow") : kd_sb_col("edge2")));
        draw_rectangle(_s.x1, _s.y1, _s.x2, _s.y2, true);
        if (_held) draw_rectangle(_s.x1 + 1, _s.y1 + 1, _s.x2 - 1, _s.y2 - 1, true);

        var _mxs = (_s.x1 + _s.x2) / 2, _mys = (_s.y1 + _s.y2) / 2;
        switch (_s.kind)
        {
            case "weapon":
                var _w = kd_weapon_get(_s.key);
                kd_sb_icon(_w.sprite, 0, _mxs, _mys, KD_SB_SLOT - 8);
                draw_set_colour(kd_sb_col("grey"));
                draw_text_transformed(_s.x1 + 3, _s.y1 + 1, _keys[_s.idx], kd_ts(0.55), kd_ts(0.55), 0);   // its number key
                break;
            case "held":
                var _hw = kd_weapon_get(_s.key);
                kd_sb_icon(_hw.sprite, 0, _mxs, _mys, KD_SB_SLOT - 8);
                break;
            case "nade":
                kd_sb_icon(spr_item, 1, _mxs, _mys, KD_SB_SLOT - 14);
                draw_set_halign(fa_right);
                draw_set_colour(global.kd_grenades > 0 ? c_white : kd_sb_col("red"));
                draw_text_transformed(_s.x2 - 3, _s.y2 - 16, string(global.kd_grenades), kd_ts(0.6), kd_ts(0.6), 0);
                draw_set_halign(fa_left);
                break;
            case "item":
                var _d = kd_run_item_def(_s.key);
                draw_sprite_ext(spr_run_items, _d.icon, round(_mxs), round(_mys), 1.5, 1.5, 0, c_white, 1);
                var _n = kd_item_count(_s.key);
                if (_n > 1)
                {
                    draw_set_halign(fa_right);
                    draw_set_colour(c_white);
                    draw_text_transformed(_s.x2 - 3, _s.y2 - 16, "x" + string(_n), kd_ts(0.6), kd_ts(0.6), 0);
                    draw_set_halign(fa_left);
                }
                break;
        }
    }
    draw_set_colour(c_white);
}

// ---------------------------------------------------------------- tooltips
/// a tag chip like [Weapon] [Sword]: coloured outline + text. Returns its width.
function kd_sb_chip(_x, _y, _txt, _col)
{
    var _w = string_width(_txt) * 0.7 + 10;
    draw_set_colour(merge_colour(kd_sb_col("bg"), _col, 0.18));
    draw_rectangle(_x, _y, _x + _w, _y + 20, false);
    draw_set_colour(_col);
    draw_rectangle(_x, _y, _x + _w, _y + 20, true);
    draw_text_transformed(_x + 5, _y + 2, _txt, kd_ts(0.7), kd_ts(0.7), 0);
    return _w;
}

/// what a weapon kind is called on its chip
function kd_sb_kind_name(_w)
{
    if (_w.type == "melee") return ["Melee", kd_sb_col("blue")];
    if (_w.type == "magnet") return ["Magnetic", kd_sb_col("blue")];
    if (_w.type == "grapple") return ["Grapple", kd_sb_col("grey")];
    switch (_w.kind)
    {
        case "flame":     return ["Fire",      kd_sb_col("orange")];
        case "ice":       return ["Ice",       kd_sb_col("blue")];
        case "rocket":    return ["Explosive", kd_sb_col("red")];
        case "grenade":   return ["Explosive", kd_sb_col("red")];
        case "lightning": return ["Shock",     kd_sb_col("yellow")];
        case "beam":      return ["Laser",     kd_sb_col("purple")];
    }
    if (_w.type == "beam")      return ["Laser", kd_sb_col("purple")];
    if (_w.type == "lightning") return ["Shock", kd_sb_col("yellow")];
    return ["Bullet", kd_sb_col("grey")];
}

/// build the card for the hovered slot: { title, col, icon, img, chips:[[txt,col]], lines:[[label,value,col]], desc, foot }
function kd_sb_card(_s)
{
    var _c = { title : "", col : kd_sb_col("green"), icon : -1, img : 0, chips : [], lines : [], desc : "", foot : "" };
    switch (_s.kind)
    {
        case "weapon":
        case "held":
            var _w = kd_weapon_get(_s.key);
            _c.title = _w.name;
            _c.icon  = _w.sprite;
            array_push(_c.chips, [(_w.type == "grapple") ? "Tool" : "Weapon", kd_sb_col("yellow")]);
            array_push(_c.chips, kd_sb_kind_name(_w));
            array_push(_c.chips, [_w.auto ? "Auto" : "Semi", kd_sb_col("grey")]);
            var _dmg = round(_w.damage * kd_dmg_mult());
            var _dtx = string(_dmg) + ((_w.pellets > 1) ? " x" + string(_w.pellets) : "") + ((_w.burst > 1) ? "  (burst of " + string(_w.burst) + ")" : "");
            if (_w.type == "beam") _dtx = string(_dmg) + " per tick";
            if (_w.type == "magnet") _dtx = string(_dmg) + " per flung enemy";
            if (_w.type == "grapple") _dtx = string(KD_HOOK_YANK_DMG) + " when it yanks an enemy";
            array_push(_c.lines, ["Damage", _dtx, kd_sb_col("orange")]);
            if (_w.type != "beam" && _w.type != "magnet" && _w.type != "grapple")
            {
                var _rps = 60 / max(1, _w.fire_delay * kd_rate_mult());
                array_push(_c.lines, ["Fire rate", string_format(_rps, 1, 1) + " / sec", kd_sb_col("yellow")]);
            }
            if (_w.blast > 0)      array_push(_c.lines, ["Blast", string(round(_w.blast * kd_blast_mult())) + " px, " + string(_w.blast_damage) + " dmg", kd_sb_col("red")]);
            if (_w.beam_range > 0) array_push(_c.lines, ["Range", string(_w.beam_range) + " px", kd_sb_col("purple")]);
            if (_w.reach > 0)      array_push(_c.lines, ["Reach", string(_w.reach) + " px", kd_sb_col("blue")]);
            if (_w.burn > 0)   array_push(_c.chips, ["Burn", kd_sb_col("orange")]);
            if (_w.freeze > 0) array_push(_c.chips, ["Freeze", kd_sb_col("blue")]);
            if (_w.shock > 0)  array_push(_c.chips, ["Stun", kd_sb_col("yellow")]);
            if (_w.pierce > 0)  array_push(_c.lines, ["Pierce", string(_w.pierce), kd_sb_col("text")]);
            if (_w.bounces > 0) array_push(_c.lines, ["Bounces", string(_w.bounces), kd_sb_col("text")]);
            _c.desc = _w.desc;
            var _order = kd_weapon_order(), _lab = kd_weapon_key_labels(), _key = "";
            for (var _i = 0; _i < array_length(_order); _i++) if (_order[_i] == _s.key) _key = _lab[_i];
            var _in_hand = (global.kd_weapon_out && global.kd_weapon == _s.key);
            _c.foot = _in_hand ? "In your hands" + ((_key != "") ? "   key " + _key : "") : "Click to equip" + ((_key != "") ? "   key " + _key : "");
            break;

        case "nade":
            _c.title = "Grenade";
            _c.icon  = spr_item; _c.img = 1;
            array_push(_c.chips, ["Throwable", kd_sb_col("yellow")]);
            array_push(_c.chips, ["Explosive", kd_sb_col("red")]);
            array_push(_c.lines, ["Carrying", string(global.kd_grenades) + " / " + string(kd_grenade_max()), kd_sb_col("green")]);
            _c.desc = "Throw it with G. It bounces, then blows up: hurts and throws everyone near it (you too if you stand too close).";
            _c.foot = "G to throw";
            break;

        case "item":
            var _d = kd_run_item_def(_s.key);
            _c.title = _d.name;
            _c.col   = _d.col;
            _c.icon  = spr_run_items; _c.img = _d.icon;
            array_push(_c.chips, ["Item", kd_sb_col("yellow")]);
            if (string_pos("Robot pet", _d.desc) > 0 || _s.key == "pet") array_push(_c.chips, ["Pet", kd_sb_col("green")]);
            array_push(_c.chips, ["x" + string(kd_item_count(_s.key)), kd_sb_col("text")]);
            _c.desc = _d.desc;
            _c.foot = "Lasts until this dungeon run ends";
            break;

        case "stat":
            var _st = kd_sb_stat_info(_s.key);
            _c.title = _st.name;
            _c.col   = _st.col;
            array_push(_c.lines, ["Now", _st.val, _st.col]);
            _c.desc = _st.desc;
            break;
    }
    return _c;
}

function kd_sidebar_tooltip_draw(_mx, _my)
{
    if (is_undefined(global.kd_sb_hover) || !kd_sidebar_visible()) return;
    var _c   = kd_sb_card(global.kd_sb_hover);
    draw_set_font(KD_FONT_TEXT);
    draw_set_valign(fa_top);
    var _w   = (global.kd_sb_hover.kind == "stat") ? 260 : KD_SB_TIP_W;
    var _pad = 12;
    var _ts  = kd_ts(0.72);                               // body text size (bigger on a phone)
    var _tw  = (_w - 2 * _pad - (_c.icon != -1 ? 44 : 0)) / _ts;   // wrap width (unscaled)

    // measure
    var _h = _pad + 26;                                    // title
    if (array_length(_c.chips) > 0) _h += 28;
    _h += array_length(_c.lines) * 20;
    if (array_length(_c.lines) > 0) _h += 6;
    var _dh = (_c.desc != "") ? string_height_ext(_c.desc, 28, _tw) * _ts : 0;
    if (_c.desc != "") _h += max(_dh, (_c.icon != -1) ? 36 : 0) + 18;
    if (_c.foot != "") _h += 20;
    _h += _pad - 4;

    // place it right of the panel, next to the mouse
    var _x1 = KD_SB_X1 + KD_SB_W + 10;
    var _y1 = clamp(_my - 24, 16, 720 - 16 - _h);
    var _x2 = _x1 + _w, _y2 = _y1 + _h;
    kd_sb_box(_x1, _y1, _x2, _y2, kd_sb_col("bg"), 0.96);

    // title (+ the item's picture in the top-right corner)
    var _y = _y1 + _pad;
    draw_set_halign(fa_center);
    draw_set_colour(_c.col);
    draw_text_transformed((_x1 + _x2) / 2, _y, _c.title, kd_ts(0.9), kd_ts(0.9), 0);
    draw_set_halign(fa_left);
    if (_c.icon != -1 && global.kd_sb_hover.kind != "stat") kd_sb_icon(_c.icon, _c.img, _x2 - _pad - 12, _y + 10, 22);
    _y += 26;

    // tag chips, centred
    if (array_length(_c.chips) > 0)
    {
        var _cw = 0;
        for (var _i = 0; _i < array_length(_c.chips); _i++) _cw += string_width(_c.chips[_i][0]) * 0.7 + 10 + 6;
        var _cx = (_x1 + _x2 - _cw + 6) / 2;
        for (var _i = 0; _i < array_length(_c.chips); _i++) _cx += kd_sb_chip(_cx, _y, _c.chips[_i][0], _c.chips[_i][1]) + 6;
        _y += 28;
    }

    // number lines: "Damage :  12"
    for (var _i = 0; _i < array_length(_c.lines); _i++)
    {
        draw_set_colour(kd_sb_col("grey"));
        draw_text_transformed(_x1 + _pad + 4, _y, _c.lines[_i][0] + " :", _ts, _ts, 0);
        draw_set_colour(_c.lines[_i][2]);
        draw_text_transformed(_x1 + _pad + 100, _y, _c.lines[_i][1], _ts, _ts, 0);
        _y += 20;
    }
    if (array_length(_c.lines) > 0) _y += 6;

    // description box (with the picture in a little frame, like "Grants Ability")
    if (_c.desc != "")
    {
        var _bh = max(_dh, (_c.icon != -1) ? 36 : 0) + 12;
        draw_set_colour(kd_sb_col("bg2"));
        draw_rectangle(_x1 + _pad - 2, _y, _x2 - _pad + 2, _y + _bh, false);
        draw_set_colour(kd_sb_col("edge2"));
        draw_rectangle(_x1 + _pad - 2, _y, _x2 - _pad + 2, _y + _bh, true);
        var _tx = _x1 + _pad + 4;
        if (_c.icon != -1)
        {
            draw_set_colour(kd_sb_col("slot"));
            draw_rectangle(_tx, _y + 6, _tx + 34, _y + 40, false);
            draw_set_colour(_c.col);
            draw_rectangle(_tx, _y + 6, _tx + 34, _y + 40, true);
            kd_sb_icon(_c.icon, _c.img, _tx + 17, _y + 23, 26);
            _tx += 44;
        }
        draw_set_colour(kd_sb_col("text"));
        draw_text_ext_transformed(_tx, _y + 6, _c.desc, 28, _tw, _ts, _ts, 0);
        _y += _bh + 6;
    }

    // footer (grey, small)
    if (_c.foot != "")
    {
        draw_set_colour(kd_sb_col("grey"));
        draw_text_transformed(_x1 + _pad + 4, _y, _c.foot, kd_ts(0.65), kd_ts(0.65), 0);
    }
    draw_set_colour(c_white);
}
