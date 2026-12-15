/// scr_kd_gmap - the MAP in generated rooms, in the inventory's look (scr_kd_inv): slate glass, grey frame, a teal
/// glow line, white title. The room is drawn simply (grey blocks, thin one-way lines) and every piece of LOOT shows
/// as a small white card with its icon, and a diamond above it in its rarity colour (like a dungeon map).
/// On a FLOOR (scr_kd_gen) the corner map shows the floor's rooms (kd_gmap_floor); the big map (M) shows them along
/// the top, and this room with its loot underneath.
///
/// kd_minimap_draw() calls kd_gmap_draw() in generated rooms (same arguments, returns the window's top edge).

/// a sprite fitted into a _size box centred on (_cx, _cy) (by its visible pixels; whole-number scale when it can)
function kd_gmap_spr(_spr, _img, _cx, _cy, _size, _col = c_white)
{
    var _bl = sprite_get_bbox_left(_spr), _br = sprite_get_bbox_right(_spr), _bt = sprite_get_bbox_top(_spr), _bb = sprite_get_bbox_bottom(_spr);
    var _s = _size / max(_br - _bl + 1, _bb - _bt + 1);
    if (_s >= 1) _s = floor(_s);
    draw_sprite_ext(_spr, _img, round(_cx - ((_bl + _br + 1) / 2 - sprite_get_xoffset(_spr)) * _s), round(_cy - ((_bt + _bb + 1) / 2 - sprite_get_yoffset(_spr)) * _s), _s, _s, 0, _col, 1);
}

/// a small rarity diamond (the marker above a loot card)
function kd_gmap_diamond(_cx, _cy, _r, _col)
{
    draw_set_colour(KD_INV_INK);
    draw_triangle(_cx, _cy - _r - 1, _cx - _r - 1, _cy, _cx + _r + 1, _cy, false);
    draw_triangle(_cx, _cy + _r + 1, _cx - _r - 1, _cy, _cx + _r + 1, _cy, false);
    draw_set_colour(_col);
    draw_triangle(_cx, _cy - _r, _cx - _r, _cy, _cx + _r, _cy, false);
    draw_triangle(_cx, _cy + _r, _cx - _r, _cy, _cx + _r, _cy, false);
}

/// the loot card: a light rounded tile with the icon inside (kind: 0 gear, 1 weapon, 2 buff, 3 item, 4 key,
/// 5 vault, 6 portal, 7 heart), and a rarity diamond above (_rc = -1: none)
function kd_gmap_card(_cx, _cy, _s, _kind, _a, _b, _rc)
{
    var _h = _s / 2;
    draw_set_colour(KD_INV_INK);                                         // dark rim, then the light tile
    draw_roundrect_ext(_cx - _h - 1, _cy - _h - 1, _cx + _h + 1, _cy + _h + 1, 5, 5, false);
    draw_set_colour(make_colour_rgb(206, 210, 220));
    draw_roundrect_ext(_cx - _h, _cy - _h, _cx + _h, _cy + _h, 4, 4, false);
    draw_set_colour(make_colour_rgb(150, 156, 172));
    draw_roundrect_ext(_cx - _h, _cy - _h, _cx + _h, _cy + _h, 4, 4, true);
    var _is = _s - 4;
    switch (_kind)
    {
        case 0: kd_gear_icon(_a, _cx, _cy, _is); break;
        case 1: kd_gmap_spr(_a, 0, _cx, _cy, _is); break;
        case 2: kd_gmap_spr(spr_buff_icons, _a, _cx, _cy, _is); break;
        case 3: kd_gmap_spr(_a, _b, _cx, _cy, _is); break;
        case 4: kd_key_icon(_cx, _cy, max(0.5, _is / 18), KD_DLG_YELLOW); break;
        case 5: kd_gmap_spr(spr_door, 0, _cx, _cy, _is); break;
        case 6: kd_gmap_spr(spr_portal, floor(current_time / 90) mod sprite_get_number(spr_portal), _cx, _cy, _is); break;
        case 7: kd_gmap_spr(spr_skill_icons, 1, _cx, _cy, _is); break;
    }
    if (_rc != -1) kd_gmap_diamond(_cx, _cy - _h - max(4, _s * 0.28), max(2, _s * 0.16), _rc);
}

/// what's in a floor room, for the icons on its map square: [kind, a] in order of interest -
/// "crate" (a chest to break), "gear" (a = the item), "key", "pet" (a = kind), "buff" (a = bid), "item" (a = type).
/// The room you're in: what's there now. Rooms you've been in: what was left when you walked out. Others: unknown.
function kd_gmap_room_loot(_i)
{
    var _f = global.kd_floor, _nd = _f.nodes[_i], _out = [];
    if (_i == _f.cur)
    {
        var _best = undefined;
        with (obj_acc_pickup) if (!is_struct(_best) || item.rarity > _best.rarity) _best = item;
        if (instance_number(obj_crate) > 0)
        {
            var _cn = 0;
            with (obj_crate) if (!broken) _cn += 1;
            if (_cn > 0) array_push(_out, ["crate", _cn]);
        }
        if (is_struct(_best)) array_push(_out, ["gear", _best]);
        if (instance_exists(obj_key_pickup)) array_push(_out, ["key", 0]);
        with (obj_pet) if (wild) { array_push(_out, ["pet", kind]); break; }
        if (instance_exists(obj_buff_pickup)) array_push(_out, ["buff", instance_find(obj_buff_pickup, 0).bid]);
        if (instance_exists(obj_item)) array_push(_out, ["item", instance_find(obj_item, 0).type]);
        return _out;
    }
    if (!_nd.visited || !is_struct(_nd.saved)) return _out;
    var _s = _nd.saved;
    if (array_length(_s.crates) > 0) array_push(_out, ["crate", array_length(_s.crates)]);
    var _best = undefined;
    for (var k = 0; k < array_length(_s.gear); k++) if (!is_struct(_best) || _s.gear[k][2].rarity > _best.rarity) _best = _s.gear[k][2];
    if (is_struct(_best)) array_push(_out, ["gear", _best]);
    if (array_length(_s.keys) > 0) array_push(_out, ["key", 0]);
    if (variable_struct_exists(_s, "pets") && array_length(_s.pets) > 0) array_push(_out, ["pet", _s.pets[0]]);
    if (array_length(_s.buffs) > 0) array_push(_out, ["buff", _s.buffs[0][2]]);
    if (array_length(_s.items) > 0) array_push(_out, ["item", _s.items[0][2]]);
    return _out;
}

/// one loot icon on a map square, fitted in a _sz box (with a rarity dot for gear)
function kd_gmap_loot_icon(_e, _cx, _cy, _sz, _col)
{
    switch (_e[0])
    {
        case "crate": kd_gmap_spr(spr_crate, 0, _cx, _cy, _sz, _col); break;
        case "gear":
            kd_gear_icon(_e[1], _cx, _cy, _sz);
            var _rr = kd_gear_rarity();
            draw_set_colour(_rr[clamp(_e[1].rarity, 0, 3)].col);
            draw_circle(_cx + _sz * 0.45, _cy - _sz * 0.45, max(1.5, _sz * 0.12), false);
            break;
        case "key":  kd_key_icon(_cx, _cy, max(0.4, _sz / 18), KD_DLG_YELLOW); break;
        case "pet":
            if (_e[1] == "pet") kd_gmap_spr(spr_run_items, 9, _cx, _cy, _sz, _col);
            else
            {
                var _fr = 0;
                switch (_e[1]) { case "shieldbot": _fr = 2; break; case "rocketbot": _fr = 4; break; case "coinbot": _fr = 6; break; }
                kd_gmap_spr(spr_robot_pets, _fr, _cx, _cy, _sz, _col);
            }
            break;
        case "buff": kd_gmap_spr(spr_buff_icons, _e[1], _cx, _cy, _sz, _col); break;
        case "item":
            var _ispr = (_e[1] == "grenade") ? spr_item_grenade : ((_e[1] == "health") ? spr_item_health : spr_item);
            kd_gmap_spr(_ispr, (_ispr == spr_item) ? kd_item_frame(_e[1]) : 0, _cx, _cy, _sz, _col);
            break;
    }
}

/// the FLOOR: every room is a rectangle on the grid, joined by short corridors where there's a door.
/// You only see rooms you've been in and the ones right next to them. The room you're in is the bright one;
/// rooms you've been in are grey (a pink dot = robots still to destroy), the ones you haven't, dark outlines.
/// The exit (portal) and the treasure room are taller cards with a diamond on top, like the loot.
/// Fitted into the box (_bx1, _by1)-(_bx2, _by2).
function kd_gmap_floor(_bx1, _by1, _bx2, _by2, _big)
{
    var _f = global.kd_floor;
    if (!is_struct(_f)) return;
    var _nodes = _f.nodes, _n = array_length(_nodes);
    // what you can see: visited rooms + their neighbours
    var _seen = array_create(_n, false);
    for (var i = 0; i < _n; i++) if (_nodes[i].visited)
    {
        _seen[i] = true;
        for (var k = 0; k < array_length(_nodes[i].links); k++) _seen[_nodes[i].links[k].to] = true;
    }
    // grid extent (all rooms, so the map doesn't jump around as you explore)
    var _minx = 0, _maxx = 0, _miny = 0, _maxy = 0;
    for (var i = 0; i < _n; i++) { _minx = min(_minx, _nodes[i].gx); _maxx = max(_maxx, _nodes[i].gx); _miny = min(_miny, _nodes[i].gy); _maxy = max(_maxy, _nodes[i].gy); }
    var _cols = _maxx - _minx + 1, _rows = _maxy - _miny + 1;
    var _step = min((_bx2 - _bx1) / _cols, (_by2 - _by1) / (_rows + 0.4));       // one grid step (room + corridor)
    var _s = floor(_step * 0.72);                                                  // a room's size
    var _ox = (_bx1 + _bx2) / 2 - _cols * _step / 2 + _step / 2;
    var _oy = (_by1 + _by2) / 2 - _rows * _step / 2 + _step / 2 + _step * 0.12;
    // corridors first (under the rooms)
    var _cw = max(1, round(_s * 0.08));
    draw_set_colour(make_colour_rgb(96, 102, 122));
    for (var i = 0; i < _n; i++)
    {
        if (!_seen[i]) continue;
        for (var k = 0; k < array_length(_nodes[i].links); k++)
        {
            var _j = _nodes[i].links[k].to;
            if (_j < i || !_seen[_j] || !(_nodes[i].visited || _nodes[_j].visited)) continue;
            var _ax = _ox + (_nodes[i].gx - _minx) * _step, _ay = _oy + (_nodes[i].gy - _miny) * _step;
            var _bx = _ox + (_nodes[_j].gx - _minx) * _step, _by = _oy + (_nodes[_j].gy - _miny) * _step;
            draw_rectangle(min(_ax, _bx) - _cw, min(_ay, _by) - _cw, max(_ax, _bx) + _cw, max(_ay, _by) + _cw, false);
        }
    }
    var _rar = kd_gear_rarity();
    for (var i = 0; i < _n; i++)
    {
        if (!_seen[i]) continue;
        var _nd = _nodes[i];
        var _cx = _ox + (_nd.gx - _minx) * _step, _cy = _oy + (_nd.gy - _miny) * _step;
        var _special = (_nd.kind == "exit" || _nd.kind == "vault");
        var _hw = _s / 2, _hh = _special ? _s * 0.75 : _s / 2;              // special rooms: a taller card
        var _x1 = _cx - _hw, _y1 = _cy - _hh, _x2 = _cx + _hw, _y2 = _cy + _hh;
        var _cur = (i == _f.cur);
        if (_cur)
        {
            kd_glow_rect(_x1, _y1, _x2, _y2, KD_INV_GREEN, 0.9 + 0.2 * sin(current_time / 300));
            draw_set_colour(make_colour_rgb(222, 226, 234));                   // the room you're in: bright
        }
        else if (_nd.visited) draw_set_colour(make_colour_rgb(58, 62, 78));
        else draw_set_colour(KD_INV_INK);
        if (_special) draw_roundrect_ext(_x1, _y1, _x2, _y2, max(3, _s * 0.25), max(3, _s * 0.25), false);
        else draw_rectangle(_x1, _y1, _x2, _y2, false);
        draw_set_colour(_cur ? KD_INV_TITLE : (_nd.visited ? make_colour_rgb(110, 116, 138) : make_colour_rgb(70, 76, 94)));
        if (_special) draw_roundrect_ext(_x1, _y1, _x2, _y2, max(3, _s * 0.25), max(3, _s * 0.25), true);
        else draw_rectangle(_x1, _y1, _x2, _y2, true);
        // robots still to destroy in a room you've been in: a small pink dot
        if (_nd.visited && !_nd.cleared && !_cur)
        {
            draw_set_colour(KD_INV_YEL);
            draw_circle(_x2 - max(2, _s * 0.18), _y1 + max(2, _s * 0.18), max(1.5, _s * 0.09), false);
        }
        // icons: the portal in the exit room, a chest-ish vault door in the treasure room (when you know it's there)
        if (_special && _s >= 14)
        {
            var _isz = _s * 0.62;
            if (_nd.kind == "exit") kd_gmap_spr(spr_portal, floor(current_time / 90) mod sprite_get_number(spr_portal), _cx, _cy, _isz, _cur ? c_white : make_colour_rgb(170, 176, 196));
            else kd_gmap_spr(spr_door, 0, _cx, _cy, _isz, _cur ? c_white : make_colour_rgb(170, 176, 196));
        }
        // what's inside (rooms you've seen inside): up to 2 icons, "+n" for more. Bright room -> darker frame behind them.
        if (!_special && _s >= 14)
        {
            var _loot = kd_gmap_room_loot(i);
            var _ln = array_length(_loot);
            if (_ln > 0)
            {
                var _tint = (_cur || _big) ? c_white : make_colour_rgb(200, 204, 216);
                var _show = min(2, _ln);
                var _isz = (_show == 1) ? _s * 0.56 : _s * 0.38;
                for (var q = 0; q < _show; q++)
                {
                    var _ix = (_show == 1) ? _cx : _cx + (q - 0.5) * _s * 0.44;
                    kd_gmap_loot_icon(_loot[q], _ix, _cy, _isz, _tint);
                }
                if (_ln > 2)
                {
                    draw_set_font(KD_FONT_TEXT);
                    draw_set_halign(fa_right); draw_set_valign(fa_bottom);
                    draw_set_colour(_cur ? KD_INV_INK : KD_INV_TITLE);
                    draw_text_transformed(_x2 - 2, _y2 + 1, "+" + string(_ln - 2), max(0.35, _s / 90), max(0.35, _s / 90), 0);
                    draw_set_halign(fa_left); draw_set_valign(fa_top);
                }
            }
        }
        // the diamond on top: grey exit (teal when the portal is open), blue treasure
        if (_special)
        {
            var _dc = (_nd.kind == "exit") ? (kd_floor_all_cleared() ? KD_INV_GREEN : make_colour_rgb(150, 156, 172)) : _rar[1].col;
            kd_gmap_diamond(_cx, _y1 - max(4, _s * 0.22), max(2, _s * 0.14), _dc);
        }
        // the start room: a small "S" (big map)
        if (_big && _nd.kind == "start" && !_cur)
        {
            draw_set_halign(fa_center); draw_set_valign(fa_middle);
            draw_set_colour(KD_INV_FAINT);
            draw_text_transformed(_cx, _cy + 1, "S", kd_ts(0.6), kd_ts(0.6), 0);
            draw_set_halign(fa_left); draw_set_valign(fa_top);
        }
    }
}

/// _title: a hand-made room in Multiplayer uses this map too (scr_kd_net), titled with the room's name
function kd_gmap_draw(_x2, _y2, _maxw, _maxh, _big, _title = "")
{
    // the corner map on a floor: just the floor's rooms (like a cave map), in the inventory style
    if (!_big && _title == "" && is_struct(global.kd_floor))
    {
        var _fx1 = _x2 - _maxw, _fy1 = _y2 - _maxh;
        draw_set_font(KD_FONT_TEXT);
        var _hh = kd_touch_on() ? max(26, string_height("A") * kd_ts(0.62) + 12) : 26;   // header: as tall as its text
        var _wx1 = _fx1 - 8, _wy1 = _fy1 - _hh, _wx2 = _x2 + 8, _wy2 = _y2 + 8;
        draw_set_alpha(0.9);
        draw_set_colour(KD_INV_PANEL);
        draw_rectangle(_wx1, _wy1, _wx2, _wy2, false);
        draw_set_alpha(1);
        kd_glow_rect(_wx1, _wy1, _wx2, _wy2, KD_INV_GREEN, 0.3);
        draw_set_colour(make_colour_rgb(150, 158, 178));
        draw_rectangle(_wx1, _wy1, _wx2, _wy2, true);
        draw_set_font(KD_FONT_TEXT);
        var _hs = kd_ts(0.62);
        kd_glow_text(_wx1 + 10, _wy1 + 6, "FLOOR " + string(global.kd_gen_rooms), KD_INV_TITLE, _hs, 0.6, KD_INV_GREEN);
        draw_set_halign(fa_right);
        var _lf = kd_floor_left();
        draw_set_colour(_lf == 0 ? KD_INV_GREEN : KD_INV_DIM);
        // (phones: no "M" key hint, and the text shrinks to fit beside FLOOR n instead of running into it)
        var _ft = (_lf == 0) ? "portal open" : string(_lf) + " to clear";
        if (!kd_touch_on()) _ft += "   M";
        var _fs = kd_fit_scale(_ft, kd_ts(0.55), (_wx2 - _wx1) - 28 - string_width("FLOOR " + string(global.kd_gen_rooms)) * _hs);
        draw_text_transformed(_wx2 - 10, _wy1 + 7, _ft, _fs, _fs, 0);
        draw_set_halign(fa_left);
        kd_glow_line(_wx1 + 8, _wy1 + _hh - 6, _wx2 - 8, KD_INV_GREEN);
        kd_gmap_floor(_fx1, _fy1 + 4, _x2, _y2, false);
        draw_set_colour(c_white);
        return _wy1;
    }
    var _sc = min(_maxw / room_width, _maxh / room_height);
    var _w = room_width * _sc, _h = room_height * _sc;
    var _pad = _big ? 16 : 8;
    draw_set_font(KD_FONT_TEXT);
    var _head = _big ? ((_title == "" && is_struct(global.kd_floor)) ? 150 : 40) : (kd_touch_on() ? max(26, string_height("A") * 0.62 + 12) : 26);    // title (+ the floor's rooms on the big map)
    var _foot = _big ? 30 : 0;                                            // legend
    var _x1 = _x2 - _w, _y1 = _y2 - _h;
    if (_big)
    {
        _x1 = 640 - _w / 2; _x2 = _x1 + _w;
        _y1 = 360 - _h / 2 + (_head - _foot) / 2; _y2 = _y1 + _h;
        draw_set_alpha(0.5);
        draw_set_colour(c_black);
        draw_rectangle(0, 0, 1280, 720, false);
    }
    var _wx1 = _x1 - _pad, _wy1 = _y1 - _pad - _head, _wx2 = _x2 + _pad, _wy2 = _y2 + _pad + _foot;

    // ---------- the window (inventory style) ----------
    draw_set_alpha(0.9);
    draw_set_colour(KD_INV_PANEL);
    draw_rectangle(_wx1, _wy1, _wx2, _wy2, false);
    draw_set_alpha(1);
    kd_glow_rect(_wx1, _wy1, _wx2, _wy2, KD_INV_GREEN, 0.3);
    draw_set_colour(make_colour_rgb(150, 158, 178));
    draw_rectangle(_wx1, _wy1, _wx2, _wy2, true);
    var _ts = _big ? 0.85 : 0.62;
    draw_set_font(KD_FONT_TEXT);
    draw_set_colour(KD_INV_TITLE);
    var _mnd = (_title == "") ? kd_floor_node() : undefined;
    kd_glow_text(_wx1 + 10, _wy1 + 6, (_title != "") ? _title : (is_struct(_mnd) ? "FLOOR " + string(global.kd_gen_rooms) + "  -  ROOM " + string(_mnd.num) + " / " + string(array_length(global.kd_floor.nodes)) : "ROOM " + string(global.kd_gen_rooms)), KD_INV_TITLE, _ts, 0.6, KD_INV_GREEN);
    draw_set_halign(fa_right);
    draw_set_colour(KD_INV_FAINT);
    draw_text_transformed(_wx2 - 10, _wy1 + 7, _big ? "M = close" : "M", _ts * 0.85, _ts * 0.85, 0);
    draw_set_halign(fa_left);
    kd_glow_line(_wx1 + 8, _wy1 + (_big ? 30 : _head - 6), _wx2 - 8, KD_INV_GREEN);
    if (_big && _title == "" && is_struct(global.kd_floor)) kd_gmap_floor(_wx1 + 16, _wy1 + 38, _wx2 - 16, _wy1 + _head - 6, true);

    // ---------- the room: walls / floors as flat grey blocks, one-way platforms as thin lines ----------
    draw_set_colour(KD_INV_INK);
    draw_rectangle(_x1, _y1, _x2, _y2, false);
    with (obj_solid)
    {
        var _l = _x1 + bbox_left * _sc, _t = _y1 + bbox_top * _sc;
        var _r = _x1 + (bbox_right + 1) * _sc, _b = _y1 + (bbox_bottom + 1) * _sc;
        _l = max(_l, _x1); _t = max(_t, _y1); _r = min(_r, _x2); _b = min(_b, _y2);     // (walls past the room's edge: keep them inside the map)
        if (_r <= _l || _b < _t) continue;
        if (object_index == obj_oneway)
        {
            draw_set_colour(make_colour_rgb(120, 128, 150));
            draw_rectangle(_l, _t, _r, _t + max(1, 3 * _sc), false);
            continue;
        }
        draw_set_colour(make_colour_rgb(52, 56, 70));
        draw_rectangle(_l, _t, _r, _b, false);
        draw_set_colour(make_colour_rgb(84, 90, 110));                     // a lighter top edge = the walkable side
        draw_rectangle(_l, _t, _r, _t, false);
    }
    draw_set_colour(KD_INV_LINE);
    draw_rectangle(_x1, _y1, _x2, _y2, true);

    // ---------- people + robots (dots) ----------
    var _dot = _big ? 3 : 1.5;
    draw_set_colour(KD_INV_YEL);
    with (obj_enemy) if (hp > 0) draw_circle(_x1 + x * _sc, _y1 + (y - 10) * _sc, _dot, false);
    draw_set_colour(KD_INV_GREEN);
    with (obj_room_npc) draw_circle(_x1 + x * _sc, _y1 + (y - 12) * _sc, _dot + 0.5, false);
    kd_net_map_dots(_x1, _y1, _sc, _dot);      // the other online players (scr_kd_net)

    // ---------- LOOT: a card each (bigger on the big map), rarity diamond on top ----------
    var _cs = _big ? 26 : 12;
    var _rar = kd_gear_rarity();
    with (obj_portal) kd_gmap_card(_x1 + x * _sc, _y1 + (y - 20) * _sc, _cs, 6, 0, 0, open ? KD_INV_GREEN : -1);
    with (obj_key_door) if (!opening) kd_gmap_card(_x1 + (x + image_xscale / 2) * _sc, _y1 + (y + image_yscale / 2) * _sc, _cs, 5, 0, 0, KD_INV_YEL);
    with (obj_acc_pickup) kd_gmap_card(_x1 + x * _sc, _y1 + (y - 8) * _sc, _cs, 0, item, 0, _rar[clamp(item.rarity, 0, 3)].col);
    with (obj_gun) if (!equipped) kd_gmap_card(_x1 + x * _sc, _y1 + (y - 8) * _sc, _cs, 1, sprite_index, 0, _rar[clamp(kd_weapon_rarity(weapon_key), 0, 3)].col);
    with (obj_buff_pickup) kd_gmap_card(_x1 + x * _sc, _y1 + (y - 8) * _sc, _cs, 2, bid, 0, -1);
    with (obj_item)
    {
        var _ispr = (type == "grenade") ? spr_item_grenade : ((type == "health") ? spr_item_health : spr_item);
        kd_gmap_card(_x1 + x * _sc, _y1 + (y - 8) * _sc, _cs, 3, _ispr, (_ispr == spr_item) ? kd_item_frame(type) : 0, -1);
    }
    with (obj_key_pickup) kd_gmap_card(_x1 + x * _sc, _y1 + y * _sc, _cs, 4, 0, 0, KD_DLG_YELLOW);
    with (obj_pickup) if (type != "coin") kd_gmap_card(_x1 + x * _sc, _y1 + (y - 6) * _sc, _cs * 0.8, 7, 0, 0, -1);

    // ---------- you: a teal arrow with a soft glow ----------
    with (obj_player)
    {
        var _px = _x1 + x * _sc, _py = _y1 + (y - 12) * _sc;
        var _as = _big ? 7 : 4;
        kd_glow_dot(_px, _py, _as * 3, KD_INV_GREEN, 0.25);
        draw_set_colour(KD_INV_TITLE);
        draw_triangle(_px + facing * _as, _py, _px - facing * _as * 0.6, _py - _as * 0.8, _px - facing * _as * 0.6, _py + _as * 0.8, false);
    }

    // ---------- legend (big map) ----------
    if (_big)
    {
        var _ly = _y2 + _pad + 8, _lx = _x1;
        var _leg = [[_rar[0].col, "Common"], [_rar[1].col, "Rare"], [_rar[2].col, "Epic"], [_rar[3].col, "Legendary"], [KD_INV_YEL, "Vault"], [KD_DLG_YELLOW, "Key"], [KD_INV_GREEN, "Portal open"]];
        for (var i = 0; i < array_length(_leg); i++)
        {
            kd_gmap_diamond(_lx + 5, _ly + 7, 4, _leg[i][0]);
            draw_set_colour(KD_INV_DIM);
            draw_text_transformed(_lx + 14, _ly, _leg[i][1], kd_ts(0.68), kd_ts(0.68), 0);
            _lx += 24 + string_width(_leg[i][1]) * 0.68;
        }
        draw_set_halign(fa_right);
        draw_set_colour(KD_INV_YEL);
        draw_text_transformed(_x2, _ly, "o robots", kd_ts(0.68), kd_ts(0.68), 0);
        draw_set_halign(fa_left);
    }
    draw_set_colour(c_white);
    draw_set_alpha(1);
    return _wy1;
}
