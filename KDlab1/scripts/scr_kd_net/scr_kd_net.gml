/// scr_kd_net - ONLINE KD LOBBY (Multiplayer): everyone in the KD Lobby sees each other.
/// The game connects (web socket) to a small relay on Cloudflare (kd-lobby worker) that passes each
/// player's messages to everyone else. Shared: position + animation, look, name, aim, gun, shots (visual only), chat.
///   send  {t:"st"} state ~15x a second (+ name and look once a second)   {t:"sh"} a shot   {t:"ch"} a chat line
///   get   the same from others (with their id), {t:"hi"} on joining, {t:"bye"} when someone leaves
/// obj_game: Step -> kd_net_step, Async Networking -> kd_net_async, Draw -> kd_net_draw.

#macro KD_NET_URL   "wss://kd-lobby.out22.workers.dev"
#macro KD_NET_SEND  4        // steps between state messages
#macro KD_NET_LOOK  60       // steps between name + look messages
#macro KD_NET_IDLE  600      // steps without a message before a player is dropped

function kd_net_init()
{
    global.kd_net = { sock : -1, on : false, id : "", others : {}, t : 0, retry : 0,
                      buf : buffer_create(2048, buffer_grow, 1) };
}

/// online after MULTIPLAYER on the title screen, in every hand-made room (the KD Lobby, the lab, KL, the rooftop ...).
/// Generated rooms are different for everyone, so those stay offline.
function kd_net_wanted()
{
    if (!variable_global_exists("kd_online") || !global.kd_online) return false;
    return instance_exists(obj_player) && room != rm_title && room != rm_dungeon && !kd_gen_room();   // (the dungeon floors are random per player too)
}

/// the room you are in, as others see it
function kd_net_room() { return room_get_name(room); }

/// "  -  3 online" for the chat header
function kd_net_online_label()
{
    if (!variable_global_exists("kd_net") || !global.kd_net.on) return "";
    return "  -  " + string(array_length(variable_struct_get_names(global.kd_net.others)) + 1) + " online";
}

function kd_net_close()
{
    var _n = global.kd_net;
    if (_n.sock >= 0) network_destroy(_n.sock);
    _n.sock = -1; _n.on = false; _n.others = {};
}

function kd_net_step()
{
    if (!variable_global_exists("kd_net")) kd_net_init();
    var _n = global.kd_net;
    if (!kd_net_wanted()) { if (_n.sock >= 0) kd_net_close(); _n.retry = 0; return; }
    // connect (and try again every 5 s if it fails or drops)
    if (_n.sock < 0)
    {
        if (_n.retry > 0) { _n.retry -= 1; return; }
        _n.retry = 300;
        _n.sock  = network_create_socket(network_socket_ws);
        if (_n.sock < 0) return;
        network_connect_raw_async(_n.sock, KD_NET_URL, 443);
        return;
    }
    if (!_n.on) return;
    _n.t += 1;
    // my state
    if (_n.t mod KD_NET_SEND == 0)
    {
        var _p = instance_find(obj_player, 0);
        var _m = { t : "st", r : kd_net_room(), x : round(_p.x), y : round(_p.y), f : _p.facing, s : _p.state, fr : _p.anim_frame, a : 0, w : "", h : round(_p.hp), hm : _p.hp_max };
        if (instance_exists(_p.gun)) { _m.a = round(_p.gun.aim_dir); _m.w = _p.gun.weapon_key; }
        if (_n.t mod KD_NET_LOOK == 0) { _m.n = global.kd_name; _m.l = _p.look; }
        kd_net_send(_m);
    }
    // others: glide toward where they last were, forget the silent ones
    var _ids = variable_struct_get_names(_n.others);
    for (var i = 0; i < array_length(_ids); i++)
    {
        var _o = variable_struct_get(_n.others, _ids[i]);
        _o.dx = lerp(_o.dx, _o.x, 0.35);
        _o.dy = lerp(_o.dy, _o.y, 0.35);
        if (_o.bub_t > 0) _o.bub_t -= 1;
        if (variable_struct_exists(_o, "flash") && _o.flash > 0) _o.flash -= 1;
        _o.idle += 1;
        if (_o.idle > KD_NET_IDLE) variable_struct_remove(_n.others, _ids[i]);
    }
}

function kd_net_send(_msg)
{
    var _n = global.kd_net;
    if (_n.sock < 0 || !_n.on) return;
    var _b = _n.buf;
    buffer_seek(_b, buffer_seek_start, 0);
    buffer_write(_b, buffer_text, json_stringify(_msg));
    network_send_raw(_n.sock, _b, buffer_tell(_b));
}

/// a picture too big for one online message (the relay drops anything over 6000 characters): sent in 5000-character
/// pieces {t:"pc", k:"im"/"ph", s:send id, i, n, p}; the others put them back together (case "pc" below)
function kd_net_send_big(_t, _u, _c = "")
{
    if (string_length(_u) <= 5000) { kd_net_send({ t : _t, r : kd_net_room(), u : _u, c : _c }); return; }
    var _sid = string(irandom(99999999)), _n = ceil(string_length(_u) / 5000);
    for (var i = 0; i < _n; i++) kd_net_send({ t : "pc", k : _t, r : kd_net_room(), s : _sid, i : i, n : _n, c : _c, p : string_copy(_u, i * 5000 + 1, 5000) });
}

/// (kd_gun_shoot) my shot, so the others see it
function kd_net_shot(_x, _y, _dir, _key) { if (kd_net_wanted()) kd_net_send({ t : "sh", r : kd_net_room(), x : round(_x), y : round(_y), d : round(_dir), w : _key }); }

/// (obj_game chat) my chat line
function kd_net_chat(_msg) { if (kd_net_wanted()) kd_net_send({ t : "ch", r : kd_net_room(), m : string_copy(_msg, 1, 120), n : global.kd_name }); }

/// a player we know (made on their first message)
function kd_net_other(_id)
{
    var _n = global.kd_net;
    if (!variable_struct_exists(_n.others, _id))
        variable_struct_set(_n.others, _id, { r : "", flash : 0, h : 100, hm : 100, x : 0, y : 0, dx : 0, dy : 0, f : 1, s : "idle", fr : 0, a : 0, w : "", fresh : true,
                                              n : "Player", look : kd_look_copy(kd_preset_get(0).look), bub : "", bub_t : 0, idle : 0 });
    return variable_struct_get(_n.others, _id);
}

/// obj_game Async - Networking
function kd_net_async()
{
    if (!variable_global_exists("kd_net")) return;
    var _n = global.kd_net;
    if (_n.sock < 0 || async_load[? "id"] != _n.sock) return;
    switch (async_load[? "type"])
    {
        case network_type_non_blocking_connect:
            if (async_load[? "succeeded"]) _n.on = true;
            else kd_net_close();
            break;
        case network_type_disconnect:
            kd_net_close();
            kd_chat_add("", "Lost the online lobby - reconnecting...", make_colour_rgb(255, 170, 90));
            break;
        case network_type_data:
            var _b = async_load[? "buffer"];
            buffer_seek(_b, buffer_seek_start, 0);
            var _o = undefined;
            try { _o = json_parse(buffer_read(_b, buffer_string)); } catch (_e) { _o = undefined; }
            if (is_struct(_o) && variable_struct_exists(_o, "t")) kd_net_msg(_o);
            break;
    }
}

function kd_net_msg(_m)
{
    var _n = global.kd_net;
    if (_m.t == "hi")
    {
        _n.id = _m.id;
        _n.t  = KD_NET_LOOK - 1;           // send name + look straight away
        kd_chat_add("", "Online lobby: " + string(_m.n) + " player" + ((_m.n == 1) ? "" : "s") + " here", make_colour_rgb(90, 236, 160));
        return;
    }
    if (!variable_struct_exists(_m, "id")) return;
    if (_m.t == "bye")
    {
        if (variable_struct_exists(_n.others, _m.id))
        {
            kd_chat_add("", variable_struct_get(_n.others, _m.id).n + " left", make_colour_rgb(160, 160, 180));
            variable_struct_remove(_n.others, _m.id);
        }
        return;
    }
    if (variable_struct_exists(_m, "to")) { if (_m.to == _n.id) kd_net_duel_msg(_m); return; }   // (duel messages: only the one they're for)
    var _o = kd_net_other(_m.id);
    _o.idle = 0;
    try
    {
        switch (_m.t)
        {
            case "st":
                var _nr = variable_struct_exists(_m, "r") ? string(_m.r) : "";
                if (_nr != _o.r) { _o.r = _nr; _o.dx = _m.x; _o.dy = _m.y; }   // went through a door: appear there, don't glide across
                _o.x = _m.x; _o.y = _m.y;
                if (variable_struct_exists(_m, "h")) { _o.h = _m.h; _o.hm = max(1, _m.hm); } _o.f = (_m.f < 0) ? -1 : 1; _o.s = string(_m.s); _o.fr = _m.fr; _o.a = _m.a; _o.w = string(_m.w);
                if (_o.fresh) { _o.dx = _o.x; _o.dy = _o.y; }
                if (variable_struct_exists(_m, "n")) _o.n = string_copy(string(_m.n), 1, 16);
                if (variable_struct_exists(_m, "l") && is_struct(_m.l)) _o.look = kd_look_copy(_m.l);
                if (_o.fresh && variable_struct_exists(_m, "n")) { _o.fresh = false; kd_chat_add("", _o.n + " joined the lobby", make_colour_rgb(90, 236, 160)); }
                break;
            case "im":                                           // their HEAD IMAGE (scr_kd_img)
                var _io = kd_net_other(_m.id);
                _io.img = "";                                    // (head images were removed: older versions still send them, ignored)
                break;
            case "ph":                                           // a PHOTO sent in chat (scr_kd_img)
                var _pu = variable_struct_exists(_m, "u") ? string(_m.u) : "";
                if (string_copy(_pu, 1, 11) == "data:image/" && string_length(_pu) < 60000)
                {
                    var _pcap = string_copy(string(_m[$ "c"] ?? ""), 1, 40);
                    if (variable_struct_exists(_m, "r") && string(_m.r) == kd_net_room()) { _o.ph = _pu; _o.ph_t = KD_PHOTO_TIME; _o.phc = _pcap; }
                    kd_chat_add(_o.n, "[photo] " + _pcap, make_colour_rgb(150, 220, 255));
                }
                break;
            case "pc":                                           // a piece of a big picture: collect them, then handle it whole
                var _pk = string(_m.k), _pn = real(_m.n), _pi = real(_m.i);
                if ((_pk != "im" && _pk != "ph") || _pn < 1 || _pn > 12 || _pi < 0 || _pi >= _pn) break;
                var _pf = "pc_" + _pk, _pc = _o[$ _pf];
                if (is_undefined(_pc) || _pc.s != string(_m.s)) { _pc = { s : string(_m.s), n : _pn, got : 0, a : array_create(_pn, undefined) }; _o[$ _pf] = _pc; }
                if (is_undefined(_pc.a[_pi])) { _pc.a[_pi] = string(_m.p); _pc.got += 1; }
                if (_pc.got >= _pc.n)
                {
                    var _whole = "";
                    for (var _j = 0; _j < _pc.n; _j++) _whole += _pc.a[_j];
                    variable_struct_remove(_o, _pf);
                    kd_net_msg({ t : _pk, id : _m.id, r : _m[$ "r"] ?? "", u : _whole, c : _m[$ "c"] ?? "" });
                }
                break;
            case "vc":                                           // VOICE CHAT: ~200 ms of their voice (same room only)
                if (variable_struct_exists(_m, "r") && string(_m.r) == kd_net_room() && variable_struct_exists(_m, "d"))
                {
                    _o.vt = 20;
                    if (!global.kd_vc_mute && kd_img_web()) kd_voice_play(string(_m.id), string(_m.d));
                }
                break;
            case "fi":                                           // someone fishing in the lobby canal (scr_kd_fish)
                if (variable_struct_exists(_m, "r") && string(_m.r) == kd_net_room()) kd_fish_net(_o, _m);
                break;
            case "bl":                                           // the lobby football: someone kicked it / where it is (scr_kd_ball)
                if (variable_struct_exists(_m, "r") && string(_m.r) == kd_net_room()) kd_ball_net(_m);
                break;
            case "ch":
                _o.bub = string_copy(string(_m.m), 1, 120); _o.bub_t = 60 * 5;   // (the bubble only shows in the same room; the chat log is for everyone)
                kd_chat_add(_o.n, ((_m[$ "v"] ?? 0) == 1 ? "(voice) " : "") + _o.bub, make_colour_rgb(150, 220, 255));
                break;
            case "sh":
                if (variable_struct_exists(_m, "r") && string(_m.r) == kd_net_room() && (room != rm_duel_tower || _m.id == kd_duel().who)) {
                    kd_net_spawn_shot(_m.x, _m.y, _m.d, string(_m.w), _m.id);
                    var _mw = kd_weapon_get(string(_m.w));
                    if (is_struct(_mw) && _mw.type == "melee")             // a melee swing: play it on their blade (kd_net_draw)
                    {
                        var _so = kd_net_other(_m.id);
                        _so.sw_dir = variable_struct_exists(_so, "sw_dir") ? -_so.sw_dir : 1;
                        _so.sw_t   = _mw.swing_time;
                        kd_axe_swing_snd(string(_m.w), _mw.pitch, 0.3);
                        _so.sw_a   = _m.d;
                        // a duel: my partner's blade hurts me if I'm in reach and inside the swing's arc
                        if (kd_net_duel_on() && _m.id == kd_duel().who && instance_exists(obj_player))
                        {
                            var _dp = instance_find(obj_player, 0);
                            var _dd = point_distance(_m.x, _m.y, _dp.x, _dp.y - 13);
                            var _da = abs(angle_difference(point_direction(_m.x, _m.y, _dp.x, _dp.y - 13), _m.d));
                            if (_dd <= _mw.reach + 12 && (_da <= _mw.arc + 25 || _dd < 14))
                            {
                                var _dmg = _mw.damage;
                                if (_mw.execute > 0 && _dp.hp <= _dp.hp_max * _mw.execute) _dmg *= 3;   // (Executioner)
                                kd_player_damage(_dmg, _m.x, _m.y);
                            }
                        }
                    }
                }
                break;
        }
    }
    catch (_e) { }
}

/// someone else's shot: a harmless copy of the bullet (no damage, no blast)
function kd_net_spawn_shot(_x, _y, _dir, _key, _from = "")
{
    var _w = kd_weapon_get(_key);
    if (!is_struct(_w) || _w.type != "gun") return;
    if (_w.kind != "bullet" && _w.kind != "ice" && _w.kind != "flame" && _w.kind != "rocket" && _w.kind != "grenade" && _w.kind != "disc" && _w.kind != "vortex") return;
    for (var _p = 0; _p < _w.pellets; _p++)
    {
        var _b = instance_create_depth(_x, _y, -10, obj_bullet);
        _b.remote = true;
        _b.net_from = _from;                                         // (a duel partner's shots hurt you)
        _b.duel_dmg = max(_w.damage, _w.blast_damage * 0.5);
        _b.direction = _dir + ((_w.pellets > 1) ? lerp(-_w.spread, _w.spread, _p / (_w.pellets - 1)) : 0);
        _b.image_angle = _b.direction;
        _b.speed = _w.bullet_speed;
        _b.kind = _w.kind;
        _b.life = _w.bullet_life; _b.life_max = _w.bullet_life;
        _b.grav = _w.grav;
        _b.damage = 0; _b.knock = 0;
        _b.image_blend = _w.colour;
        _b.image_xscale = _w.bullet_scale; _b.image_yscale = _w.bullet_scale;
        _b.wave = _w.wave; _b.base_dir = _dir; _b.wave_ph = _p * 180;
    }
}

/// obj_game Draw GUI: the other players' name plates (face, name, health) - the same look as yours, but sharp at any zoom
function kd_net_nameplates()
{
    if (!variable_global_exists("kd_net") || !global.kd_net.on) return;
    var _n = global.kd_net;
    var _ids = variable_struct_get_names(_n.others);
    for (var i = 0; i < array_length(_ids); i++)
    {
        var _o = variable_struct_get(_n.others, _ids[i]);
        if (_o.fresh || !kd_net_seen(_ids[i], _o)) continue;
        var _duel = kd_net_duel_on() && kd_duel().who == _ids[i];
        kd_draw_nameplate(round(_o.dx), round(_o.dy), string(_o.n), _o.look, _o.h, max(1, _o.hm), _duel ? make_colour_rgb(255, 120, 110) : make_colour_rgb(150, 220, 255), false, _duel ? "VS" : "");
        var _pt = _o[$ "ph_t"] ?? 0, _vt = _o[$ "vt"] ?? 0;
        if (_pt > 0) _o.ph_t = _pt - 1;
        if (_vt > 0) _o.vt = _vt - 1;
        kd_img_avatar(round(_o.dx), round(_o.dy), _o[$ "img"] ?? "", _o[$ "ph"] ?? "", _pt, _vt, _o[$ "phc"] ?? "");
        // their chat bubble: the same look as mine (dark box, white text, same size, slow rise + fade - scr_kd_game)
        if (_o.bub_t > 0 && _o.bub != "")
        {
            var _bage = 60 * 5 - _o.bub_t;
            kd_draw_bubble(round(_o.dx), round(_o.dy) - 36, _o.bub, min(1, _o.bub_t / KD_BUBBLE_FADE) * min(1, _bage / 6), _bage * KD_BUBBLE_RISE, 1);
        }
    }
}

/// obj_game Draw: the other players, their gun, name and chat bubble
function kd_net_draw()
{
    if (!variable_global_exists("kd_net") || !global.kd_net.on) return;
    var _n = global.kd_net;
    var _ids = variable_struct_get_names(_n.others);
    for (var i = 0; i < array_length(_ids); i++)
    {
        var _o = variable_struct_get(_n.others, _ids[i]);
        if (_o.fresh || !kd_net_seen(_ids[i], _o)) continue;   // only the players in this room (the tower: only your duel partner)
        var _x = round(_o.dx), _y = round(_o.dy);
        var _fl2 = variable_struct_exists(_o, "flash") && _o.flash > 0;     // hit in a duel: a red flash
        var _rl = kd_light_rim_begin(_x, _y - 14);
        if (_rl.k > 0) { try { kd_draw(_x + _rl.dx, _y + _rl.dy, _o.f, _o.s, _o.fr, _o.look, 1, c_white, kd_light_rim_alpha(_rl), false, KD_ARM_NONE); } catch (_e) { } kd_light_rim_end(); }
        try { kd_draw(_x, _y, _o.f, _o.s, _o.fr, _o.look, 1, _fl2 ? make_colour_rgb(255, 90, 90) : c_white, 1, true, KD_ARM_NONE); } catch (_e) { }
        if (kd_light_tint_begin(_rl)) { try { kd_draw(_x, _y, _o.f, _o.s, _o.fr, _o.look, 1, c_white, kd_light_tint_alpha(_rl), false, KD_ARM_NONE); } catch (_e) { } kd_light_rim_end(); }
        // the gun they hold
        var _w = kd_weapon_get(_o.w);
        var _fi = variable_struct_exists(_o, "fi") ? _o.fi : undefined;
        if (!is_undefined(_fi) && _fi.s > 0)                   // fishing: their rod instead of the gun (scr_kd_fish)
        {
            _fi.t += 1;
            if (_fi.s >= 4 && _fi.t > 40) _fi.s = 0;
            kd_fish_rod_draw(_x, _y, _o.f, _fi.s, _fi.bx, _fi.by, _fi.t, _fi.k);
            if (_fi.s < 4) _w = undefined;
        }
        if (is_struct(_w))
        {
            var _fl = (_o.a > 90 && _o.a < 270) ? -1 : 1;
            if (_w.type == "melee")
            {
                // the same swing as your own blade (obj_gun Step_2 / Draw): raised at rest, sweeps through the arc
                var _st = variable_struct_exists(_o, "sw_t") ? _o.sw_t : 0;
                var _off = 55, _aa = _o.a;
                if (_st > 0)
                {
                    _aa = _o.sw_a;
                    _fl = (_aa > 90 && _aa < 270) ? -1 : 1;
                    var _u = 1 - _st / _w.swing_time, _e = 1 - power(1 - _u, 3);
                    _off = _o.sw_dir * lerp(_w.arc, -_w.arc, _e);
                    _o.sw_t -= 1;
                }
                var _ang = _aa + _fl * _off, _ga = _aa + _fl * _off * 0.5;
                var _gx = _x + lengthdir_x(_w.hold_dist, _ga), _gy = _y - 12 + lengthdir_y(_w.hold_dist, _ga);
                kd_axefx_emit(_o.w, _gx, _gy, _ang, _w.muzzle_x, _st > 0, false);   // their axe's effects (scr_kd_axefx)
                kd_axefx_glow(_o.w, _gx, _gy, _ang, _w.muzzle_x);
                if (_st > 0)
                {
                    var _from = _aa + _fl * _o.sw_dir * _w.arc, _k = _st / _w.swing_time, _r = _w.muzzle_x;
                    var _px = _gx + lengthdir_x(_r, _from), _py = _gy + lengthdir_y(_r, _from);
                    for (var _i = 1; _i <= 10; _i++)
                    {
                        var _ta = _from + angle_difference(_ang, _from) * (_i / 10);
                        var _nx = _gx + lengthdir_x(_r, _ta), _ny = _gy + lengthdir_y(_r, _ta);
                        draw_set_alpha((_i / 10) * 0.75 * _k);
                        draw_set_colour(merge_colour(_w.trail, c_white, _i / 10));
                        draw_line_width(_px, _py, _nx, _ny, 1 + 2 * (_i / 10));
                        _px = _nx; _py = _ny;
                    }
                    draw_set_alpha(1);
                    draw_set_colour(c_white);
                }
                draw_sprite_ext(_w.sprite, 0, _gx, _gy, 1, _fl, _ang, _w.tint, 1);
            }
            else
            {
                var _gx = _x + lengthdir_x(_w.hold_dist, _o.a), _gy = _y - 12 + lengthdir_y(_w.hold_dist, _o.a);
                draw_sprite_ext(_w.sprite, 0, _gx, _gy, 1, _fl, _o.a, _w.tint, 1);
            }
        }
        // (their name + health: a crisp name plate under their feet, drawn on the GUI - kd_net_nameplates)
        draw_set_font(KD_FONT_TEXT);
        draw_set_halign(fa_center);
        draw_set_valign(fa_bottom);
        // (their chat bubble is drawn on the GUI like mine - kd_net_nameplates)
        draw_set_halign(fa_left);
        draw_set_valign(fa_top);
        draw_set_colour(c_white);
    }
}

// ================================================================ DUELS (online)
/// Walk up to another player: a DUEL button shows. They get ACCEPT / DECLINE. Once on, only your duel
/// partner's shots hurt you (and yours them); whoever drops to 0 HP loses (and respawns, no real knock-out).
///   {t:"dq"} request   {t:"dy"} accept   {t:"dn"} decline / cancel   {t:"dl"} I lost     (each with to = the other's id)
#macro KD_DUEL_NEAR 90       // how close you must be to ask (room px)
#macro KD_DUEL_WAIT 20000    // ms a request waits for an answer (real time: the step rate can differ)

function kd_duel()
{
    var _n = global.kd_net;
    if (!variable_struct_exists(_n, "duel")) _n.duel = { st : "", who : "", name : "", t : 0 };
    return _n.duel;
}
function kd_net_duel_on() { return variable_global_exists("kd_net") && global.kd_net.on && kd_duel().st == "on"; }
function kd_duel_end(_msg, _col)
{
    var _d = kd_duel();
    _d.st = ""; _d.who = ""; _d.t = 0;
    if (_msg != "") kd_toast(_msg, _col, true);
}
function kd_duel_start()
{
    var _d = kd_duel();
    _d.st = "on";
    _d.grace = current_time + 10000;          // (both of you are changing room: don't call it "left" yet)
    with (obj_player) hp = hp_max;
    if (room != rm_duel_tower) { global.kd_duel_back = room; room_goto(rm_duel_tower); }
    kd_toast("DUEL vs " + _d.name + " - climb the tower and grab the FLAG!", make_colour_rgb(255, 90, 120), true);
    kd_sfx(snd_confirm);
}
/// (kd_player_damage) my HP hit 0 in a duel
function kd_net_duel_lost()
{
    var _d = kd_duel();
    kd_net_send({ t : "dl", to : _d.who });
    kd_duel_end("You lost the duel against " + _d.name + "!", make_colour_rgb(255, 110, 110));
    kd_tower_leave();
}
/// the nearest online player in this room within reach ("" = nobody)
function kd_net_near()
{
    var _n = global.kd_net, _p = instance_find(obj_player, 0);
    if (_p == noone) return "";
    var _best = "", _bd = KD_DUEL_NEAR, _ids = variable_struct_get_names(_n.others), _r = kd_net_room();
    for (var i = 0; i < array_length(_ids); i++)
    {
        var _o = variable_struct_get(_n.others, _ids[i]);
        if (_o.fresh || _o.r != _r) continue;
        var _dd = point_distance(_p.x, _p.y, _o.dx, _o.dy);
        if (_dd < _bd) { _bd = _dd; _best = _ids[i]; }
    }
    return _best;
}

// the buttons (GUI px)
function kd_duel_btn()    { return [540, 96, 740, 144]; }    // top centre: out of the way of the players and their chat bubbles (phones: under the PHOTO / MIC / SOUND buttons)
function kd_forfeit_btn()  { return [1150, 84, 1270, 116]; }   // small, top right under the icons: away from the action (no accidental presses)
global.kd_forfeit_t = 0;   // > 0: FORFEIT was pressed once - press again to confirm
function kd_duel_yes()    { return [436, 246, 630, 300]; }
function kd_duel_no()     { return [650, 246, 844, 300]; }

/// obj_game Step: timers + button clicks. Returns true when it used the click.
function kd_net_gui_step(_mx, _my, _click)
{
    if (!variable_global_exists("kd_net") || !global.kd_net.on) return false;
    var _n = global.kd_net, _d = kd_duel();
    // the other player left / went to another room
    if (_d.st != "" && current_time > (_d[$ "grace"] ?? 0) && (!variable_struct_exists(_n.others, _d.who) || variable_struct_get(_n.others, _d.who).r != kd_net_room()))
    {
        kd_duel_end((_d.st == "on") ? "Duel over - " + _d.name + " left" : "", make_colour_rgb(160, 160, 180));
        return false;
    }
    if (_d.st == "asked" || _d.st == "invited")
    {
        if (current_time >= _d.t)
        {
            if (_d.st == "invited") kd_net_send({ t : "dn", to : _d.who });
            kd_duel_end((_d.st == "asked") ? _d.name + " didn't answer" : "", make_colour_rgb(160, 160, 180));
            return false;
        }
    }
    if (!_click) return false;
    var _b = kd_duel_btn();
    var _on_btn = point_in_rectangle(_mx, _my, _b[0], _b[1], _b[2], _b[3]);
    switch (_d.st)
    {
        case "":
            var _near = kd_net_near();
            if (_near != "" && _on_btn)
            {
                _d.st = "asked"; _d.who = _near; _d.name = variable_struct_get(_n.others, _near).n; _d.t = current_time + KD_DUEL_WAIT;
                kd_net_send({ t : "dq", to : _near });
                kd_sfx(snd_ui_click);
                return true;
            }
            break;
        case "asked":
            if (_on_btn) { kd_net_send({ t : "dn", to : _d.who }); kd_duel_end("Duel request cancelled", make_colour_rgb(160, 160, 180)); return true; }
            break;
        case "invited":
            var _y = kd_duel_yes(), _no = kd_duel_no();
            if (point_in_rectangle(_mx, _my, _y[0], _y[1], _y[2], _y[3])) { kd_net_send({ t : "dy", to : _d.who }); kd_duel_start(); return true; }
            if (point_in_rectangle(_mx, _my, _no[0], _no[1], _no[2], _no[3])) { kd_net_send({ t : "dn", to : _d.who }); kd_duel_end("", c_white); kd_sfx(snd_ui_close); return true; }
            break;
        case "on":
            var _fb = kd_forfeit_btn();
            if (point_in_rectangle(_mx, _my, _fb[0], _fb[1], _fb[2], _fb[3]))      // FORFEIT: two presses
            {
                if (global.kd_forfeit_t > 0) { global.kd_forfeit_t = 0; kd_net_duel_lost(); }
                else { global.kd_forfeit_t = 180; kd_sfx(snd_ui_click); }
                return true;
            }
            break;
    }
    return false;
}

/// (kd_net_msg) duel messages meant for me
function kd_net_duel_msg(_m)
{
    var _n = global.kd_net, _d = kd_duel();
    var _o = kd_net_other(_m.id);
    switch (_m.t)
    {
        case "dq":
            if (_d.st == "") { _d.st = "invited"; _d.who = _m.id; _d.name = _o.n; _d.t = current_time + KD_DUEL_WAIT; kd_sfx(snd_chat_send); }
            else if (_d.who != _m.id) kd_net_send({ t : "dn", to : _m.id });     // busy
            break;
        case "dy":
            if (_d.st == "asked" && _d.who == _m.id) kd_duel_start();
            break;
        case "dn":
            if (_d.who == _m.id && _d.st != "")
                kd_duel_end((_d.st == "asked") ? _o.n + " declined the duel" : ((_d.st == "on") ? _o.n + " left the duel" : ""), make_colour_rgb(160, 160, 180));
            break;
        case "dl":
            if (_d.st == "on" && _d.who == _m.id) { kd_duel_end("You WON the duel against " + _o.n + "!", make_colour_rgb(90, 236, 140)); kd_sfx(snd_confirm); kd_tower_leave(); }
            break;
        case "rb": global.kd_tower_rb = _m.l; break;                     // the host's robots (obj_duel_tower Step)
        case "rh": kd_tower_robot_hurt(_m.i, _m.d); break;                // the guest hit one of my robots
        case "rs":                                                         // one of the host's robots fired
            if (room == rm_duel_tower)
            {
                var _s = instance_create_depth(_m.x, _m.y, -4, obj_enemy_shot);
                _s.net_sent = true; _s.dir = _m.dir; _s.spd = _m.spd; _s.dmg = _m.dmg; _s.col = _m.col;
                _s.lob = _m.lob; _s.hv = _m.hv; _s.vv = _m.vv;
            }
            break;
        case "df":
            if (_d.st == "on" && _d.who == _m.id) { kd_duel_end(_o.n + " captured the flag - you lost the duel", make_colour_rgb(255, 110, 110)); kd_tower_leave(); }
            break;
    }
}

/// an inventory-style button (kd_inv_cell): green edge on hover, its own colour otherwise
function kd_net_btn(_r, _text, _col, _mx, _my, _tsz = 0.8)
{
    var _hv = point_in_rectangle(_mx, _my, _r[0], _r[1], _r[2], _r[3]);
    var _edge = _hv ? KD_INV_GREEN : _col;
    kd_inv_cell(_r[0], _r[1], _r[2], _r[3], _edge, _edge, _hv ? 1.1 : 0.6);
    draw_set_halign(fa_center); draw_set_valign(fa_middle);
    var _s = kd_fit_scale(_text, kd_ts(_tsz), _r[2] - _r[0] - 16);
    draw_set_colour(c_black);
    draw_text_transformed((_r[0] + _r[2]) / 2 + 1, (_r[1] + _r[3]) / 2 + 1, _text, _s, _s, 0);
    draw_set_colour(_hv ? KD_INV_TITLE : merge_colour(_col, c_white, 0.35));
    draw_text_transformed((_r[0] + _r[2]) / 2, (_r[1] + _r[3]) / 2, _text, _s, _s, 0);
    draw_set_halign(fa_left); draw_set_valign(fa_top);
}

/// an inventory-style window: panel, soft glow, frame, corner brackets, a title in the inventory's title font
/// + a glowing line under it. Returns the y just under the title line.
function kd_net_window(_x1, _y1, _x2, _y2, _title, _col, _tsz = 0.8)
{
    kd_inv_panel(_x1, _y1, _x2, _y2, _col, 0.45);
    draw_set_colour(_col);
    var _b = 10;
    draw_rectangle(_x1 + 3, _y1 + 3, _x1 + 3 + _b, _y1 + 4, false); draw_rectangle(_x1 + 3, _y1 + 3, _x1 + 4, _y1 + 3 + _b, false);
    draw_rectangle(_x2 - 3 - _b, _y1 + 3, _x2 - 3, _y1 + 4, false); draw_rectangle(_x2 - 4, _y1 + 3, _x2 - 3, _y1 + 3 + _b, false);
    draw_rectangle(_x1 + 3, _y2 - 4, _x1 + 3 + _b, _y2 - 3, false); draw_rectangle(_x1 + 3, _y2 - 3 - _b, _x1 + 4, _y2 - 3, false);
    draw_rectangle(_x2 - 3 - _b, _y2 - 4, _x2 - 3, _y2 - 3, false); draw_rectangle(_x2 - 4, _y2 - 3 - _b, _x2 - 3, _y2 - 3, false);
    draw_set_font(KD_FONT_TITLE);
    var _ts = kd_fit_scale(_title, kd_ts(_tsz), _x2 - _x1 - 40);
    var _th = string_height("A") * _ts;
    draw_set_halign(fa_center);
    kd_glow_text((_x1 + _x2) / 2, _y1 + 8, _title, KD_INV_TITLE, _ts, 0.7, _col);
    draw_set_halign(fa_left);
    draw_set_font(KD_FONT_TEXT);
    kd_glow_line(_x1 + 14, _y1 + 12 + _th, _x2 - 14, _col);
    return _y1 + 16 + _th;
}

/// a name + HP bar block for the duel window (_right = right-aligned)
function kd_net_duel_side(_x1, _x2, _y, _name, _fr, _col, _right, _floor)
{
    draw_set_font(KD_FONT_TEXT);
    var _s = kd_fit_scale(_name, kd_ts(0.72), _x2 - _x1);
    draw_set_halign(_right ? fa_right : fa_left);
    draw_set_colour(c_black);
    draw_text_transformed((_right ? _x2 : _x1) + 1, _y + 1, _name, _s, _s, 0);
    draw_set_colour(_col);
    draw_text_transformed(_right ? _x2 : _x1, _y, _name, _s, _s, 0);
    var _by = _y + string_height("A") * _s + 4;
    draw_set_colour(KD_INV_INK);
    draw_rectangle(_x1, _by, _x2, _by + 9, false);
    draw_set_colour(kd_hp_colour(_fr));
    if (_right) draw_rectangle(_x2 - 1 - (_x2 - _x1 - 2) * _fr, _by + 1, _x2 - 1, _by + 8, false);
    else draw_rectangle(_x1 + 1, _by + 1, _x1 + 1 + (_x2 - _x1 - 2) * _fr, _by + 8, false);
    draw_set_colour(KD_INV_LINE);
    draw_rectangle(_x1, _by, _x2, _by + 9, true);
    if (_floor >= 0)
    {
        // floor pips: one per floor of the tower, lit up to where they are
        var _pw = (_x2 - _x1 - (KD_TOWER_TIERS - 1) * 3) / KD_TOWER_TIERS;
        for (var k = 0; k < KD_TOWER_TIERS; k++)
        {
            var _i = _right ? (KD_TOWER_TIERS - 1 - k) : k;
            var _px = _x1 + k * (_pw + 3);
            draw_set_colour((_i < _floor) ? _col : KD_INV_INK);
            draw_rectangle(_px, _by + 14, _px + _pw, _by + 19, false);
        }
    }
    draw_set_halign(fa_left);
}

/// obj_game Draw GUI: the duel button / request window / duel bar (inventory style)
function kd_net_gui_draw(_mx, _my)
{
    if (!variable_global_exists("kd_net") || !global.kd_net.on) return;
    var _n = global.kd_net, _d = kd_duel();
    draw_set_font(KD_FONT_TEXT);
    var _red = make_colour_rgb(255, 90, 120);
    switch (_d.st)
    {
        case "":
            var _near = kd_net_near();
            if (_near != "") kd_net_btn(kd_duel_btn(), "DUEL  " + variable_struct_get(_n.others, _near).n, _red, _mx, _my);
            break;
        case "asked":
            kd_net_btn(kd_duel_btn(), "Waiting for " + _d.name + "...  CANCEL", KD_INV_DIM, _mx, _my);
            break;
        case "invited":
            // big and easy to read: a solid dark panel, the name in large white text, the rules + a yellow countdown
            draw_set_alpha(0.55); draw_set_colour(c_black); draw_rectangle(0, 0, 1280, 720, false); draw_set_alpha(1);
            var _ty = kd_net_window(400, 80, 880, 318, "DUEL REQUEST", _red, 1.1);
            draw_set_halign(fa_center);
            var _t = _d.name + " wants to duel you!";
            var _s = kd_fit_scale(_t, kd_ts(1.2), 440);
            draw_set_colour(c_black); draw_text_transformed(642, _ty + 8, _t, _s, _s, 0);
            draw_set_colour(c_white); draw_text_transformed(640, _ty + 6, _t, _s, _s, 0);
            var _ry = _ty + 12 + string_height("A") * _s;
            var _rt = "Tower race: first to the FLAG wins";
            var _s2 = kd_fit_scale(_rt, kd_ts(0.85), 440);
            draw_set_colour(c_black); draw_text_transformed(641, _ry + 1, _rt, _s2, _s2, 0);
            draw_set_colour(make_colour_rgb(200, 215, 235)); draw_text_transformed(640, _ry, _rt, _s2, _s2, 0);
            var _ct = string(max(0, ceil((_d.t - current_time) / 1000))) + "s to answer";
            var _cy = _ry + 6 + string_height("A") * _s2;
            draw_set_colour(c_black); draw_text_transformed(641, _cy + 1, _ct, _s2, _s2, 0);
            draw_set_colour(make_colour_rgb(255, 214, 90)); draw_text_transformed(640, _cy, _ct, _s2, _s2, 0);
            draw_set_halign(fa_left);
            kd_net_btn(kd_duel_yes(), "ACCEPT", KD_INV_GREEN, _mx, _my, 1.1);
            kd_net_btn(kd_duel_no(), "DECLINE", make_colour_rgb(255, 110, 110), _mx, _my, 1.1);
            break;
        case "on":
            // YOU (left)  vs  THEM (right): names, HP bars and how many floors each has climbed
            var _wy = kd_net_window(430, 72, 850, 176, "DUEL", _red);
            var _o = variable_struct_exists(_n.others, _d.who) ? variable_struct_get(_n.others, _d.who) : undefined;
            var _fr = is_struct(_o) ? clamp(_o.h / _o.hm, 0, 1) : 1;
            var _p = instance_find(obj_player, 0);
            var _mfr = (_p != noone) ? clamp(_p.hp / _p.hp_max, 0, 1) : 1;
            var _tw = (room == rm_duel_tower);
            var _mf = (_tw && _p != noone) ? kd_tower_tier(_p.y) : -1;
            var _of = (_tw && is_struct(_o)) ? kd_tower_tier(_o.dy) : -1;
            kd_net_duel_side(446, 610, _wy + 2, global.kd_name, _mfr, KD_INV_GREEN, false, _mf);
            kd_net_duel_side(670, 834, _wy + 2, _d.name, _fr, _red, true, _of);
            draw_set_font(KD_FONT_TITLE);
            draw_set_halign(fa_center);
            kd_glow_text(640, _wy + 6, "VS", KD_INV_YEL, kd_ts(0.7), 0.8, _red);
            draw_set_halign(fa_left);
            draw_set_font(KD_FONT_TEXT);
            if (global.kd_forfeit_t > 0) global.kd_forfeit_t -= 1;
            kd_net_btn(kd_forfeit_btn(), global.kd_forfeit_t > 0 ? "SURE? TAP" : "FORFEIT", global.kd_forfeit_t > 0 ? _red : KD_INV_DIM, _mx, _my);
            break;
    }
    draw_set_colour(c_white);
}

/// the room's name for the map title (+ how many are online)
function kd_net_room_title()
{
    var _t = "ONLINE";
    switch (room)
    {
        case rm_lobby:    _t = "KD LOBBY"; break;
        case rm_select:   _t = "CHARACTER LAB"; break;
        case rm_showcase: _t = "SHOWCASE HALL"; break;
        case rm_kl:       _t = "BUKIT BINTANG"; break;
        case rm_main:     _t = "KD LAB"; break;
        case rm_range:    _t = "SHOOTING RANGE"; break;
        case rm_rooftop:  _t = "ROOFTOP"; break;
        case rm_pond:     _t = "TAMAN NEON"; break;
        case rm_busstop:  _t = "HENTIAN BAS"; break;
    }
    return _t + kd_net_online_label();
}

/// (kd_gmap_draw) the other online players in this room: a light-blue dot each (your duel partner red)
function kd_net_map_dots(_x1, _y1, _sc, _dot)
{
    if (!variable_global_exists("kd_net") || !global.kd_net.on) return;
    var _n = global.kd_net, _ids = variable_struct_get_names(_n.others), _r = kd_net_room();
    var _foe = kd_net_duel_on() ? kd_duel().who : "";
    for (var i = 0; i < array_length(_ids); i++)
    {
        var _o = variable_struct_get(_n.others, _ids[i]);
        if (_o.fresh || !kd_net_seen(_ids[i], _o)) continue;
        draw_set_colour((_ids[i] == _foe) ? make_colour_rgb(255, 90, 120) : make_colour_rgb(150, 220, 255));
        draw_circle(_x1 + _o.dx * _sc, _y1 + (_o.dy - 12) * _sc, _dot + 1, false);
    }
}

/// (obj_bullet, my own shots) did this bullet reach my duel partner? Only the look: the damage is worked out
/// on their phone. The bullet stops on them with a hit spark and they flash red.
function kd_net_duel_foe_hit(_x, _y, _hs, _vs)
{
    if (!kd_net_duel_on()) return false;
    var _n = global.kd_net, _d = kd_duel();
    if (!variable_struct_exists(_n.others, _d.who)) return false;
    var _o = variable_struct_get(_n.others, _d.who);
    if (point_distance(_x, _y, _o.dx, _o.dy - 13) < 12 || point_distance(_x - _hs / 2, _y - _vs / 2, _o.dx, _o.dy - 13) < 12)
    {
        _o.flash = 8;
        kd_sfx_p(snd_hit, 1, 0.1, 0.5);
        return true;
    }
    return false;
}


// ---------------- DUEL TOWER (rm_duel_tower, obj_duel_tower) ----------------
/// is this other player shown here? Same room - and in the duel tower only your duel partner
function kd_net_seen(_id, _o)
{
    if (_o.r != kd_net_room()) return false;
    return (room != rm_duel_tower) || (_id == kd_duel().who);
}
/// your start side in the tower: the two players get opposite sides (decided by comparing ids)
function kd_tower_side_x()
{
    var _left = true;
    if (variable_global_exists("kd_net")) _left = (string(global.kd_net.id) < string(kd_duel().who));
    return _left ? 112 : room_width - 112;
}
/// which floor of the tower a y is on (0 = ground)
function kd_tower_tier(_y) { return clamp(floor((KD_TOWER_FLOOR0 * 32 - _y + 16) / (KD_TOWER_STEP * 32)), 0, KD_TOWER_TIERS); }
/// knocked out in the tower: full HP, dropped 2 floors back down
function kd_tower_knock(_p)
{
    var _k = max(0, kd_tower_tier(_p.y) - 2);
    with (_p)
    {
        x = kd_tower_side_x();
        y = (KD_TOWER_FLOOR0 - _k * KD_TOWER_STEP) * 32 - 1;
        vsp = 0;
        hp = hp_max;
    }
    kd_shake(8);
    kd_toast("Knocked out! Back down to " + ((_k == 0) ? "the ground floor" : "floor " + string(_k)), make_colour_rgb(255, 110, 110), true);
}
/// leave the tower (back to the room you came from)
function kd_tower_leave()
{
    if (room != rm_duel_tower) return;
    // your own weapons back (the tower gave you just the starter)
    if (variable_global_exists("kd_tower_bag") && is_array(global.kd_tower_bag))
    {
        global.kd_owned  = global.kd_tower_bag[0];
        global.kd_weapon = global.kd_tower_bag[1];
        global.kd_tower_bag = undefined;
    }
    with (obj_enemy) instance_destroy(id, false);
    var _r = variable_global_exists("kd_duel_back") ? global.kd_duel_back : rm_lobby;
    if (!room_exists(_r) || _r == rm_duel_tower) _r = rm_lobby;
    room_goto(_r);
}


// ---------------- SHARED ROBOTS in the duel tower ----------------
// The HOST (the player with the lower id) runs the real robots; they chase whichever of you is nearer.
// It sends their places every few steps ("rb"); the GUEST shows copies (puppets) that it can shoot -
// its hits go back to the host ("rh"). Every robot shot is sent to the guest too ("rs").
function kd_tower_net() { return room == rm_duel_tower && kd_net_duel_on(); }
function kd_tower_host() { return string(global.kd_net.id) < string(kd_duel().who); }
/// who a robot goes for: you, or (tower host) your duel partner if they're nearer
function kd_enemy_target(_me)
{
    var _p = instance_find(obj_player, 0);
    if (!kd_tower_net() || !kd_tower_host()) return _p;
    var _o = global.kd_net.others[$ kd_duel().who];
    if (!is_struct(_o) || _o.r != kd_net_room()) return _p;
    if (point_distance(_me.x, _me.y, _o.dx, _o.dy) < point_distance(_me.x, _me.y, _p.x, _p.y)) return { x : _o.dx, y : _o.dy, hsp : 0 };
    return _p;
}
/// (obj_duel_tower Step, host) send every robot's place + HP
function kd_tower_robot_send(_tw)
{
    var _l = [];
    with (obj_enemy)
    {
        if (!variable_instance_exists(id, "nid")) { _tw.nid_next += 1; nid = _tw.nid_next; }
        array_push(_l, [nid, kind, round(x), round(y), ceil(hp), hp_max, facing]);
    }
    kd_net_send({ t : "rb", to : kd_duel().who, l : _l });
}
/// (obj_duel_tower Step, guest) make the puppets match the host's list
function kd_tower_robot_apply()
{
    if (!variable_global_exists("kd_tower_rb") || !is_array(global.kd_tower_rb)) return;
    if (!variable_global_exists("kd_tower_dead") || !is_struct(global.kd_tower_dead)) global.kd_tower_dead = {};
    var _l = global.kd_tower_rb, _seen = {};
    global.kd_tower_rb = undefined;
    for (var i = 0; i < array_length(_l); i++)
    {
        var _e = _l[i], _k = string(_e[0]);
        _seen[$ _k] = true;
        if (variable_struct_exists(global.kd_tower_dead, _k)) continue;
        var _in = noone;
        with (obj_enemy) if (variable_instance_exists(id, "puppet") && nid == _e[0]) _in = id;
        if (_in == noone)
        {
            _in = kd_enemy_spawn(_e[1], _e[2], _e[3]);
            _in.puppet = true; _in.nid = _e[0];
        }
        _in.net_x = _e[2]; _in.net_y = _e[3];
        _in.hp_max = _e[5]; _in.hp = _e[4]; _in.hp_sent = _e[4]; _in.facing = _e[6];
    }
    with (obj_enemy) if (variable_instance_exists(id, "puppet") && !variable_struct_exists(_seen, string(nid))) hp = 0;   // gone on the host: blow up here too
}
/// (obj_enemy Step) a puppet: follows the host's numbers, reports our hits, still hurts us on touch
function kd_tower_puppet_step()
{
    if (hit_flash > 0) hit_flash -= 1;
    if (hp < hp_sent) { kd_net_send({ t : "rh", to : kd_duel().who, i : nid, d : hp_sent - hp }); hp_sent = hp; }
    if (ko > 0 || hp <= 0)
    {
        if (!variable_global_exists("kd_tower_dead") || !is_struct(global.kd_tower_dead)) global.kd_tower_dead = {};
        global.kd_tower_dead[$ string(nid)] = true;
        kd_enemy_die();
        return;
    }
    anim_t += 1;
    // the real AI runs for the look (propellers, poses, leaning) but never fires: the host's shots come over the net
    var _ox = x, _oy = y;
    atk_t = 999;
    if (variable_instance_exists(id, "rb_burst")) rb_burst = 0;
    kd_enemy_ai();                                   // (also: touching it hurts)
    atk_t = 999;
    if (variable_instance_exists(id, "net_x")) { x = lerp(_ox, net_x, 0.3); y = lerp(_oy, net_y, 0.3); }
}
/// (host) the guest hit robot _nid for _d
function kd_tower_robot_hurt(_nid, _d)
{
    with (obj_enemy) if (variable_instance_exists(id, "nid") && nid == _nid) { hp -= _d; hit_flash = 6; }
}
/// (obj_enemy_shot, first step) host: send the shot to the guest
function kd_tower_shot_relay()
{
    if (reflected || !kd_tower_net() || !kd_tower_host()) return;
    kd_net_send({ t : "rs", to : kd_duel().who, x : round(x), y : round(y), dir : dir, spd : spd, dmg : dmg, col : col, lob : lob, hv : hv, vv : vv });
}
