/// scr_kd_inv - the CHARACTER menu: I = Bag tab, K = Skills tab (the skill tree), ESC = close
///
///   BAG     left:   your builder with the slots around them (HEAD, FACE, WEAPON, GRENADES), HP, and your stats
///           middle: the bag (5 x 4) - gear you carry but don't wear - and a card for the selected item
///           right:  everything your worn gear adds up to + rarity colours + controls
///           click = select, double-click = wear / take off. The buttons on the card: WEAR, TAKE OFF, DROP, LOCKER
///   SKILLS  the skill tree (scr_kd_skills), under the same tabs
///
/// Runs inside obj_game (like the skill tree). "skills_open" = this menu is open; inv_tab picks the page.

#macro KD_INV_CELL 68
#macro KD_INV_GAP  8
#macro KD_INV_GX   (652 - (5 * KD_INV_CELL + 4 * KD_INV_GAP) div 2)   // bag grid, top left (centred in the middle panel)
#macro KD_INV_GY   124
#macro KD_INV_SLOT 56             // equipment slot size
// the item card under the bag
#macro KD_INV_CX1  466
#macro KD_INV_CY1  444
#macro KD_INV_CX2  838
#macro KD_INV_CY2  604

// the menu is laid out on the full 1280 x 720 GUI, then drawn SMALLER as a window in the middle (the game stays
// visible round it). The mouse is mapped into the same space, so hover + clicks line up.
// (phones / touch: FULL size, filling the screen - 25% bigger, so the text can be read on a small screen)
#macro KD_INV_S  (kd_touch_on() ? 1 : 0.68)
#macro KD_INV_TX (640 - 640 * KD_INV_S)
#macro KD_INV_TY (kd_touch_on() ? 0 : 380 - 360 * KD_INV_S)
/// GUI mouse -> the menu's own layout space
function kd_inv_mouse(_mx, _my) { return [(_mx - KD_INV_TX) / KD_INV_S, (_my - KD_INV_TY) / KD_INV_S]; }
function kd_inv_matrix_on()  { matrix_set(matrix_world, matrix_build(KD_INV_TX, KD_INV_TY, 0, 0, 0, 0, KD_INV_S, KD_INV_S, 1)); }
function kd_inv_matrix_off() { matrix_set(matrix_world, matrix_build_identity()); }

// ---------------------------------------------------------------- open / close
/// I / K pressed: open on that tab, switch to it, or close if you're already on it
function kd_inv_key(_tab)
{
    if (!skills_open) { kd_inv_open(_tab); return; }
    if (inv_tab == _tab) { kd_inv_close(); return; }
    inv_tab = _tab;
    kd_sfx(snd_ui_click);
}
function kd_inv_open(_tab)
{
    skills_open = true;
    inv_tab  = _tab;
    inv_sel  = undefined;
    inv_hov  = undefined;
    st_hover = "";
    kd_sfx(snd_ui_open);
}
function kd_inv_close()
{
    skills_open = false;
    inv_sel = undefined;
    kd_sfx(snd_ui_close);
}

// ---------------------------------------------------------------- layout
function kd_inv_tab_rect(_i)  { var _x = 56 + _i * 196; return [_x, 22, _x + 184, 64]; }
function kd_inv_cell_rect(_i)
{
    var _x = KD_INV_GX + (_i mod 5) * (KD_INV_CELL + KD_INV_GAP);
    var _y = KD_INV_GY + (_i div 5) * (KD_INV_CELL + KD_INV_GAP);
    return [_x, _y, _x + KD_INV_CELL, _y + KD_INV_CELL];
}
/// the 4 slots around the character: [x1, y1, x2, y2, key, label]
function kd_inv_slots()
{
    // mirrored round the character (centre x 248): 144 px out on each side, two rows
    var _l = 248 - 144 - KD_INV_SLOT div 2, _r = 248 + 144 - KD_INV_SLOT div 2, _t = 132, _m = 214;
    return [
        [_l, _t, _l + KD_INV_SLOT, _t + KD_INV_SLOT, "head",   "HEAD"],
        [_l, _m, _l + KD_INV_SLOT, _m + KD_INV_SLOT, "face",   "FACE"],
        [_r, _t, _r + KD_INV_SLOT, _t + KD_INV_SLOT, "weapon", "WEAPON"],
        [_r, _m, _r + KD_INV_SLOT, _m + KD_INV_SLOT, "nade",   "GRENADES"]
    ];
}
function kd_inv_same(_a, _b)
{
    if (is_undefined(_a) || is_undefined(_b)) return false;
    return _a.kind == _b.kind && _a.key == _b.key;
}
/// the gear item a selection points at (or 0)
function kd_inv_item(_sel)
{
    if (is_undefined(_sel)) return 0;
    if (_sel.kind == "bag") return is_struct(global.kd_bag[_sel.key]) ? global.kd_bag[_sel.key] : 0;
    if (_sel.key == "head" || _sel.key == "face") return kd_equip_get(_sel.key);
    return 0;
}
/// the buttons on the item card for the selection: [x1, y1, x2, y2, action, label]
function kd_inv_buttons()
{
    var _out = [];
    if (is_undefined(inv_sel)) return _out;
    var _acts = [];
    var _it = kd_inv_item(inv_sel);
    if (inv_sel.kind == "bag" && is_struct(_it)) _acts = [["wear", "WEAR"], ["drop", "DROP"]];
    else if (inv_sel.kind == "slot" && is_struct(_it)) _acts = [["off", "TAKE OFF"], ["drop", "DROP"]];
    else if (inv_sel.kind == "slot" && inv_sel.key == "weapon") _acts = [["locker", "LOCKER (TAB)"]];
    // a row along the bottom of the item card, right-aligned
    var _x2 = KD_INV_CX2 - 12;
    for (var i = array_length(_acts) - 1; i >= 0; i--)
    {
        var _w = 24 + string_length(_acts[i][1]) * 9;
        array_push(_out, [_x2 - _w, KD_INV_CY2 - 34, _x2, KD_INV_CY2 - 10, _acts[i][0], _acts[i][1]]);
        _x2 -= _w + 6;
    }
    return _out;
}

// ---------------------------------------------------------------- actions
function kd_inv_do(_act)
{
    var _it = kd_inv_item(inv_sel);
    switch (_act)
    {
        case "wear":                                                     // bag -> its slot (what was there takes this bag cell)
            if (!is_struct(_it)) break;
            var _cell = inv_sel.key;
            global.kd_bag[_cell] = 0;
            var _old = kd_gear_equip(_it);
            if (is_struct(_old)) global.kd_bag[_cell] = _old;
            kd_gear_save();
            inv_sel = { kind : "slot", key : kd_gear_slot(_it.acc) };
            inv_pop = 14;
            kd_toast("Wearing " + kd_gear_name(_it), kd_gear_rarity()[_it.rarity].col);
            kd_sfx(snd_confirm);
            break;
        case "off":                                                      // slot -> bag
            if (!is_struct(_it)) break;
            var _slot = inv_sel.key;
            var _i = kd_bag_add(_it);
            if (_i < 0) { kd_toast("Your bag is full - drop something first", make_colour_rgb(255, 120, 110)); kd_sfx(snd_ui_close); break; }
            kd_equip_set(_slot, 0);
            kd_gear_sync_look();
            kd_gear_save();
            inv_sel = { kind : "bag", key : _i };
            inv_pop = 14;
            kd_sfx(snd_holster);
            break;
        case "drop":                                                     // -> the ground, at your feet
            if (!is_struct(_it)) break;
            if (inv_sel.kind == "slot") kd_gear_drop(inv_sel.key);
            else
            {
                global.kd_bag[inv_sel.key] = 0;
                kd_gear_save();
                kd_gear_spawn(_it);
                kd_toast("Dropped " + kd_gear_name(_it), c_white);
                kd_sfx(snd_holster);
            }
            inv_sel = undefined;
            break;
        case "locker":
            skills_open = false;
            kd_wp_open();                                                // weapon locker (scr_kd_ui)
            break;
    }
}

// ---------------------------------------------------------------- step (obj_game, while the menu is open)
function kd_inv_step(_mx, _my, _click)
{
    inv_t += 1;
    if (inv_pop > 0) inv_pop -= 1;
    if (kd_key_pressed(vk_escape)) { kd_inv_close(); return; }
    var _mm = kd_inv_mouse(_mx, _my);                     // into the window's layout space
    _mx = _mm[0]; _my = _mm[1];
    if (_click && !point_in_rectangle(_mx, _my, 40, 16, 1240, 696)) { kd_inv_close(); return; }   // a click outside the window closes it
    // tabs
    for (var t = 0; t < 2; t++)
    {
        var _r = kd_inv_tab_rect(t);
        if (_click && point_in_rectangle(_mx, _my, _r[0], _r[1], _r[2], _r[3]) && inv_tab != t) { inv_tab = t; kd_sfx(snd_ui_click); return; }
    }
    if (inv_tab == 1) { kd_skilltree_step(_mx, _my, _click); return; }

    // what's under the mouse
    var _hov = undefined;
    for (var i = 0; i < KD_BAG_SIZE; i++) { var _c = kd_inv_cell_rect(i); if (point_in_rectangle(_mx, _my, _c[0], _c[1], _c[2], _c[3])) _hov = { kind : "bag", key : i }; }
    var _sl = kd_inv_slots();
    for (var i = 0; i < array_length(_sl); i++) if (point_in_rectangle(_mx, _my, _sl[i][0], _sl[i][1], _sl[i][2], _sl[i][3])) _hov = { kind : "slot", key : _sl[i][4] };
    if (!kd_inv_same(_hov, inv_hov) && !is_undefined(_hov)) kd_sfx(snd_ui_click, 0.1, 0.35);
    inv_hov = _hov;
    // a selected bag cell that was emptied = nothing selected
    if (!is_undefined(inv_sel) && inv_sel.kind == "bag" && !is_struct(global.kd_bag[inv_sel.key])) inv_sel = undefined;

    // keys on the selection: E / Enter = wear or take off, X = drop
    if (!is_undefined(inv_sel))
    {
        if (kd_key_pressed(ord("E")) || kd_key_pressed(vk_enter)) { kd_inv_do(inv_sel.kind == "bag" ? "wear" : (inv_sel.key == "weapon" ? "locker" : "off")); return; }
        if (kd_key_pressed(ord("X"))) { kd_inv_do("drop"); return; }
    }
    if (!_click) return;

    // buttons on the item card
    var _b = kd_inv_buttons();
    for (var i = 0; i < array_length(_b); i++)
        if (point_in_rectangle(_mx, _my, _b[i][0], _b[i][1], _b[i][2], _b[i][3])) { kd_inv_do(_b[i][4]); return; }

    if (is_undefined(_hov)) { inv_sel = undefined; return; }
    // double-click = wear / take off
    if (kd_inv_same(_hov, inv_sel) && inv_t - inv_click_t < 22)
    {
        inv_click_t = -100;
        if (_hov.kind == "bag") kd_inv_do("wear");
        else if (_hov.key == "weapon") kd_inv_do("locker");
        else kd_inv_do("off");
        return;
    }
    inv_click_t = inv_t;
    var _empty_bag = (_hov.kind == "bag" && !is_struct(global.kd_bag[_hov.key]));
    inv_sel = _empty_bag ? undefined : _hov;
    if (!_empty_bag) { inv_pop = 8; kd_sfx(snd_ui_click); }
}

// ---------------------------------------------------------------- drawing helpers: MINIMAL + GLOW
// Few boxes: sections are a glowing title over a thin fading line; cells are thin outlines. Colour comes from
// glows - rarity halos round items, green on hover, yellow on the selection.
#macro KD_INV_INK   make_colour_rgb(11, 12, 18)       // cells (near black)
#macro KD_INV_PANEL make_colour_rgb(22, 24, 34)       // the window (dark slate)
#macro KD_INV_LINE  make_colour_rgb(72, 80, 98)       // edges (grey-blue)
#macro KD_INV_GREEN make_colour_rgb(78, 214, 200)     // TEAL accent: glows, hover, selection, buttons (name kept for the code)
#macro KD_INV_DIM   make_colour_rgb(184, 190, 206)    // secondary text (light grey)
#macro KD_INV_FAINT make_colour_rgb(88, 94, 114)      // empty values / hints
#macro KD_INV_YEL   make_colour_rgb(240, 96, 124)     // PINK accent: values, HP, chips (name kept for the code)
#macro KD_INV_YEL2  make_colour_rgb(170, 70, 96)
#macro KD_INV_TITLE make_colour_rgb(238, 240, 246)    // titles: white, with a teal glow

/// a soft glow round a rectangle (additive rings fading out)
function kd_glow_rect(_x1, _y1, _x2, _y2, _col, _str)
{
    gpu_set_blendmode(bm_add);
    draw_set_colour(_col);
    for (var k = 1; k <= 4; k++)
    {
        draw_set_alpha(_str * 0.2 / k);
        draw_rectangle(_x1 - k * 2, _y1 - k * 2, _x2 + k * 2, _y2 + k * 2, true);
        draw_rectangle(_x1 - k * 2 + 1, _y1 - k * 2 + 1, _x2 + k * 2 - 1, _y2 + k * 2 - 1, true);
    }
    draw_set_alpha(1);
    gpu_set_blendmode(bm_normal);
}
/// a soft round glow (additive radial)
function kd_glow_dot(_x, _y, _r, _col, _str)
{
    gpu_set_blendmode(bm_add);
    draw_circle_colour(_x, _y, _r, merge_colour(c_black, _col, clamp(_str, 0, 1)), c_black, false);
    gpu_set_blendmode(bm_normal);
}
/// text with a glow behind it (uses the current font / align)
/// _gcol (optional) = the glow's colour, if different from the text's
function kd_glow_text(_x, _y, _str, _col, _sc, _g = 1, _gcol = -1)
{
    var _pa = draw_get_alpha();                                          // (keeps whatever fade the caller set)
    gpu_set_blendmode(bm_add);
    draw_set_colour((_gcol == -1) ? _col : _gcol);
    draw_set_alpha(0.16 * _g * _pa);
    for (var k = 0; k < 8; k++) draw_text_transformed(_x + lengthdir_x(2, k * 45), _y + lengthdir_y(2, k * 45), _str, _sc, _sc, 0);
    draw_set_alpha(_pa);
    gpu_set_blendmode(bm_normal);
    draw_set_colour(_col);
    draw_text_transformed(_x, _y, _str, _sc, _sc, 0);
}
/// a thin line that fades out to the right, with a faint glow
function kd_glow_line(_x1, _y, _x2, _col)
{
    draw_rectangle_colour(_x1, _y, _x2, _y, _col, merge_colour(_col, KD_INV_PANEL, 0.9), merge_colour(_col, KD_INV_PANEL, 0.9), _col, false);
    gpu_set_blendmode(bm_add);
    draw_set_alpha(0.18);
    draw_rectangle_colour(_x1, _y - 1, (_x1 + _x2) / 2, _y + 1, _col, c_black, c_black, _col, false);
    draw_set_alpha(1);
    gpu_set_blendmode(bm_normal);
}
/// a section title: small white caps with a teal glow, a note on the right, a fading line under
function kd_inv_head(_x1, _y, _x2, _title, _note = "")
{
    draw_set_font(KD_FONT_TEXT);
    draw_set_halign(fa_left);
    draw_set_valign(fa_top);
    kd_glow_text(_x1, _y, string_upper(_title), KD_INV_TITLE, 1.0, 0.8, KD_INV_GREEN);
    if (_note != "")
    {
        draw_set_colour(KD_INV_DIM);
        draw_set_halign(fa_right);
        draw_text_transformed(_x2, _y + 2, _note, kd_ts(0.85), kd_ts(0.85), 0);
        draw_set_halign(fa_left);
    }
    kd_glow_line(_x1, _y + 22, _x2, KD_INV_GREEN);
}
/// a minimal cell: faint fill, 1 px outline. _glow (colour or -1) + _gs (strength) = a halo round it
/// (near-black fill, pixel-rounded corners: the corner pixel is left out, like the reference)
function kd_inv_cell(_x1, _y1, _x2, _y2, _edge, _glow, _gs)
{
    draw_set_colour(KD_INV_INK);
    draw_rectangle(_x1 + 2, _y1, _x2 - 2, _y2, false);
    draw_rectangle(_x1, _y1 + 2, _x2, _y2 - 2, false);
    draw_rectangle(_x1 + 1, _y1 + 1, _x2 - 1, _y2 - 1, false);
    if (_glow != -1) kd_glow_rect(_x1, _y1, _x2, _y2, _glow, _gs);
    draw_set_colour(_edge);
    draw_rectangle(_x1 + 2, _y1, _x2 - 2, _y1, false);                     // top / bottom / left / right edges
    draw_rectangle(_x1 + 2, _y2, _x2 - 2, _y2, false);
    draw_rectangle(_x1, _y1 + 2, _x1, _y2 - 2, false);
    draw_rectangle(_x2, _y1 + 2, _x2, _y2 - 2, false);
    draw_point(_x1 + 1, _y1 + 1); draw_point(_x2 - 1, _y1 + 1);           // the rounded corners
    draw_point(_x1 + 1, _y2 - 1); draw_point(_x2 - 1, _y2 - 1);
    draw_set_colour(c_white);
}
/// one stat row: glowing dot, name, value on the right
function kd_inv_row(_x1, _y, _x2, _col, _name, _val, _on = true)
{
    kd_glow_dot(_x1 + 4, _y + 8, 9, _col, _on ? 0.35 : 0.1);
    draw_set_colour(_on ? _col : merge_colour(_col, KD_INV_PANEL, 0.6));
    draw_rectangle(_x1 + 2, _y + 6, _x1 + 6, _y + 10, false);
    draw_set_colour(_on ? KD_INV_DIM : KD_INV_FAINT);
    // (bigger web fonts: the value keeps its size, the name shrinks if the two would touch)
    var _vw = string_width(_val);
    var _ns = kd_fit_scale(_name, 1, _x2 - _x1 - 16 - _vw - (kd_touch_on() ? 16 : 8));
    draw_text_transformed(_x1 + 16, _y + (1 - _ns) * 8, _name, _ns, _ns, 0);
    draw_set_halign(fa_right);
    draw_set_colour(_on ? KD_INV_YEL : KD_INV_FAINT);
    draw_text_transformed(_x2, _y, _val, 1, 1, 0);
    draw_set_halign(fa_left);
}
/// colour + glyph + name of a gear attribute
function kd_inv_attr(_stat)
{
    switch (_stat)
    {
        case "dmg":       return [kd_stat_colour("dmg"),       "A", "Damage"];
        case "hp":        return [kd_stat_colour("hp"),        "+", "Max health"];
        case "speed":     return [kd_stat_colour("speed"),     ">", "Speed"];
        case "crit":      return [kd_stat_colour("crit"),      "!", "Crit chance"];
        case "lifesteal": return [kd_stat_colour("lifesteal"), "L", "Lifesteal"];
        case "regen":     return [kd_stat_colour("regen"),     "R", "Regen"];
        case "armor":     return [kd_stat_colour("armor"),     "D", "Armour"];
    }
    return [c_white, "?", _stat];
}
/// a thin bar with a glowing fill
function kd_inv_bar(_x1, _y, _x2, _frac, _col)
{
    draw_set_colour(KD_INV_INK);
    draw_rectangle(_x1, _y, _x2, _y + 3, false);
    var _fx = _x1 + (_x2 - _x1) * clamp(_frac, 0, 1);
    if (_frac > 0)
    {
        kd_glow_rect(_x1, _y, _fx, _y + 3, _col, 0.8);
        draw_set_colour(_col);
        draw_rectangle(_x1, _y, _fx, _y + 3, false);
        draw_set_colour(merge_colour(_col, c_white, 0.5));
        draw_rectangle(_x1, _y, _fx, _y, false);
    }
    draw_set_colour(c_white);
}

// ---------------------------------------------------------------- draw (Draw GUI, while the menu is open)
function kd_inv_draw(_mx, _my)
{
    draw_set_font(KD_FONT_TEXT);
    draw_set_valign(fa_top);
    draw_set_halign(fa_left);
    // the game stays visible: only a light dim round the window (phones: the window fills the screen - hide the HUD under it)
    draw_set_alpha(kd_touch_on() ? 0.88 : 0.3);
    draw_set_colour(c_black);
    draw_rectangle(0, 0, 1280, 720, false);
    draw_set_alpha(1);
    var _mm = kd_inv_mouse(_mx, _my);
    _mx = _mm[0]; _my = _mm[1];
    kd_inv_matrix_on();
    if (inv_tab == 1) kd_skilltree_draw();                    // the skill tree draws its own panel (40..1240 x 72..696)
    else kd_inv_draw_bag(_mx, _my);

    // ---------- tabs: each on its own glass rectangle - the selected one solid (teal top edge + glow), the other
    //            faint (a bit brighter on hover). SQUASH + STRETCH: a springy wobble when a tab becomes selected,
    //            a small pop when you point at it. ----------
    if (!variable_instance_exists(id, "inv_tab_k")) { inv_tab_k = [0, 0]; inv_tab_v = [0, 0]; inv_tab_last = inv_tab; inv_tab_hv = [false, false]; }
    if (inv_tab != inv_tab_last) { inv_tab_k[inv_tab] = 0.24; inv_tab_v[inv_tab] = 0; inv_tab_last = inv_tab; }   // just selected: stretch wide
    var _names = ["BAG", "SKILLS"], _keys = ["I", "K"];
    for (var t = 0; t < 2; t++)
    {
        var _r = kd_inv_tab_rect(t), _on = (inv_tab == t);
        var _hv = point_in_rectangle(_mx, _my, _r[0], _r[1], _r[2], _r[3]);
        if (_hv && !inv_tab_hv[t]) inv_tab_v[t] += 0.07;                       // pointed at: a little pop
        inv_tab_hv[t] = _hv;
        // the spring (k > 0 = wide + flat, k < 0 = tall + thin), settling back to 0
        inv_tab_v[t] = (inv_tab_v[t] - inv_tab_k[t] * 0.28) * 0.72;
        inv_tab_k[t] += inv_tab_v[t];
        var _xs = 1 + inv_tab_k[t], _ys = 1 - inv_tab_k[t] * 0.8;
        var _cx = (_r[0] + _r[2]) / 2, _cy = (_r[1] + _r[3]) / 2;
        var _hw = (_r[2] - _r[0]) / 2 * _xs, _hh = (_r[3] - _r[1]) / 2 * _ys;
        var _x1 = round(_cx - _hw), _x2 = round(_cx + _hw), _y1 = round(_cy - _hh), _y2 = round(_cy + _hh);
        // the rectangle: opacity says which one is selected
        draw_set_alpha(_on ? 0.92 : (_hv ? 0.6 : 0.4));
        draw_set_colour(_on ? make_colour_rgb(30, 34, 48) : KD_INV_PANEL);
        draw_rectangle(_x1, _y1, _x2, _y2, false);
        draw_set_alpha(_on ? 1 : 0.7);
        draw_set_colour(_on ? make_colour_rgb(150, 158, 178) : KD_INV_LINE);
        draw_rectangle(_x1, _y1, _x2, _y2, true);
        draw_set_alpha(1);
        if (_on)
        {
            kd_glow_rect(_x1, _y1, _x2, _y1 + 1, KD_INV_GREEN, 1);
            draw_set_colour(KD_INV_GREEN);
            draw_rectangle(_x1 + 1, _y1, _x2 - 1, _y1 + 1, false);             // the lit teal top edge
        }
        // the name (squashed / stretched with the rectangle) + its key
        draw_set_font(KD_FONT_TITLE);
        draw_set_halign(fa_center);
        draw_set_valign(fa_middle);
        var _tx = kd_touch_on() ? _cx : _cx - 14 * _xs;          // (phones: no key beside it - centred)
        if (_on)
        {
            gpu_set_blendmode(bm_add);                                          // soft teal glow behind the word
            draw_set_colour(KD_INV_GREEN);
            draw_set_alpha(0.16);
            for (var k = 0; k < 8; k++) draw_text_transformed(_tx + lengthdir_x(2, k * 45), _cy + lengthdir_y(2, k * 45), _names[t], 1.5 * _xs, 1.5 * _ys, 0);
            draw_set_alpha(1);
            gpu_set_blendmode(bm_normal);
        }
        draw_set_colour(_on ? KD_INV_TITLE : (_hv ? KD_INV_DIM : KD_INV_FAINT));
        draw_text_transformed(_tx, _cy, _names[t], 1.5 * _xs, 1.5 * _ys, 0);
        draw_set_font(KD_FONT_TEXT);
        draw_set_colour(_on ? KD_INV_GREEN : KD_INV_FAINT);
        if (!kd_touch_on()) draw_text_transformed(_x2 - 22 * _xs, _cy, "[" + _keys[t] + "]", 0.7 * _xs, 0.7 * _ys, 0);   // (key: not on a phone)
        draw_set_valign(fa_top);
        draw_set_halign(fa_left);
    }
    draw_set_font(KD_FONT_TEXT);
    // chips, top right
    draw_set_font(KD_FONT_NUM);
    draw_set_halign(fa_right);
    if (kd_touch_on())
    {
        draw_set_halign(fa_left);
        kd_draw_chip(470, 43, 9);
        kd_glow_text(486, 34, string(global.kd_chips), KD_INV_YEL, 1, 0.8);
        draw_set_font(KD_FONT_TEXT);
    }
    else
    {
    kd_glow_text(1200, 34, string(global.kd_chips), KD_INV_YEL, 1, 0.8);
    draw_set_halign(fa_left);
    draw_set_font(KD_FONT_TEXT);
    kd_draw_chip(1222, 42, 9);
    }
    draw_set_colour(c_white);
    draw_set_alpha(1);
    kd_inv_matrix_off();
}

function kd_inv_draw_bag(_mx, _my)
{
    var _p = instance_find(obj_player, 0);
    var _rar = kd_gear_rarity();
    // the window: dark glass, a thin green edge with a soft glow
    draw_set_alpha(0.9);
    draw_set_colour(KD_INV_PANEL);
    draw_rectangle(40, 72, 1240, 696, false);
    draw_set_alpha(1);
    kd_glow_rect(40, 72, 1240, 696, KD_INV_GREEN, 0.4);
    draw_set_colour(make_colour_rgb(150, 158, 178));                       // a light grey 2 px frame (like the reference)
    draw_rectangle(40, 72, 1240, 696, true);
    draw_rectangle(41, 73, 1239, 695, true);
    // column dividers: faint
    draw_set_colour(merge_colour(KD_INV_PANEL, KD_INV_LINE, 0.5));
    draw_rectangle(450, 96, 450, 672, false);
    draw_rectangle(854, 96, 854, 672, false);

    // ================= LEFT: you + your slots =================
    kd_inv_head(64, 92, 432, global.kd_name, "EQUIPPED");
    kd_glow_dot(248, 220, 110, KD_INV_GREEN, 0.18 + 0.03 * sin(inv_t / 30));      // a soft light behind you
    kd_draw(248, 288, 1, "idle", inv_t div 15, global.kd_look, 5, c_white, 1, false);
    var _sl = kd_inv_slots();
    for (var i = 0; i < array_length(_sl); i++)
    {
        var _s = _sl[i];
        var _me = { kind : "slot", key : _s[4] };
        var _sel = kd_inv_same(_me, inv_sel), _hv = kd_inv_same(_me, inv_hov);
        var _it = (_s[4] == "head" || _s[4] == "face") ? kd_equip_get(_s[4]) : 0;
        var _edge = is_struct(_it) ? merge_colour(KD_INV_PANEL, _rar[_it.rarity].col, 0.7) : KD_INV_LINE;
        var _glow = is_struct(_it) ? _rar[_it.rarity].col : -1, _gs = is_struct(_it) ? 0.45 + 0.15 * _it.rarity : 0;
        if (_hv)  { _edge = KD_INV_GREEN; _glow = KD_INV_GREEN; _gs = 0.8; }
        if (_sel) { _edge = KD_INV_YEL;   _glow = KD_INV_YEL;   _gs = 1.1; }
        kd_inv_cell(_s[0], _s[1], _s[2], _s[3], _edge, _glow, _gs);
        var _cx = (_s[0] + _s[2]) / 2, _cy = (_s[1] + _s[3]) / 2 - 1;
        var _pop = (_sel && inv_pop > 0) ? inv_pop / 3 : 0;
        if (is_struct(_it)) { kd_glow_dot(_cx, _cy, 22, _rar[_it.rarity].col, 0.25); kd_gear_icon(_it, _cx, _cy, 36 + _pop); }
        else if (_s[4] == "weapon")
        {
            var _w = kd_weapon_get(global.kd_weapon);
            if (global.kd_weapon_out && !is_undefined(_w)) kd_sb_icon(_w.sprite, 0, _cx, _cy, 40 + _pop);
        }
        else if (_s[4] == "nade")
        {
            kd_sb_icon(spr_item, 1, _cx, _cy - 2, 26 + _pop);
            draw_set_font(KD_FONT_NUM);
            draw_set_halign(fa_right);
            draw_set_colour(KD_INV_YEL);
            draw_text_transformed(_s[2] - 4, _s[3] - 17, string(global.kd_grenades), kd_ts(0.75), kd_ts(0.75), 0);
            draw_set_font(KD_FONT_TEXT);
            draw_set_halign(fa_left);
        }
        else
        {
            draw_set_colour(KD_INV_FAINT);                              // empty: a faint "+"
            draw_rectangle(_cx - 5, _cy, _cx + 5, _cy, false);
            draw_rectangle(_cx, _cy - 5, _cx, _cy + 5, false);
        }
        draw_set_colour(_sel ? KD_INV_YEL : KD_INV_FAINT);
        draw_set_halign(fa_center);
        draw_text_transformed(_cx, _s[3] + 5, _s[5], kd_ts(0.78), kd_ts(0.78), 0);
        draw_set_halign(fa_left);
    }
    // HP: a glowing number + a thin bar
    if (_p != noone)
    {
        var _hy = 312;
        if (kd_touch_on())
        {
            var _hl = kd_ts(0.9);
            draw_set_colour(KD_INV_FAINT);
            draw_text_transformed(64, _hy, "HP", _hl, _hl, 0);
            var _hx = 64 + string_width("HP") * _hl + 10;
            draw_set_font(KD_FONT_NUM);
            var _hn = string(ceil(_p.hp));
            kd_glow_text(_hx, _hy, _hn, KD_INV_YEL, 1, 0.9);
            _hx += string_width(_hn) + 6;
            draw_set_font(KD_FONT_TEXT);
            draw_set_colour(KD_INV_DIM);
            draw_text_transformed(_hx, _hy, "/ " + string(_p.hp_max), _hl, _hl, 0);
            var _rg2 = kd_gear_bonus("regen");
            draw_set_halign(fa_right);
            draw_set_colour((_rg2 > 0) ? make_colour_rgb(110, 236, 120) : KD_INV_FAINT);
            draw_text_transformed(432, _hy, (_rg2 > 0) ? "+" + string_format(_rg2, 1, 1) + " HP/s" : "no regen", kd_ts(0.85), kd_ts(0.85), 0);
            draw_set_halign(fa_left);
            kd_inv_bar(64, _hy + string_height("A") * _hl + 8, 432, _p.hp / max(1, _p.hp_max), make_colour_rgb(255, 96, 90));
        }
        else
        {
        draw_set_colour(KD_INV_FAINT);
        draw_text_transformed(64, _hy, "HP", kd_ts(0.9), kd_ts(0.9), 0);
        draw_set_font(KD_FONT_NUM);
        var _hv1 = string(ceil(_p.hp));
        draw_set_colour(KD_INV_YEL);
        kd_glow_text(64, _hy + 16, _hv1, KD_INV_YEL, 1, 0.9);
        draw_set_colour(KD_INV_DIM);
        draw_text_transformed(64 + string_width(_hv1) + 6, _hy + 20, "/" + string(_p.hp_max), kd_ts(0.75), kd_ts(0.75), 0);
        draw_set_font(KD_FONT_TEXT);
        var _rg = kd_gear_bonus("regen");
        draw_set_halign(fa_right);
        draw_set_colour((_rg > 0) ? make_colour_rgb(110, 236, 120) : KD_INV_FAINT);
        draw_text_transformed(432, _hy, (_rg > 0) ? "+" + string_format(_rg, 1, 1) + " HP/s" : "no regen", kd_ts(0.85), kd_ts(0.85), 0);
        draw_set_halign(fa_left);
        kd_inv_bar(200, _hy + 26, 432, _p.hp / max(1, _p.hp_max), make_colour_rgb(255, 96, 90));
        }
    }

    // stats: two clean columns of rows
    kd_inv_head(64, 384, 432, "STATS");
    var _spd = (kd_skill_has("speed") ? 1.15 : 1) * (1 + 0.1 * kd_item_count("coffee")) * (1 + kd_gear_bonus("speed")) * kd_buff_mult("speed");
    var _st = [
        [make_colour_rgb(255, 150, 60),  "Damage",    string(round(kd_dmg_mult() * 100)) + "%"],
        [make_colour_rgb(255, 214, 70),  "Fire rate", string(round(100 / kd_rate_mult())) + "%"],
        [make_colour_rgb(98, 200, 244),  "Speed",     string(round(_spd * 100)) + "%"],
        [make_colour_rgb(176, 120, 255), "Blast",     string(round(kd_blast_mult() * 100)) + "%"],
        [make_colour_rgb(64, 226, 110),  "Grenades",  string(global.kd_grenades) + "/" + string(kd_grenade_max())],
        [make_colour_rgb(255, 96, 90),   "Max HP",    (_p != noone) ? string(_p.hp_max) : "-"],
        [make_colour_rgb(150, 160, 255), "Armour",    string(round(min(0.6, kd_gear_bonus("armor")) * 100)) + "%"],
        [make_colour_rgb(255, 214, 70),  "Crit",      string(round(kd_gear_bonus("crit") * 100)) + "%"],
        [make_colour_rgb(230, 80, 150),  "Lifesteal", string(round(kd_gear_bonus("lifesteal") * 100)) + "%"],
        [make_colour_rgb(110, 236, 120), "Regen",     string_format(kd_gear_bonus("regen"), 1, 1) + "/s"]
    ];
    for (var i = 0; i < array_length(_st); i++)
    {
        var _cx1 = 64 + (i div 5) * 192;
        kd_inv_row(_cx1, 424 + (i mod 5) * 48, _cx1 + 168, _st[i][0], _st[i][1], _st[i][2]);
    }

    // ================= CENTRE: the bag =================
    var _cnt = kd_bag_count();
    kd_inv_head(466, 92, 838, "BAG", string(_cnt) + " / " + string(KD_BAG_SIZE));
    for (var i = 0; i < KD_BAG_SIZE; i++)
    {
        var _c = kd_inv_cell_rect(i);
        var _me = { kind : "bag", key : i };
        var _sel = kd_inv_same(_me, inv_sel), _hv = kd_inv_same(_me, inv_hov);
        var _it = global.kd_bag[i];
        var _edge = merge_colour(KD_INV_PANEL, KD_INV_LINE, 0.7), _glow = -1, _gs = 0;
        if (is_struct(_it))
        {
            _edge = merge_colour(KD_INV_PANEL, _rar[_it.rarity].col, 0.6);
            _glow = _rar[_it.rarity].col;
            _gs = 0.35 + 0.2 * _it.rarity + ((_it.rarity >= 2) ? 0.15 * sin(inv_t / 12 + i) : 0);   // Epic / Legendary pulse
        }
        if (_hv)  { _edge = KD_INV_GREEN; _glow = KD_INV_GREEN; _gs = 0.8; }
        if (_sel) { _edge = KD_INV_YEL;   _glow = KD_INV_YEL;   _gs = 1.1; }
        kd_inv_cell(_c[0], _c[1], _c[2], _c[3], _edge, _glow, _gs);
        if (is_struct(_it))
        {
            var _rc = _rar[_it.rarity].col;
            var _ccx = (_c[0] + _c[2]) / 2, _ccy = (_c[1] + _c[3]) / 2 - 2;
            kd_glow_dot(_ccx, _ccy, 26, _rc, 0.15 + 0.08 * _it.rarity);
            draw_set_colour(_rc);                                         // rarity: a small dot per tier, top left
            for (var g = 0; g <= _it.rarity; g++) draw_rectangle(_c[0] + 5 + g * 5, _c[1] + 5, _c[0] + 7 + g * 5, _c[1] + 7, false);
            var _pop = (_sel && inv_pop > 0) ? inv_pop / 3 : 0;
            kd_gear_icon(_it, _ccx, _ccy, 40 + _pop + (_hv ? 2 : 0));
        }
    }

    // ---------- the item card: follows the mouse (else what you clicked) ----------
    var _x1 = KD_INV_CX1, _y1 = KD_INV_CY1, _x2 = KD_INV_CX2, _y2 = KD_INV_CY2;
    var _hshow = inv_hov;
    if (!is_undefined(_hshow) && _hshow.kind == "bag" && !is_struct(global.kd_bag[_hshow.key])) _hshow = undefined;
    var _show = !is_undefined(_hshow) ? _hshow : inv_sel;
    var _sit = kd_inv_item(_show);
    var _acc = is_struct(_sit) ? _rar[_sit.rarity].col : KD_INV_LINE;
    kd_glow_line(_x1, _y1, _x2, _acc);                                    // a glowing top line in the rarity colour
    var _ix = _x1 + 34, _iy = _y1 + 46, _tx = _x1 + 80;
    if (is_struct(_sit))
    {
        kd_glow_dot(_ix, _iy, 34, _acc, 0.35);
        kd_gear_icon(_sit, _ix, _iy, 46);
        draw_set_colour(_acc);
        kd_glow_text(_tx, _y1 + 10, kd_custom_data().acc_names[_sit.acc], _acc, 1.1, 0.6);
        draw_set_colour(KD_INV_FAINT);
        draw_text_transformed(_tx, _y1 + 32, string_upper(_rar[_sit.rarity].name + "  " + kd_gear_slot(_sit.acc)), 0.75, 0.75, 0);
        for (var k = 0; k < array_length(_sit.stats); k++)
        {
            var _a = kd_inv_attr(_sit.stats[k].stat);
            var _ly = _y1 + 54 + k * 21;
            kd_glow_dot(_tx + 3, _ly + 6, 7, _a[0], 0.4);
            draw_set_colour(_a[0]);
            draw_rectangle(_tx + 1, _ly + 4, _tx + 5, _ly + 8, false);
            draw_set_colour(_a[0]);                                       // the attribute's colour (kd_stat_colour)
            draw_text_transformed(_tx + 14, _ly, kd_gear_stat_text(_sit.stats[k]), kd_ts(0.9), kd_ts(0.9), 0);
        }
        var _worn = (_show.kind == "slot");
        var _cur = kd_equip_get(kd_gear_slot(_sit.acc));
        draw_set_colour(_worn ? KD_INV_GREEN : KD_INV_YEL);
        draw_text_transformed(_x1, _y2 - 31, _worn ? "WORN" : "IN BAG", kd_ts(0.9), kd_ts(0.9), 0);
        if (!_worn)
        {
            draw_set_colour(KD_INV_FAINT);
            draw_text_transformed(_x1 + 70, _y2 - 30, is_struct(_cur) ? "swaps " + kd_custom_data().acc_names[_cur.acc] : "slot empty", kd_ts(0.72), kd_ts(0.72), 0);
        }
    }
    else if (!is_undefined(_show) && _show.kind == "slot" && _show.key == "weapon")
    {
        var _w = kd_weapon_get(global.kd_weapon);
        if (global.kd_weapon_out && !is_undefined(_w))
        {
            kd_glow_dot(_ix, _iy, 34, KD_INV_YEL, 0.25);
            kd_sb_icon(_w.sprite, 0, _ix, _iy, 50);
            draw_set_colour(KD_INV_YEL);
            kd_glow_text(_tx, _y1 + 10, _w.name, KD_INV_YEL, 1.1, 0.6);
            draw_set_colour(KD_INV_FAINT);
            draw_text_transformed(_tx, _y1 + 32, "WEAPON", kd_ts(0.75), kd_ts(0.75), 0);
            draw_set_colour(KD_INV_DIM);
            draw_text_ext_transformed(_tx, _y1 + 54, _w.desc, 28, (_x2 - _tx) / kd_ts(0.82), kd_ts(0.82), kd_ts(0.82), 0);
        }
        else { draw_set_colour(KD_INV_FAINT); draw_text_transformed(_tx, _y1 + 16, "Weapon holstered (Q)", 1, 1, 0); }
    }
    else if (!is_undefined(_show) && _show.kind == "slot" && _show.key == "nade")
    {
        kd_glow_dot(_ix, _iy, 34, KD_INV_GREEN, 0.25);
        kd_sb_icon(spr_item, 1, _ix, _iy, 40);
        draw_set_colour(KD_INV_GREEN);
        kd_glow_text(_tx, _y1 + 10, "Grenades", KD_INV_GREEN, 1.1, 0.6);
        draw_set_colour(KD_INV_FAINT);
        draw_text_transformed(_tx, _y1 + 32, "THROW WITH G", kd_ts(0.75), kd_ts(0.75), 0);
        draw_set_colour(KD_INV_DIM);
        draw_text_transformed(_tx, _y1 + 52, string(global.kd_grenades) + " / " + string(kd_grenade_max()) + "  -  refill from item boxes", 0.88, 0.88, 0);
    }
    else
    {
        draw_set_colour(KD_INV_FAINT);
        draw_text_transformed(_x1, _y1 + 16, (kd_touch_on() ? "Tap an item to see it." : "Point at an item to see it."), 1, 1, 0);
    }
    // buttons: outlined; hover = filled + glow
    var _b = kd_inv_same(_show, inv_sel) ? kd_inv_buttons() : [];   // (the buttons belong to the item you clicked)
    for (var i = 0; i < array_length(_b); i++)
    {
        var _bh = point_in_rectangle(_mx, _my, _b[i][0], _b[i][1], _b[i][2], _b[i][3]);
        var _bc = (_b[i][4] == "drop") ? make_colour_rgb(230, 70, 80) : KD_INV_GREEN;
        if (_bh) { kd_glow_rect(_b[i][0], _b[i][1], _b[i][2], _b[i][3], _bc, 1); draw_set_colour(_bc); draw_rectangle(_b[i][0], _b[i][1], _b[i][2], _b[i][3], false); }
        draw_set_colour(_bc);
        draw_rectangle(_b[i][0], _b[i][1], _b[i][2], _b[i][3], true);
        draw_set_colour(_bh ? KD_INV_INK : _bc);
        draw_set_halign(fa_center);
        draw_set_valign(fa_middle);
        draw_text_transformed((_b[i][0] + _b[i][2]) / 2, (_b[i][1] + _b[i][3]) / 2 + 1, _b[i][5], kd_ts(0.82), kd_ts(0.82), 0);
        draw_set_valign(fa_top);
        draw_set_halign(fa_left);
    }
    // bag capacity: a thin glowing bar
    draw_set_colour(KD_INV_FAINT);
    draw_text_transformed(KD_INV_CX1, 622, "CAPACITY", kd_ts(0.8), kd_ts(0.8), 0);
    kd_inv_bar(KD_INV_CX1 + 92, 629, KD_INV_CX2, _cnt / KD_BAG_SIZE, KD_INV_GREEN);
    draw_set_colour(KD_INV_FAINT);
    draw_set_halign(fa_center);
    var _ct = kd_touch_on() ? "Crate gear: USE wears it, old one comes here" : "Crate gear: E to wear - your old one goes here";
    var _cs = kd_fit_scale(_ct, kd_ts(0.75), KD_INV_CX2 - KD_INV_CX1 + 20);
    draw_text_transformed(652, 654, _ct, _cs, _cs, 0);
    draw_set_halign(fa_left);

    // ================= RIGHT =================
    // gear bonus: dot | name | value  (active ones glow, the rest are faint)
    kd_inv_head(870, 92, 1226, "GEAR BONUS");
    var _attrs = ["dmg", "hp", "speed", "crit", "lifesteal", "regen", "armor"];
    for (var i = 0; i < 7; i++)
    {
        var _a = kd_inv_attr(_attrs[i]);
        var _v = kd_gear_bonus(_attrs[i]);
        var _vt = "-";
        if (_v > 0)
        {
            switch (_attrs[i])
            {
                case "hp":    _vt = "+" + string(round(_v)); break;
                case "regen": _vt = "+" + string_format(_v, 1, 1) + "/s"; break;
                case "armor": _vt = "-" + string(round(min(0.6, _v) * 100)) + "%"; break;
                default:      _vt = "+" + string(round(_v * 100)) + "%";
            }
        }
        kd_inv_row(870, 128 + i * 34, 1226, _a[0], _a[2], _vt, _v > 0);
    }
    // rarity: four glowing dots in a row
    kd_inv_head(870, 384, 1226, "RARITY");
    for (var i = 0; i < 4; i++)
    {
        var _lx = 870 + (i mod 2) * 182, _ly = 420 + (i div 2) * 28;      // (two by two: the bigger text didn't fit four across)
        kd_glow_dot(_lx + 5, _ly + 8, 12, _rar[i].col, 0.5);
        draw_set_colour(_rar[i].col);
        draw_rectangle(_lx + 2, _ly + 5, _lx + 8, _ly + 11, false);
        var _rs = kd_fit_scale(_rar[i].name, 0.95, kd_touch_on() ? 124 : 100);
        draw_text_transformed(_lx + 16, _ly, _rar[i].name, _rs, _rs, 0);
        draw_set_colour(KD_INV_FAINT);
        var _stx = _lx + 16 + string_width(_rar[i].name) * _rs + 8, _stt = kd_touch_on() ? "x" + string(_rar[i].stats) : string(_rar[i].stats) + " stat" + ((_rar[i].stats > 1) ? "s" : "");
        var _ss = kd_fit_scale(_stt, 0.75, _lx + 176 - _stx);
        draw_text_transformed(_stx, _ly + 2, _stt, _ss, _ss, 0);
    }
    // controls: key in yellow, what it does beside it
    kd_inv_head(870, 484, 1226, "CONTROLS");
    var _ctl = [["CLICK", "select"], ["E / 2x CLICK", "wear / take off"], ["X", "drop"], ["K", "skill tree"], ["I / ESC", "close"]];
    if (kd_touch_on()) _ctl = [["TAP", "select an item"], ["2x TAP", "wear / take off"], ["CARD", "wear, drop, locker"], ["SKILLS", "the skill tree tab"], ["BACK", "close"]];   // (phones: no keys)
    for (var i = 0; i < array_length(_ctl); i++)
    {
        var _lx = 870, _ly = 520 + i * 30;                                  // one column: key | what it does
        draw_set_colour(KD_INV_YEL);
        var _ks = kd_fit_scale(_ctl[i][0], 0.95, 140), _ds = kd_fit_scale(_ctl[i][1], 0.95, 1226 - _lx - 150);
        draw_text_transformed(_lx, _ly, _ctl[i][0], _ks, _ks, 0);
        draw_set_colour(KD_INV_DIM);
        draw_text_transformed(_lx + 150, _ly, _ctl[i][1], _ds, _ds, 0);
    }
    draw_set_colour(c_white);
}

// ================================================================ SETTINGS (the gear button / MENU -> SETTINGS)
// Same look as the CHARACTER menu (dark glass, teal glow, tabs) as ONE narrow, tall column in the middle:
//   tabs AUDIO (three sliders: drag them) / DISPLAY / CHAT, then the page, then a big CLOSE at the bottom.
// Drawn full size on the 1280 x 720 GUI so text + controls stay big enough to read and tap on a phone.
// Opening it PAUSES the game (kd_set_pause): everything but obj_game is frozen, the last frame stays on screen.
// obj_game calls kd_set_step (Step) and kd_set_draw (Draw GUI) while settings_open; they run as obj_game.
#macro KD_SET_X1 410
#macro KD_SET_X2 870
#macro KD_SET_CX1 430             // the content, left / right
#macro KD_SET_CX2 850
#macro KD_SET_TS 1.0              // label text scale
#macro KD_SET_RH 34               // row height
#macro KD_SET_STEP 40             // row to row

/// freeze / unfreeze the game for the settings panel: a copy of the last frame is drawn instead of the room
/// (obj_game Post Draw), every other instance is deactivated, and brought back as it was when it closes
function kd_set_pause(_on)
{
    if (_on)
    {
        if (set_paused) return;
        set_snap = -1;
        if (surface_exists(application_surface))
        {
            set_snap = surface_create(surface_get_width(application_surface), surface_get_height(application_surface));
            surface_copy(set_snap, 0, 0, application_surface);
        }
        instance_deactivate_all(true);
        set_paused = true;
        set_pause_t = 0;
        set_drag = "";
    }
    else
    {
        if (!set_paused) return;
        instance_activate_all();
        if (set_snap != -1 && surface_exists(set_snap)) surface_free(set_snap);
        set_snap = -1;
        set_paused = false;
    }
}

/// the whole page, top to bottom, centred on the screen: { w : the controls, y1, y2 : the panel's top / bottom }
///   each control: { id, kind, label, x1, y1, x2, y2 } (+ opts for "seg"); kind "head" = a section title
function kd_set_layout()
{
    var _w = [], _x1 = KD_SET_CX1, _x2 = KD_SET_CX2, _y = 70;
    var _row = function(_arr, _id, _kind, _label, _x1, _x2, _y, _opts = undefined)
    {
        var _c = { id : _id, kind : _kind, label : _label, x1 : _x1, y1 : _y, x2 : _x2, y2 : _y + KD_SET_RH };
        if (!is_undefined(_opts)) _c.opts = _opts;
        array_push(_arr, _c);
        return _y + KD_SET_STEP;
    };
    _y = _row(_w, "", "head", "Audio", _x1, _x2, _y);
    _y = _row(_w, "vol_master", "slider", "Master", _x1, _x2, _y);
    _y = _row(_w, "vol_music",  "slider", "Music",  _x1, _x2, _y);
    _y = _row(_w, "vol_hum",    "slider", "Lab hum", _x1, _x2, _y);
    _y += 6;
    _y = _row(_w, "", "head", "Display", _x1, _x2, _y);
    _y = _row(_w, "shader", "seg", "Shader", _x1, _x2, _y, ["Off", "Clean", "CRT", "Neon"]);
    if (os_browser == browser_not_a_browser) _y = _row(_w, "window", "button", "Window size", _x1, _x2, _y);
    if (os_type == os_windows || os_type == os_macosx || os_type == os_linux) _y = _row(_w, "touch", "toggle", "Touch controls", _x1, _x2, _y);   // (phones: always on)
    _y += 6;
    _y = _row(_w, "", "head", "Chat", _x1, _x2, _y);
    _y = _row(_w, "name",    "button", "Your name",      _x1, _x2, _y);
    _y = _row(_w, "bubbles", "toggle", "Speech bubbles", _x1, _x2, _y);
    _y = _row(_w, "log",     "toggle", "Chat log",       _x1, _x2, _y);
    _y = _row(_w, "time",    "seg",    "Bubble time",    _x1, _x2, _y, ["3 s", "5 s", "8 s"]);
    _y = _row(_w, "npc",     "toggle", "NPC replies",    _x1, _x2, _y);
    _y += 8;
    array_push(_w, { id : "close", kind : "close", label : "CLOSE", x1 : _x1, y1 : _y, x2 : _x2, y2 : _y + 44 });
    var _bot = _y + 44 + 18;
    // centre the panel on the screen (it starts at y 0 above)
    var _dy = round((720 - _bot) / 2);
    for (var i = 0; i < array_length(_w); i++) { _w[i].y1 += _dy; _w[i].y2 += _dy; }
    array_push(_w, { id : "close", kind : "x", label : "", x1 : KD_SET_X2 - 50, y1 : _dy + 12, x2 : KD_SET_X2 - 12, y2 : _dy + 50 });
    return { w : _w, y1 : _dy, y2 : _bot + _dy };
}
function kd_set_widgets() { return kd_set_layout().w; }

/// the control part of a row (toggle / seg / button sit on the right of their row, the label on the left)
function kd_set_ctrl_rect(_c)
{
    switch (_c.kind)
    {
        case "toggle": return [_c.x2 - 100, _c.y1, _c.x2, _c.y2];
        case "seg":    return [_c.x2 - 64 * array_length(_c.opts), _c.y1, _c.x2, _c.y2];
        case "button": return [_c.x2 - 220, _c.y1, _c.x2, _c.y2];
    }
    return [_c.x1, _c.y1, _c.x2, _c.y2];
}

/// current values
function kd_set_vol(_id)
{
    switch (_id)
    {
        case "vol_master": return global.kd_sfx_vol;
        case "vol_music":  return global.kd_music_on ? global.kd_music_vol : 0;
        case "vol_hum":    return global.kd_hum_on ? global.kd_hum_vol : 0;
    }
    return 0;
}
function kd_set_vol_set(_id, _v)
{
    _v = clamp(round(_v * 20) / 20, 0, 1);                      // steps of 5 %
    switch (_id)
    {
        case "vol_master": global.kd_sfx_vol = _v; break;
        case "vol_music":  global.kd_music_vol = _v; global.kd_music_on = (_v > 0); break;
        case "vol_hum":    global.kd_hum_vol = _v;   global.kd_hum_on = (_v > 0); break;
    }
    kd_music_update();
    kd_ambience_update();
}
function kd_set_on(_id)
{
    switch (_id)
    {
        case "bubbles": return global.kd_show_bubbles;
        case "log":     return global.kd_show_log;
        case "npc":     return global.kd_npc_replies;
        case "touch":   return kd_touch_on();
    }
    return false;
}
function kd_set_seg(_id)
{
    if (_id == "shader") return global.kd_shader;
    if (_id == "time")   return (global.kd_bubble_time <= 3) ? 0 : ((global.kd_bubble_time <= 5) ? 1 : 2);
    return 0;
}
/// the slider track's x range inside its row
function kd_set_track(_c) { return [_c.x1 + 120, _c.x2 - 70]; }   // (label left, % right)

/// (obj_game Step, while settings_open and not typing the name) - _click = a tap / click, this step
function kd_set_step(_mx, _my, _click)
{
    if (!variable_instance_exists(id, "set_drag")) set_drag = "";
    var _w = kd_set_widgets();
    var _held = mouse_check_button(mb_left) || device_mouse_check_button(0, mb_left);
    // sliders: press anywhere on the row and drag (works for a finger too: no "click" needed)
    if (!_held) set_drag = "";
    else if (set_drag == "" && !(kd_touch_on() && device_mouse_check_button_pressed(0, mb_left)))   // (touch: the finger's spot is only right from the 2nd frame)
    {
        for (var i = 0; i < array_length(_w); i++)
            if (_w[i].kind == "slider" && point_in_rectangle(_mx, _my, _w[i].x1, _w[i].y1, _w[i].x2, _w[i].y2)) { set_drag = _w[i].id; kd_sfx(snd_ui_click, 0.02, 0.5); }
    }
    if (set_drag != "")
    {
        for (var i = 0; i < array_length(_w); i++) if (_w[i].id == set_drag)
        {
            var _tr = kd_set_track(_w[i]);
            var _v = (_mx - _tr[0]) / (_tr[1] - _tr[0]);
            if (abs(clamp(round(_v * 20) / 20, 0, 1) - kd_set_vol(set_drag)) > 0.001) kd_set_vol_set(set_drag, _v);
        }
        return;
    }
    if (!_click) return;
    for (var i = 0; i < array_length(_w); i++)
    {
        var _c = _w[i];
        if (_c.kind == "slider" || _c.kind == "head") continue;
        var _r = kd_set_ctrl_rect(_c);
        // (a toggle / button also reacts to a tap on its label: bigger target for thumbs)
        var _hit = (_c.kind == "seg") ? point_in_rectangle(_mx, _my, _r[0], _r[1], _r[2], _r[3]) : point_in_rectangle(_mx, _my, _c.x1, _c.y1, _c.x2, _c.y2);
        if (!_hit) continue;
        kd_sfx(snd_ui_click);
        switch (_c.id)
        {
            case "tab":     set_tab = _c.tab; break;
            case "bubbles": global.kd_show_bubbles = !global.kd_show_bubbles; break;
            case "log":     global.kd_show_log = !global.kd_show_log; break;
            case "npc":     global.kd_npc_replies = !global.kd_npc_replies; break;
            case "touch":
                if (kd_touch_on()) { global.kd_touch_force = false; global.kd_touch_seen = false; }
                else global.kd_touch_force = true;
                break;
            case "window":  kd_window_next(); break;
            case "name":
                name_editing = true;
                keyboard_string = global.kd_name;
                chat_text = global.kd_name;
                break;
            case "shader":
            case "time":
                var _k = clamp(floor((_mx - _r[0]) / ((_r[2] - _r[0]) / array_length(_c.opts))), 0, array_length(_c.opts) - 1);
                if (_c.id == "shader") global.kd_shader = _k;
                else global.kd_bubble_time = [3, 5, 8][_k];
                break;
            case "close":   settings_open = false; kd_sfx(snd_ui_close); break;
        }
        return;
    }
}

/// (obj_game Draw GUI, while settings_open)
function kd_set_draw(_mx, _my)
{
    if (!variable_instance_exists(id, "set_drag")) set_drag = "";
    var _touch = kd_touch_on();
    var _L = kd_set_layout(), _w = _L.w, _py1 = _L.y1, _py2 = _L.y2;
    draw_set_font(KD_FONT_TEXT);
    draw_set_valign(fa_top);
    draw_set_halign(fa_left);
    // a light dim over the (paused) game, then the window: see-through dark glass, grey frame, soft teal glow
    draw_set_alpha(0.35);
    draw_set_colour(c_black);
    draw_rectangle(0, 0, 1280, 720, false);
    draw_set_alpha(0.8);
    draw_set_colour(KD_INV_PANEL);
    draw_rectangle(KD_SET_X1, _py1, KD_SET_X2, _py2, false);
    draw_set_alpha(1);
    kd_glow_rect(KD_SET_X1, _py1, KD_SET_X2, _py2, KD_INV_GREEN, 0.35);
    draw_set_colour(make_colour_rgb(150, 158, 178));
    draw_rectangle(KD_SET_X1, _py1, KD_SET_X2, _py2, true);
    draw_set_colour(KD_INV_GREEN);
    draw_rectangle(KD_SET_X1 + 1, _py1, KD_SET_X2 - 1, _py1 + 2, false);
    // title + PAUSED
    draw_set_font(KD_FONT_TITLE);
    draw_set_valign(fa_middle);
    kd_glow_text(KD_SET_CX1, _py1 + 31, "SETTINGS", KD_INV_TITLE, 1.4, 1, KD_INV_GREEN);
    draw_set_font(KD_FONT_TEXT);
    draw_set_colour(KD_INV_YEL);
    draw_set_halign(fa_right);
    draw_text_transformed(KD_SET_X2 - 60, _py1 + 32, "PAUSED", 0.8, 0.8, 0);

    for (var i = 0; i < array_length(_w); i++)
    {
        var _c = _w[i];
        var _hv = !_touch && point_in_rectangle(_mx, _my, _c.x1, _c.y1, _c.x2, _c.y2);
        var _cy = (_c.y1 + _c.y2) / 2;
        draw_set_halign(fa_left);
        draw_set_valign(fa_middle);
        if (_c.kind != "head" && _c.kind != "close" && _c.kind != "x")
        {
            draw_set_colour(_hv ? KD_INV_TITLE : KD_INV_DIM);
            var _ls = kd_fit_scale(_c.label, KD_SET_TS, (_c.kind == "slider") ? 110 : 190);
            draw_text_transformed(_c.x1, _cy, _c.label, _ls, _ls, 0);
        }
        switch (_c.kind)
        {
            case "head":
                draw_set_valign(fa_top);
                kd_glow_text(_c.x1, _c.y1 + 6, string_upper(_c.label), KD_INV_TITLE, 0.95, 0.8, KD_INV_GREEN);
                kd_glow_line(_c.x1, _c.y1 + 30, _c.x2, KD_INV_GREEN);
                break;

            case "slider":
                var _v = kd_set_vol(_c.id), _tr = kd_set_track(_c), _drag = (set_drag == _c.id);
                draw_set_halign(fa_right);
                draw_set_colour((_v > 0) ? KD_INV_YEL : KD_INV_FAINT);
                draw_text_transformed(_c.x2, _cy, (_v > 0) ? string(round(_v * 100)) + "%" : "OFF", 0.95, 0.95, 0);
                kd_inv_cell(_tr[0] - 6, _cy - 7, _tr[1] + 6, _cy + 7, KD_INV_LINE, -1, 0);
                var _fx = lerp(_tr[0], _tr[1], _v);
                if (_v > 0)
                {
                    kd_glow_rect(_tr[0], _cy - 2, _fx, _cy + 2, KD_INV_GREEN, 0.6);
                    draw_set_colour(KD_INV_GREEN);
                    draw_rectangle(_tr[0], _cy - 2, _fx, _cy + 2, false);
                }
                var _kr = _drag ? 13 : 11;
                kd_glow_dot(_fx, _cy, _kr + 9, KD_INV_GREEN, _drag ? 0.5 : 0.25);
                draw_set_colour(KD_INV_INK);
                draw_circle(_fx, _cy, _kr + 2, false);
                draw_set_colour(_drag ? c_white : KD_INV_TITLE);
                draw_circle(_fx, _cy, _kr, false);
                draw_set_colour(KD_INV_GREEN);
                draw_circle(_fx, _cy, _kr * 0.45, false);
                break;

            case "toggle":
                var _on = kd_set_on(_c.id), _r = kd_set_ctrl_rect(_c);
                kd_inv_cell(_r[0], _r[1], _r[2], _r[3], _on ? KD_INV_GREEN : KD_INV_LINE, _on ? KD_INV_GREEN : -1, 0.5);
                var _kx = _on ? _r[2] - 20 : _r[0] + 20;
                draw_set_colour(_on ? KD_INV_GREEN : KD_INV_FAINT);
                draw_rectangle(_kx - 12, _r[1] + 8, _kx + 12, _r[3] - 8, false);
                draw_set_halign(fa_center);
                draw_text_transformed(_on ? _r[0] + 34 : _r[2] - 34, _cy, _on ? "ON" : "OFF", 0.9, 0.9, 0);
                break;

            case "seg":
                var _r = kd_set_ctrl_rect(_c), _n = array_length(_c.opts), _sel = kd_set_seg(_c.id);
                var _sw = (_r[2] - _r[0]) / _n;
                for (var k = 0; k < _n; k++)
                {
                    var _sx1 = round(_r[0] + k * _sw), _sx2 = round(_r[0] + (k + 1) * _sw) - 4;
                    var _on = (k == _sel), _sh = !_touch && point_in_rectangle(_mx, _my, _sx1, _r[1], _sx2, _r[3]);
                    kd_inv_cell(_sx1, _r[1], _sx2, _r[3], _on ? KD_INV_GREEN : (_sh ? KD_INV_DIM : KD_INV_LINE), _on ? KD_INV_GREEN : -1, 0.5);
                    draw_set_halign(fa_center);
                    draw_set_colour(_on ? KD_INV_GREEN : (_sh ? KD_INV_TITLE : KD_INV_DIM));
                    var _ts = kd_fit_scale(_c.opts[k], 0.9, _sx2 - _sx1 - 6);
                    draw_text_transformed((_sx1 + _sx2) / 2, _cy, _c.opts[k], _ts, _ts, 0);
                }
                break;

            case "button":
                var _r = kd_set_ctrl_rect(_c), _val = "", _ed = false;
                if (_c.id == "window") _val = kd_window_mode_name();
                if (_c.id == "name")
                {
                    _ed = name_editing;
                    _val = _ed ? chat_text + (((blink div 30) mod 2 == 0) ? "|" : "") : global.kd_name;
                }
                kd_inv_cell(_r[0], _r[1], _r[2], _r[3], (_hv || _ed) ? KD_INV_GREEN : KD_INV_LINE, _ed ? KD_INV_GREEN : -1, 0.5);
                draw_set_colour(_ed ? KD_INV_TITLE : KD_INV_YEL);
                var _ts = kd_fit_scale(_val, 1, _r[2] - _r[0] - 56);
                draw_text_transformed(_r[0] + 12, _cy, _val, _ts, _ts, 0);
                draw_set_halign(fa_right);
                draw_set_colour(KD_INV_FAINT);
                draw_text_transformed(_r[2] - 10, _cy, (_c.id == "name") ? "edit" : ">", 0.75, 0.75, 0);
                break;

            case "close":
                kd_inv_cell(_c.x1, _c.y1, _c.x2, _c.y2, KD_INV_GREEN, KD_INV_GREEN, _hv ? 1 : 0.5);
                draw_set_font(KD_FONT_TITLE);
                draw_set_halign(fa_center);
                draw_set_colour(_hv ? c_white : KD_INV_GREEN);
                draw_text_transformed((_c.x1 + _c.x2) / 2, _cy, name_editing ? "SAVE NAME: ENTER" : _c.label, 1.3, 1.3, 0);
                draw_set_font(KD_FONT_TEXT);
                break;

            case "x":
                kd_inv_cell(_c.x1, _c.y1, _c.x2, _c.y2, _hv ? KD_INV_GREEN : KD_INV_LINE, -1, 0);
                var _xc = (_c.x1 + _c.x2) / 2, _yc = (_c.y1 + _c.y2) / 2;
                draw_set_colour(_hv ? KD_INV_GREEN : KD_INV_DIM);
                draw_line_width(_xc - 8, _yc - 8, _xc + 8, _yc + 8, 3);
                draw_line_width(_xc - 8, _yc + 8, _xc + 8, _yc - 8, 3);
                break;
        }
    }
    draw_set_colour(c_white);
    draw_set_halign(fa_left);
    draw_set_valign(fa_top);
}

/// (obj_game Step) typing a new player name - from the settings panel or the character creator
function kd_name_edit_step(_mx, _my, _click)
{
    // typing a new player name (from the settings panel)
    // phones: no keyboard to type on - the phone's own text box asks for it (get_string_async, Async Dialog event)
    if (kd_touch_on() && txt_req == -1 && txt_done == 0) txt_req = kd_txt_ask("Your name", global.kd_name, 16, false);
    if (txt_done == 1) keyboard_string = string(txt_val);
    chat_text = string_copy(keyboard_string, 1, KD_NAME_MAX);
    keyboard_string = chat_text;
    // (in the character creator, clicking anywhere outside the username box also saves it)
    var _nr0 = kd_cz_name_rect();
    var _away = select_open && _click && !point_in_rectangle(_mx, _my, _nr0[0], _nr0[1], _nr0[2], _nr0[3]);
    var _tdone = txt_done;
    txt_done = 0;
    var _tw = (txt_req != -1);                          // phones: the text box is up - only its OK / Cancel ends this
    if (_tw) _away = false;
    if ((!_tw && kd_key_pressed(vk_enter)) || _away || _tdone == 1)
    {
        if (string_replace_all(chat_text, " ", "") != "") { global.kd_name = chat_text; kd_name_save(); }
        name_editing = false;
        keyboard_string = "";
    }
    else if ((!_tw && kd_key_pressed(vk_escape)) || _tdone == 2)
    {
        name_editing = false;
        keyboard_string = "";
    }
}
