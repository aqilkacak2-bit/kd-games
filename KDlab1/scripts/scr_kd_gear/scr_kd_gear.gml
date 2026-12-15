/// scr_kd_gear - GEAR: accessories you WEAR (head + face slot) and keep, each with rolled attributes
///
///   Rarity     Common (1 attribute) / Rare (2) / Epic (2, stronger) / Legendary (3, strongest)
///   Attributes damage, max health, speed, crit chance, lifesteal, regen, armour
///   Slots      face = the Oni mask, head = the Cap. Both show on your character.
///   Keep it    your gear is SAVED (kd_save.ini) - it stays between rooms and when you quit and come back
///   Get it     crates drop gear (obj_acc_pickup). E next to it = wear it; whatever you wore in that slot
///              drops on the ground (so you can change your mind)
///   Drop it    the DROP button on its card in the HUD (top, next to your player card)
///
/// An item: { acc : accessory number (kd_custom_data acc_*), tint, rarity : 0..3, stats : [{ stat, amt }, ...] }

#macro KD_GEAR_FILE "kd_save.ini"

function kd_gear_rarity()
{
    static r = [
        { name : "Common",    col : make_colour_rgb(214, 220, 228), stats : 1, mult : 1.0, weight : 55 },
        { name : "Rare",      col : make_colour_rgb(90, 170, 255),  stats : 2, mult : 1.3, weight : 28 },
        { name : "Epic",      col : make_colour_rgb(190, 110, 255), stats : 2, mult : 1.7, weight : 13 },
        { name : "Legendary", col : make_colour_rgb(255, 200, 70),  stats : 3, mult : 2.2, weight : 4 }
    ];
    return r;
}

/// which slot an accessory goes in
function kd_gear_slot(_acc)
{
    var _s = kd_custom_data().acc_slot;
    return (_acc > 0 && _acc < array_length(_s) && _s[_acc] == "face") ? "face" : "head";
}

if (!variable_global_exists("kd_equip")) global.kd_equip = { head : 0, face : 0 };

/// what you wear in a slot ("head" / "face"): the item struct, or 0 = nothing. Always safe to call.
function kd_equip_get(_slot)
{
    if (!variable_global_exists("kd_equip") || !is_struct(global.kd_equip)) global.kd_equip = { head : 0, face : 0 };
    if (!variable_struct_exists(global.kd_equip, _slot)) return 0;
    var _it = variable_struct_get(global.kd_equip, _slot);
    return is_struct(_it) ? _it : 0;
}
/// put an item (or 0 = nothing) in a slot
function kd_equip_set(_slot, _it)
{
    if (!variable_global_exists("kd_equip") || !is_struct(global.kd_equip)) global.kd_equip = { head : 0, face : 0 };
    variable_struct_set(global.kd_equip, _slot, is_struct(_it) ? _it : 0);
}
global.kd_gear_btns = [];          // the HUD's DROP buttons this frame: [x1, y1, x2, y2, slot]

// ---------------------------------------------------------------- attributes
/// total of one attribute from everything you wear: dmg / speed / crit / lifesteal / armor = fractions, hp = flat, regen = HP/s
function kd_gear_bonus(_stat)
{
    var _sum = 0;
    var _slots = ["head", "face"];
    for (var s = 0; s < 2; s++)
    {
        var _it = kd_equip_get(_slots[s]);
        if (!is_struct(_it)) continue;
        for (var k = 0; k < array_length(_it.stats); k++)
        {
            var _st = _it.stats[k];       // (an item saved by an older version may miss a field)
            if (is_struct(_st) && variable_struct_exists(_st, "stat") && variable_struct_exists(_st, "amt") && _st.stat == _stat && is_numeric(_st.amt)) _sum += _st.amt;
        }
    }
    return _sum;
}

/// each attribute's colour, used everywhere it's shown (gear cards, pickups, the inventory):
///   damage red, max health green, speed blue, crit yellow, lifesteal pink, regen teal, armour lavender
function kd_stat_colour(_stat)
{
    switch (_stat)
    {
        case "dmg":       return make_colour_rgb(255, 92, 92);
        case "hp":        return make_colour_rgb(96, 230, 120);
        case "speed":     return make_colour_rgb(90, 172, 255);
        case "crit":      return make_colour_rgb(255, 214, 70);
        case "lifesteal": return make_colour_rgb(240, 100, 176);
        case "regen":     return make_colour_rgb(78, 214, 200);
        case "armor":     return make_colour_rgb(176, 164, 255);
    }
    return c_white;
}

/// one attribute as text: "+35% damage", "+40 max health", "+8% crit chance" ...
function kd_gear_stat_text(_s)
{
    switch (_s.stat)
    {
        case "dmg":       return "+" + string(round(_s.amt * 100)) + "% damage";
        case "hp":        return "+" + string(round(_s.amt)) + " max health";
        case "speed":     return "+" + string(round(_s.amt * 100)) + "% speed";
        case "crit":      return "+" + string(round(_s.amt * 100)) + "% crit chance";
        case "lifesteal": return "+" + string(round(_s.amt * 100)) + "% lifesteal";
        case "regen":     return "+" + string_format(_s.amt, 1, 1) + " HP/s regen";
        case "armor":     return "-" + string(round(_s.amt * 100)) + "% damage taken";
    }
    return "";
}
/// all of an item's attributes on one line (for messages / old callers)
function kd_gear_text(_it)
{
    if (!is_struct(_it)) return "No bonus";
    if (variable_struct_exists(_it, "stats"))
    {
        var _t = "";
        for (var k = 0; k < array_length(_it.stats); k++) _t += ((k > 0) ? ", " : "") + kd_gear_stat_text(_it.stats[k]);
        return _t;
    }
    return kd_gear_stat_text(_it);          // a single { stat, amt }
}
/// "Epic Oni mask"
function kd_gear_name(_it)
{
    var _d = kd_custom_data();
    return kd_gear_rarity()[_it.rarity].name + " " + _d.acc_names[_it.acc];
}

// ---------------------------------------------------------------- making items
/// a random item for a crate (random accessory, rarity, tint and attributes)
function kd_gear_roll_item(_min_rarity = 0)
{
    var _d = kd_custom_data(), _r = kd_gear_rarity();
    // rarity by weight
    var _tot = 0; for (var i = 0; i < array_length(_r); i++) _tot += _r[i].weight;
    var _pick = random(_tot), _rar = 0;
    for (var j = 0; j < array_length(_r); j++) { _pick -= _r[j].weight; if (_pick < 0) { _rar = j; break; } }
    _rar = max(_rar, _min_rarity);                     // (a sealed vault: at least Rare)
    var _m = _r[_rar].mult;
    // attributes: different ones, scaled by rarity
    var _pool = array_shuffle(["dmg", "hp", "speed", "crit", "lifesteal", "regen", "armor"]);
    var _stats = [];
    for (var k = 0; k < _r[_rar].stats; k++)
    {
        var _s = _pool[k], _a = 0;
        switch (_s)
        {
            case "dmg":       _a = random_range(0.08, 0.15) * _m; break;
            case "hp":        _a = round(random_range(15, 25) * _m); break;
            case "speed":     _a = random_range(0.05, 0.10) * _m; break;
            case "crit":      _a = random_range(0.05, 0.09) * _m; break;
            case "lifesteal": _a = random_range(0.03, 0.06) * _m; break;
            case "regen":     _a = random_range(0.6, 1.2) * _m; break;
            case "armor":     _a = random_range(0.05, 0.09) * _m; break;
        }
        array_push(_stats, { stat : _s, amt : _a });
    }
    return { acc : irandom_range(1, array_length(_d.acc_spr) - 1), tint : irandom(array_length(_d.acc_cols) - 1), rarity : _rar, stats : _stats };
}

/// the basic version of an accessory (picked in the character creator): Common, one attribute
function kd_gear_default_item(_acc, _tint)
{
    var _d = kd_custom_data();
    var _pw = (_acc < array_length(_d.acc_power) && _d.acc_power[_acc] != "") ? _d.acc_power[_acc] : "speed";
    var _amt = 0.2;
    switch (_pw)                                    // the basic version's strength for each attribute
    {
        case "dmg":       _amt = 0.30; break;
        case "speed":     _amt = 0.20; break;
        case "hp":        _amt = 30;   break;
        case "crit":      _amt = 0.10; break;
        case "armor":     _amt = 0.10; break;
        case "regen":     _amt = 1.0;  break;
        case "lifesteal": _amt = 0.06; break;
    }
    return { acc : _acc, tint : _tint, rarity : 0, stats : [{ stat : _pw, amt : _amt }] };
}
/// (character creator) what the basic version gives, for its POWER line
function kd_gear_current_for(_acc)
{
    if (_acc <= 0) return undefined;
    return kd_gear_default_item(_acc, 0);
}

// ---------------------------------------------------------------- wearing / dropping
/// show what you wear on your look: face slot = look.acc, head slot = look.acc2
function kd_gear_sync_look()
{
    if (!variable_global_exists("kd_look")) return;
    var _f = kd_equip_get("face"), _h = kd_equip_get("head");
    global.kd_look.acc      = is_struct(_f) ? _f.acc  : 0;
    global.kd_look.acc_col  = is_struct(_f) ? _f.tint : 0;
    global.kd_look.acc2     = is_struct(_h) ? _h.acc  : 0;
    global.kd_look.acc2_col = is_struct(_h) ? _h.tint : 0;
    // (web build: a player whose Create hasn't run yet is skipped - its own Create applies the look and skills)
    with (obj_player) if (variable_instance_exists(id, "hp_max")) { kd_apply_look(id, global.kd_look); kd_skills_apply(id); }
}

/// wear an item in its slot. Returns what you wore there before (or undefined).
function kd_gear_equip(_it)
{
    var _slot = kd_gear_slot(_it.acc);
    var _old  = kd_equip_get(_slot);
    kd_equip_set(_slot, _it);
    kd_gear_sync_look();
    kd_gear_save();
    return _old;
}

/// put an item on the ground at your feet (as a pickup you can take again)
function kd_gear_spawn(_it)
{
    var _p = instance_find(obj_player, 0);
    if (_p == noone || !is_struct(_it)) return;
    var _pk = instance_create_depth(_p.x + _p.facing * 14, _p.y - 6, _p.depth + 1, obj_acc_pickup);
    _pk.item = _it;
    _pk.no_pick = 45;              // don't pick it straight back up
}

/// take off a slot's item and drop it on the ground at your feet
function kd_gear_drop(_slot)
{
    var _it = kd_equip_get(_slot);
    if (!is_struct(_it)) return;
    kd_equip_set(_slot, 0);
    kd_gear_sync_look();
    kd_gear_save();
    kd_gear_spawn(_it);
    kd_toast("Dropped " + kd_gear_name(_it), c_white);
    kd_sfx(snd_holster);
}

// ---------------------------------------------------------------- BAG: gear you carry but don't wear (I = inventory)
#macro KD_BAG_SIZE 20
if (!variable_global_exists("kd_bag")) global.kd_bag = array_create(KD_BAG_SIZE, 0);

/// put an item in the first empty bag cell: returns the cell, or -1 when the bag is full
function kd_bag_add(_it)
{
    for (var i = 0; i < KD_BAG_SIZE; i++)
        if (!is_struct(global.kd_bag[i])) { global.kd_bag[i] = _it; kd_gear_save(); return i; }
    return -1;
}
function kd_bag_count()
{
    var _n = 0;
    for (var i = 0; i < KD_BAG_SIZE; i++) if (is_struct(global.kd_bag[i])) _n += 1;
    return _n;
}

/// is this a whole, usable item? (anything else from a save file is thrown away)
function kd_gear_valid(_it)
{
    if (!is_struct(_it)) return false;
    if (!variable_struct_exists(_it, "acc") || !variable_struct_exists(_it, "stats") || !variable_struct_exists(_it, "rarity") || !variable_struct_exists(_it, "tint")) return false;
    if (!is_array(_it.stats) || _it.acc <= 0 || _it.acc >= array_length(kd_custom_data().acc_spr)) return false;
    _it.rarity = clamp(_it.rarity, 0, 3);
    _it.tint   = clamp(_it.tint, 0, array_length(kd_custom_data().acc_cols) - 1);
    return true;
}

/// an item's accessory art, fitted into a _size box centred on (_cx, _cy), in its tint
function kd_gear_icon(_it, _cx, _cy, _size)
{
    var _d = kd_custom_data(), _spr = _d.acc_spr[_it.acc];
    var _bl = sprite_get_bbox_left(_spr), _br = sprite_get_bbox_right(_spr), _bt = sprite_get_bbox_top(_spr), _bb = sprite_get_bbox_bottom(_spr);
    var _s = _size / max(_br - _bl + 1, _bb - _bt + 1);
    if (_s >= 1) _s = floor(_s);
    draw_sprite_ext(_spr, 0, round(_cx - ((_bl + _br + 1) / 2 - sprite_get_xoffset(_spr)) * _s), round(_cy - ((_bt + _bb + 1) / 2 - sprite_get_yoffset(_spr)) * _s), _s, _s, 0, _d.acc_cols[_it.tint], 1);
}

/// (character creator, on confirm) the accessory you picked there: worn as its basic version, unless you
/// already wear that same accessory (a found Epic mask is not swapped for a plain one)
function kd_gear_from_creator(_acc, _tint)
{
    if (_acc <= 0) { kd_gear_sync_look(); return; }
    var _slot = kd_gear_slot(_acc);
    var _cur  = kd_equip_get(_slot);
    if (is_struct(_cur) && _cur.acc == _acc) { _cur.tint = _tint; kd_gear_sync_look(); kd_gear_save(); return; }
    kd_gear_equip(kd_gear_default_item(_acc, _tint));
}

// ---------------------------------------------------------------- every step: regen
function kd_gear_step()
{
    var _rg = kd_gear_bonus("regen");
    if (_rg > 0 && !global.ui_block) with (obj_player) if (hp > 0) hp = min(hp_max, hp + _rg / 60);
}

// ---------------------------------------------------------------- save / load (kept when you quit): worn gear + bag
function kd_gear_save()
{
    ini_open(KD_GEAR_FILE);
    ini_write_string("gear", "equip", json_stringify({ head : kd_equip_get("head"), face : kd_equip_get("face") }));
    ini_write_string("gear", "bag", json_stringify(global.kd_bag));
    ini_close();
}
function kd_gear_load()
{
    ini_open(KD_GEAR_FILE);
    var _s = ini_read_string("gear", "equip", "");
    var _b = ini_read_string("gear", "bag", "");
    ini_close();
    global.kd_bag = array_create(KD_BAG_SIZE, 0);
    if (_b != "")
    {
        try
        {
            var _arr = json_parse(_b);
            if (is_array(_arr)) for (var i = 0; i < min(KD_BAG_SIZE, array_length(_arr)); i++) if (kd_gear_valid(_arr[i])) global.kd_bag[i] = _arr[i];
        }
        catch (_err) { global.kd_bag = array_create(KD_BAG_SIZE, 0); }
    }
    if (_s == "")
    {
        // first time: the accessory your starting look has becomes your first gear
        if (variable_global_exists("kd_look") && variable_struct_exists(global.kd_look, "acc") && global.kd_look.acc > 0)
            kd_gear_from_creator(global.kd_look.acc, variable_struct_exists(global.kd_look, "acc_col") ? global.kd_look.acc_col : 0);
        return;
    }
    global.kd_equip = { head : 0, face : 0 };
    try
    {
        var _e = json_parse(_s);
        if (is_struct(_e))
        {
            var _slots = ["head", "face"];
            for (var s = 0; s < 2; s++)
            {
                if (!variable_struct_exists(_e, _slots[s])) continue;
                var _it = variable_struct_get(_e, _slots[s]);
                if (kd_gear_valid(_it)) kd_equip_set(_slots[s], _it);      // a broken save = that slot is empty
            }
        }
    }
    catch (_err) { global.kd_equip = { head : 0, face : 0 }; }
    kd_gear_sync_look();
}

// ---------------------------------------------------------------- HUD: your gear cards (+ DROP buttons)
/// a card per worn item, right edge at _x, stacked down from _y: icon in its tint, rarity-coloured name, its attributes, DROP
function kd_hud_gear(_x, _y, _mx, _my)
{
    global.kd_gear_btns = [];
    var _slots = ["head", "face"], _d = kd_custom_data();
    for (var s = 0; s < 2; s++)
    {
        var _it = kd_equip_get(_slots[s]);
        if (!is_struct(_it)) continue;
        var _rc = kd_gear_rarity()[_it.rarity].col;
        var _n = array_length(_it.stats);
        var _w = 214, _h = 32 + _n * 15;
        var _cx = _x - _w;
        kd_hud_frame(_cx, _y, _cx + _w, _y + _h, _rc);
        // the accessory, fitted into a slot, in its tint
        kd_hud_frame(_cx + 6, _y + 7, _cx + 38, _y + 39, -1, 1);
        var _spr = _d.acc_spr[_it.acc];
        var _bl = sprite_get_bbox_left(_spr), _br = sprite_get_bbox_right(_spr), _bt = sprite_get_bbox_top(_spr), _bb = sprite_get_bbox_bottom(_spr);
        var _s2 = min(1.5, 26 / max(_br - _bl + 1, _bb - _bt + 1));
        draw_sprite_ext(_spr, 0, round(_cx + 22 - ((_bl + _br + 1) / 2 - sprite_get_xoffset(_spr)) * _s2), round(_y + 23 - ((_bt + _bb + 1) / 2 - sprite_get_yoffset(_spr)) * _s2), _s2, _s2, 0, _d.acc_cols[_it.tint], 1);
        draw_set_font(KD_FONT_TEXT);
        draw_set_halign(fa_left);
        draw_set_valign(fa_top);
        draw_set_colour(_rc);
        draw_text_transformed(_cx + 46, _y + 7, kd_gear_name(_it), kd_ts(0.62), kd_ts(0.62), 0);
        for (var k = 0; k < _n; k++)                                   // each attribute in its own colour (kd_stat_colour)
        {
            draw_set_colour(c_black);
            draw_text_transformed(_cx + 47, _y + 24 + k * 15, kd_gear_stat_text(_it.stats[k]), kd_ts(0.6), kd_ts(0.6), 0);
            draw_set_colour(kd_stat_colour(_it.stats[k].stat));
            draw_text_transformed(_cx + 46, _y + 23 + k * 15, kd_gear_stat_text(_it.stats[k]), kd_ts(0.6), kd_ts(0.6), 0);
        }
        // DROP button
        var _bx1 = _cx + _w - 44, _by1 = _y + _h - 20, _bx2 = _cx + _w - 6, _by2 = _y + _h - 5;
        var _hov = point_in_rectangle(_mx, _my, _bx1, _by1, _bx2, _by2);
        draw_set_colour(_hov ? make_colour_rgb(230, 70, 80) : make_colour_rgb(90, 40, 48));
        draw_rectangle(_bx1, _by1, _bx2, _by2, false);
        draw_set_colour(c_white);
        draw_set_halign(fa_center);
        draw_text_transformed((_bx1 + _bx2) / 2, _by1 + 2, "DROP", kd_ts(0.5), kd_ts(0.5), 0);
        draw_set_halign(fa_left);
        array_push(global.kd_gear_btns, [_bx1, _by1, _bx2, _by2, _slots[s]]);
        _y += _h + 6;
    }
    draw_set_colour(c_white);
}
