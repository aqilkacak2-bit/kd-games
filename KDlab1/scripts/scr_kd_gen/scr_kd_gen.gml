/// scr_kd_gen - generated rooms come in different SHAPES
///   "wide"   1280 x 448   a long horizontal room (open hall or stacked levels)
///   "normal" 1024 x 448
///   "tall"   640 x 768    a vertical tower: stacked levels you climb through openings
/// GameMaker can only resize a room that is NOT the current one, so there are two generator rooms
/// (rm_gen_test and rm_gen_b): the next room is always the other one, resized first, then entered.
/// obj_room_gen builds whatever room it finds itself in (global.kd_gen_shape says which shape).

#macro KD_GEN_WIDE_CHANCE  40     // % of rooms that are wide
#macro KD_GEN_TALL_CHANCE  35     // % of rooms that are tall (the rest are normal)

if (!variable_global_exists("kd_gen_shape")) global.kd_gen_shape = "normal";

/// true in either generator room
function kd_gen_room() { return room == rm_gen_test || room == rm_gen_b; }

// ---------- ROOM TRANSITIONS: the screen fades to black, the next room is built, it fades back in, and
//            "ROOM 3" fades in and out in the middle of the screen (obj_game: Step -> kd_fade_step, Draw GUI End -> kd_fade_draw)
#macro KD_FADE_OUT    18      // steps to fade to black before leaving
#macro KD_FADE_IN     32      // steps to fade back in after arriving
#macro KD_TITLE_LIFE  170     // steps the room title shows (fades in, holds, fades out)
global.kd_fade    = 0;        // 0 = clear .. 1 = black
global.kd_fade_go = -1;       // -1 = staying; otherwise the floor room (index) we are fading out to
global.kd_title_t = -1;       // the room title's clock (-1 = not showing)

// ---------- FLOORS: a floor is a CAVE of connected rooms on a grid (global.kd_floor). Doors (obj_room_door) lead to the
//            rooms next to it; you pick which way to go. Each room's doors stay LOCKED until its robots are destroyed.
//            Clear EVERY room and the PORTAL (in the exit room, the furthest from the start) opens to the next floor.
//            A room is built from its own seed, so it looks the same when you come back; cleared stays cleared and
//            the loot you left there is still there (kd_floor_save_room / kd_floor_restore_room).
#macro KD_FLOOR_MIN 6         // rooms on the first floor (one more per floor, up to KD_FLOOR_MAX)
#macro KD_FLOOR_MAX 10
#macro KD_FLOOR_W   9         // the rooms reach this far left / right of the start ...
#macro KD_FLOOR_H   0         // ... and this far up / down (0 = one long row: only LEFT / RIGHT doors)
#macro KD_FLOOR_LOOP 25       // % chance two rooms next to each other also get a door between them (loops)
if (!variable_global_exists("kd_gen_rooms")) global.kd_gen_rooms = 1;
global.kd_floor      = undefined;
global.kd_arrive_dir = "";    // the door you come in through ("west" ... ), "" = the room's start spot

function kd_dir_dx(_d) { return (_d == "east") ? 1 : ((_d == "west") ? -1 : 0); }
function kd_dir_dy(_d) { return (_d == "south") ? 1 : ((_d == "north") ? -1 : 0); }
function kd_dir_back(_d) { switch (_d) { case "east": return "west"; case "west": return "east"; case "north": return "south"; } return "north"; }

/// a new floor: rooms grown out from the start on a small grid, the exit at the far end, one treasure (vault) room
function kd_floor_new()
{
    var _n = clamp(KD_FLOOR_MIN + global.kd_gen_rooms - 1, KD_FLOOR_MIN, KD_FLOOR_MAX);
    var _nodes = [], _at = {};
    var _mk = function(_gx, _gy) { return { gx : _gx, gy : _gy, links : [], shape : "normal", seed : irandom(999999), kind : "room",
                                            visited : false, cleared : false, num : 0, saved : undefined, floor_key : false }; };
    array_push(_nodes, _mk(0, 0));
    _at[$ "0,0"] = 0;
    var _dirs = ["east", "west"];                                          // rooms only connect left / right (a long cave)
    var _guard = 0;
    while (array_length(_nodes) < _n && _guard < 2000)
    {
        _guard += 1;
        var _from = irandom(array_length(_nodes) - 1);
        var _d = _dirs[irandom(array_length(_dirs) - 1)];
        var _gx = _nodes[_from].gx + kd_dir_dx(_d), _gy = _nodes[_from].gy + kd_dir_dy(_d);
        if (abs(_gx) > KD_FLOOR_W || abs(_gy) > KD_FLOOR_H) continue;
        var _key = string(_gx) + "," + string(_gy);
        if (variable_struct_exists(_at, _key)) continue;
        if (array_length(_nodes[_from].links) >= 3) continue;                  // no room with 4 doors
        var _i = array_length(_nodes);
        array_push(_nodes, _mk(_gx, _gy));
        _at[$ _key] = _i;
        array_push(_nodes[_from].links, { to : _i, dir : _d });
        array_push(_nodes[_i].links, { to : _from, dir : kd_dir_back(_d) });
    }
    // a few extra doors between neighbours (so it isn't just one path)
    for (var i = 0; i < array_length(_nodes); i++)
    {
        var _dd = ["east", "south"];
        for (var k = 0; k < 2; k++)
        {
            var _key2 = string(_nodes[i].gx + kd_dir_dx(_dd[k])) + "," + string(_nodes[i].gy + kd_dir_dy(_dd[k]));
            if (!variable_struct_exists(_at, _key2)) continue;
            var _j = _at[$ _key2], _has = false;
            for (var q = 0; q < array_length(_nodes[i].links); q++) if (_nodes[i].links[q].to == _j) _has = true;
            if (_has || irandom(99) >= KD_FLOOR_LOOP || array_length(_nodes[i].links) >= 3 || array_length(_nodes[_j].links) >= 3) continue;
            array_push(_nodes[i].links, { to : _j, dir : _dd[k] });
            array_push(_nodes[_j].links, { to : i, dir : kd_dir_back(_dd[k]) });
        }
    }
    // distances from the start: the furthest room is the EXIT (the portal), a far-ish other one the TREASURE vault
    var _dist = array_create(array_length(_nodes), -1);
    _dist[0] = 0;
    var _q = [0];
    while (array_length(_q) > 0)
    {
        var _c = _q[0]; array_delete(_q, 0, 1);
        for (var k = 0; k < array_length(_nodes[_c].links); k++)
        {
            var _t = _nodes[_c].links[k].to;
            if (_dist[_t] < 0) { _dist[_t] = _dist[_c] + 1; array_push(_q, _t); }
        }
    }
    var _exit = 0;
    for (var i = 1; i < array_length(_nodes); i++) if (_dist[i] > _dist[_exit]) _exit = i;
    var _cands = [];
    for (var i = 1; i < array_length(_nodes); i++) if (i != _exit && _dist[i] >= 2) array_push(_cands, i);
    if (array_length(_cands) == 0) for (var i = 1; i < array_length(_nodes); i++) if (i != _exit) array_push(_cands, i);
    _nodes[0].kind = "start";
    _nodes[_exit].kind = "exit";
    var _vault = -1;
    if (array_length(_cands) > 0) { _vault = _cands[irandom(array_length(_cands) - 1)]; _nodes[_vault].kind = "vault"; }
    // the treasure room's door needs a KEY: it lies in another room (never the treasure room itself)
    if (_vault >= 0)
    {
        var _kc = [];
        for (var i = 0; i < array_length(_nodes); i++) if (i != _vault && i != _exit) array_push(_kc, i);
        if (array_length(_kc) > 1) for (var q = array_length(_kc) - 1; q >= 0; q--) if (_kc[q] == 0) array_delete(_kc, q, 1);   // not the start, if there's a choice
        if (array_length(_kc) > 0) _nodes[_kc[irandom(array_length(_kc) - 1)]].floor_key = true;
    }
    // each room's shape (the start is a plain one)
    for (var i = 1; i < array_length(_nodes); i++)
    {
        var _r = irandom(99);
        _nodes[i].shape = (_r < KD_GEN_WIDE_CHANCE) ? "wide" : ((_r < KD_GEN_WIDE_CHANCE + KD_GEN_TALL_CHANCE) ? "tall" : "normal");
    }
    _nodes[_exit].shape = "boss";                 // the exit room is the BOSS ARENA (obj_room_gen layout "arena")
    return { nodes : _nodes, cur : 0, start : 0, exit : _exit, visits : 0, unlocked : {} };
}

/// the key door between rooms _a and _b has been opened (with a key) already?
function kd_floor_link_open(_a, _b)
{
    if (!is_struct(global.kd_floor)) return true;
    return variable_struct_exists(global.kd_floor.unlocked, string(min(_a, _b)) + "-" + string(max(_a, _b)));
}
function kd_floor_link_unlock(_a, _b)
{
    if (is_struct(global.kd_floor)) global.kd_floor.unlocked[$ string(min(_a, _b)) + "-" + string(max(_a, _b))] = true;
}

/// the room you're in now (undefined = not on a floor, e.g. the test room started directly)
function kd_floor_node()
{
    if (!is_struct(global.kd_floor)) return undefined;
    return global.kd_floor.nodes[global.kd_floor.cur];
}

/// rooms still to clear on this floor
function kd_floor_left()
{
    if (!is_struct(global.kd_floor)) return 0;
    var _n = 0;
    for (var i = 0; i < array_length(global.kd_floor.nodes); i++) if (!global.kd_floor.nodes[i].cleared) _n += 1;
    return _n;
}

/// is the portal open? (every room cleared; not on a floor: this room's robots destroyed)
function kd_floor_all_cleared()
{
    if (!is_struct(global.kd_floor)) return !instance_exists(obj_room_gen) || obj_room_gen.goal_done;
    return kd_floor_left() == 0;
}

/// a NEW floor (F5, F9, the title screen; _deeper = true: through the portal, one floor deeper). Starts in its start room.
function kd_gen_next(_deeper)
{
    if (variable_global_exists("kd_fade_go") && global.kd_fade_go != -1) return;    // already on the way out
    if (_deeper) global.kd_gen_rooms = (variable_global_exists("kd_gen_rooms") ? global.kd_gen_rooms : 1) + 1;
    global.kd_floor = kd_floor_new();
    global.kd_arrive_dir = "";
    kd_floor_travel(global.kd_floor.start, "");
}

/// go to room _idx of this floor, arriving through its _arrive door ("" = its start spot). Fades out first.
function kd_floor_travel(_idx, _arrive)
{
    if (global.kd_fade_go != -1) return;
    global.kd_arrive_dir = _arrive;
    if (!instance_exists(obj_game)) { kd_gen_go(_idx); return; }
    global.kd_fade_go = _idx;
}

/// (obj_room_gen Create) a generated room was just built: start black, fade in, show its number
function kd_fade_arrive(_show_title = true)
{
    global.kd_fade    = 1;
    global.kd_fade_go = -1;
    global.kd_title_t = _show_title ? 0 : -1;
}

/// true while the screen is fading out to the next room (input is blocked)
function kd_fade_busy() { return global.kd_fade_go != -1; }

/// (obj_game Step)
function kd_fade_step()
{
    if (global.kd_fade_go != -1)
    {
        global.kd_fade = min(1, global.kd_fade + 1 / KD_FADE_OUT);
        if (global.kd_fade >= 1) { var _d = global.kd_fade_go; global.kd_fade_go = -1; kd_gen_go(_d); }
    }
    else if (global.kd_fade > 0) global.kd_fade = max(0, global.kd_fade - 1 / KD_FADE_IN);
    // the title waits while the character creator is open (first room), then plays once
    if (global.kd_title_t >= 0 && !(instance_exists(obj_game) && obj_game.select_open))
    {
        global.kd_title_t += 1;
        if (global.kd_title_t > KD_TITLE_LIFE || !kd_gen_room()) global.kd_title_t = -1;
    }
}

/// (obj_game Draw GUI End: on top of everything) the black fade + the room title in the middle
function kd_fade_draw()
{
    if (global.kd_fade > 0)
    {
        draw_set_alpha(global.kd_fade);
        draw_set_colour(c_black);
        draw_rectangle(-4, -4, display_get_gui_width() + 4, display_get_gui_height() + 4, false);
    }
    var _t = global.kd_title_t;
    // (not over an open panel - the bag, skills, weapons, shop, settings, the touch MENU)
    var _pan = instance_exists(obj_game) && (obj_game.select_open || obj_game.skills_open || obj_game.wp_open || obj_game.pets_open
                                             || obj_game.shop_open || obj_game.settings_open || obj_game.panel_open || global.kd_actmenu);
    if (_t > 0 && kd_gen_room() && !_pan)
    {
        var _a = min(1, _t / 24, (KD_TITLE_LIFE - _t) / 40);            // fade in, hold, fade out
        var _cx = display_get_gui_width() / 2, _cy = display_get_gui_height() / 2 - 40;
        var _rise = (1 - min(1, _t / 24)) * 10;                         // drifts up a little as it appears
        var _boss = instance_exists(obj_room_gen) && obj_room_gen.boss_room;
        draw_set_halign(fa_center);
        draw_set_valign(fa_middle);
        // a soft dark band behind it so it reads on any background
        draw_set_alpha(0.45 * _a);
        draw_set_colour(c_black);
        draw_rectangle(0, _cy - 46, display_get_gui_width(), _cy + 50, false);
        draw_set_alpha(_a);
        draw_set_font(KD_FONT_TITLE);
        var _nd = kd_floor_node();
        var _big = "ROOM " + string(global.kd_gen_rooms), _sub = "";
        if (is_struct(_nd))
        {
            _big = (_nd.kind == "start") ? "FLOOR " + string(global.kd_gen_rooms) : "ROOM " + string(_nd.num) + " / " + string(array_length(global.kd_floor.nodes));
            if (_nd.kind == "exit") _sub = "BOSS ROOM - defeat TITAN STEEL and the PORTAL appears";
            else if (instance_exists(obj_room_gen)) _sub = "Destroy " + string(obj_room_gen.kill_goal) + " robots to unlock the doors";
            if (_nd.kind == "vault") _sub = "A sealed VAULT is somewhere in here";
        }
        else if (instance_exists(obj_room_gen)) _sub = "Destroy " + string(obj_room_gen.kill_goal) + " robots to open the portal";
        if (_boss) _sub = "BOSS ROOM";
        kd_glow_text(_cx, _cy + _rise, _big, KD_INV_TITLE, 2.4, 1.2, _boss ? KD_INV_YEL : KD_INV_GREEN);
        draw_set_font(KD_FONT_TEXT);
        draw_set_colour(_boss ? KD_INV_YEL : KD_INV_DIM);
        draw_text_transformed(_cx, _cy + 36 + _rise, _sub, 0.8, 0.8, 0);
        draw_set_halign(fa_left);
        draw_set_valign(fa_top);
    }
    draw_set_alpha(1);
    draw_set_colour(c_white);
}

/// actually switch to floor room _idx (after the fade). Without a floor (old callers): a random shape.
function kd_gen_go(_idx)
{
    var _shape = "normal";
    if (is_struct(global.kd_floor) && is_real(_idx) && _idx >= 0 && _idx < array_length(global.kd_floor.nodes))
    {
        global.kd_floor.cur = _idx;
        _shape = global.kd_floor.nodes[_idx].shape;
    }
    else
    {
        var _r = irandom(99);
        _shape = (_r < KD_GEN_WIDE_CHANCE) ? "wide" : ((_r < KD_GEN_WIDE_CHANCE + KD_GEN_TALL_CHANCE) ? "tall" : "normal");
    }
    var _w = 1024, _h = 448;
    if (_shape == "wide") { _w = 1280; _h = 448; }
    if (_shape == "tall") { _w = 640;  _h = 768; }
    if (_shape == "boss") { _w = 1152; _h = 512; }       // the boss arena: a wide rectangle (a bit bigger than a normal room)
    global.kd_gen_shape = _shape;
    var _target = (room == rm_gen_test) ? rm_gen_b : rm_gen_test;     // never the room we are in
    room_set_width(_target, _w);
    room_set_height(_target, _h);
    room_goto(_target);
}

// ---------- a floor room's LOOT, kept when you leave (obj_room_gen Room End) and put back when you return ----------
/// (obj_room_gen) remember what is still lying in this room: unbroken crates, gear, keys, buffs, items, the vault door
function kd_floor_save_room()
{
    if (!is_struct(my_node)) return;
    var _s = { crates : [], gear : [], keys : [], buffs : [], items : [], pets : [], vault_sealed : false, npc_key_given : false };
    with (obj_crate) if (!broken) array_push(_s.crates, [x, y, item]);
    with (obj_acc_pickup) array_push(_s.gear, [x, y, item]);
    with (obj_key_pickup) array_push(_s.keys, [x, base_y]);
    with (obj_buff_pickup) array_push(_s.buffs, [x, y, bid]);
    with (obj_item) array_push(_s.items, [x, y, type]);
    with (obj_pet) if (wild) array_push(_s.pets, kind);          // (only for the map: the room rebuilds its own pets)
    with (obj_key_door) if (!opening) _s.vault_sealed = true;
    with (obj_room_npc) if (key_given) _s.npc_key_given = true;
    my_node.saved = _s;
}

/// (obj_room_gen Create, coming back) swap the freshly built loot for what was left here last time
function kd_floor_restore_room(_s)
{
    with (obj_crate)       instance_destroy(id, false);
    with (obj_acc_pickup)  instance_destroy(id, false);
    with (obj_key_pickup)  instance_destroy(id, false);
    with (obj_buff_pickup) instance_destroy(id, false);
    with (obj_item)        instance_destroy(id, false);
    for (var i = 0; i < array_length(_s.crates); i++) { var _c = instance_create_depth(_s.crates[i][0], _s.crates[i][1], 0, obj_crate); _c.item = _s.crates[i][2]; }
    for (var i = 0; i < array_length(_s.gear); i++)   { var _g = instance_create_depth(_s.gear[i][0], _s.gear[i][1], 0, obj_acc_pickup); _g.item = _s.gear[i][2]; _g.vsp = 0; }
    for (var i = 0; i < array_length(_s.keys); i++)   { var _k = instance_create_depth(_s.keys[i][0], _s.keys[i][1], 0, obj_key_pickup); _k.base_y = _s.keys[i][1]; }
    for (var i = 0; i < array_length(_s.buffs); i++)  { var _b = instance_create_depth(_s.buffs[i][0], _s.buffs[i][1], 0, obj_buff_pickup); _b.bid = _s.buffs[i][2]; _b.vsp = 0; }
    for (var i = 0; i < array_length(_s.items); i++)  { var _it = instance_create_depth(_s.items[i][0], _s.items[i][1], 0, obj_item); _it.type = _s.items[i][2]; }
    if (!_s.vault_sealed) with (obj_key_door) instance_destroy(id, false);      // you opened it last time
    if (_s.npc_key_given) with (obj_room_npc) { key_given = true; talked = true; }
}

/// the door art for a door / barrier that leads to floor room _to: the red BOSS gate (spr_door_boss) on the way into
/// the boss arena and on the arena's own doors; the normal spr_door everywhere else
function kd_door_spr(_to)
{
    if (instance_exists(obj_room_gen) && obj_room_gen.layout == "arena") return spr_door_boss;
    if (is_struct(global.kd_floor) && _to >= 0 && _to < array_length(global.kd_floor.nodes))
    {
        var _n = global.kd_floor.nodes[_to];
        if (variable_struct_exists(_n, "shape") && _n.shape == "boss") return spr_door_boss;
    }
    return spr_door;
}

/// the BOSS GATE (spr_door_boss) drawn split open: _k 0 = shut .. 1 = open. (_x, _y) = its top-left.
/// Behind it a glowing red passage; the two halves slide apart sideways, into the frame (they're cut off at its edges).
function kd_gate_draw(_x, _y, _k, _col, _a = 1)
{
    var _w = sprite_get_width(spr_door_boss), _h = sprite_get_height(spr_door_boss), _hw = _w div 2;
    var _e = _k * _k * (3 - 2 * _k);                               // smooth ease
    var _sh = round(_hw * _e);                                     // how far each half has slid
    if (_sh > 0)
    {
        // the passage: dark red, a hot pulsing core
        var _ix1 = _x + 3, _ix2 = _x + _w - 4, _iy1 = _y + 3, _iy2 = _y + _h - 2;
        draw_set_alpha(_a);
        draw_rectangle_colour(_ix1, _iy1, _ix2, _iy2, make_colour_rgb(40, 4, 10), make_colour_rgb(40, 4, 10), make_colour_rgb(110, 14, 24), make_colour_rgb(110, 14, 24), false);
        gpu_set_blendmode(bm_add);
        var _p = (0.55 + 0.2 * sin(current_time / 240)) * _e * _a;
        draw_set_alpha(_p);
        draw_ellipse_colour(_ix1 - 2, _iy1 + 6, _ix2 + 2, _iy2 + 2, make_colour_rgb(255, 70, 60), c_black, false);
        draw_set_alpha(1);
        gpu_set_blendmode(bm_normal);
    }
    // left half: its left part goes into the frame; right half: its right part does
    if (_hw - _sh > 0)
    {
        draw_sprite_part_ext(spr_door_boss, 0, _sh, 0, _hw - _sh, _h, _x, _y, 1, 1, _col, _a);
        draw_sprite_part_ext(spr_door_boss, 0, _hw, 0, _w - _hw - _sh, _h, _x + _hw + _sh, _y, 1, 1, _col, _a);
    }
    // the frame edges stay put: the gate's pillars (2 px each side + top + bottom lip)
    draw_sprite_part_ext(spr_door_boss, 0, 0, 0, 3, _h, _x, _y, 1, 1, _col, _a);
    draw_sprite_part_ext(spr_door_boss, 0, _w - 3, 0, 3, _h, _x + _w - 3, _y, 1, 1, _col, _a);
    draw_sprite_part_ext(spr_door_boss, 0, 0, 0, _w, 3, _x, _y, 1, 1, _col, _a);
    draw_set_alpha(1);
}
