/// scr_kd_tutorial - BYTE, the guide bot (spr_guide_bot, obj_guide): a step-by-step tutorial in the first room.
///
///   It greets you in the dialogue box, then gives ONE task at a time in a small panel next to it
///   (walk, jump, dash, shoot, switch weapon, grenade, shield, bag, skills, close). Each task ticks off
///   the moment you actually do it. While it runs, no new robots spawn and you can't be hurt.
///   F1 = skip it (or replay it later in a generated room). Finishing / skipping is saved (kd_save.ini).
///
/// obj_room_gen starts it in room 1 if it's not done yet (kd_tut_start). obj_guide runs kd_tut_update.

#macro KD_TUT_FILE "kd_save.ini"
global.kd_tut = undefined;          // the running tutorial: { step, t, wait, started, base : {...} }

/// every task: what BYTE says, the keys to show, and the check (kd_tut_check)
function kd_tut_steps()
{
    static s = [
        { key : "move",     say : "Let's stretch those legs. Walk around!",                 keys : ["A", "D"] },
        { key : "jump",     say : "Now hop! Jump with SPACE.",                              keys : ["SPACE"] },
        { key : "dash",     say : "Quick dodge: DASH with R.",                              keys : ["R"] },
        { key : "shoot",    say : "Aim with the mouse and SHOOT.",                          keys : ["LEFT CLICK"] },
        { key : "switch",   say : "Swap weapons with the mouse wheel or 1-8.",             keys : ["WHEEL", "1-8"] },
        { key : "grenade",  say : "Lob a grenade with G. Boom!",                            keys : ["G"] },
        { key : "shield",   say : "Raise your SHIELD with F - it blocks hits.",             keys : ["F"] },
        { key : "bag",      say : "Open your BAG: gear, stats and what you wear.",          keys : ["I"] },
        { key : "skills",   say : "Now the SKILLS tab - spend chips on upgrades.",          keys : ["K"] },
        { key : "close",    say : "Close the menu and get back out there.",                 keys : ["ESC"] }
    ];
    return s;
}

function kd_tut_active() { return variable_global_exists("kd_tut") && is_struct(global.kd_tut); }
function kd_tut_saved()
{
    ini_open(KD_TUT_FILE);
    var _d = ini_read_real("tutorial", "done", 0);
    ini_close();
    return _d == 1;
}
function kd_tut_save_done()
{
    ini_open(KD_TUT_FILE);
    ini_write_real("tutorial", "done", 1);
    ini_close();
}

/// start (or replay) the tutorial: BYTE flies in next to you and says hi
function kd_tut_start()
{
    var _p = instance_find(obj_player, 0);
    if (_p == noone) return;
    with (obj_guide) instance_destroy();
    global.kd_tip = undefined;                            // (a tip in progress gives way to the tutorial)
    instance_create_depth(_p.x - 40, _p.y - 70, -60, obj_guide);
    global.kd_tut = { step : 0, t : 0, wait : 0, started : false, base : {} };
    kd_dlg_open("BYTE", [
        "Beep boop! Hi builder, I'm BYTE - your guide bot.",
        "I'll show you the basics, one thing at a time. Just do what I say!",
        "(Already know all this? Press F1 any time to skip.)"
    ], function() { if (kd_tut_active()) { global.kd_tut.started = true; kd_tut_begin_step(); } });
}

/// remember what things were like when a task starts (so we can tell when you did it)
function kd_tut_begin_step()
{
    var _p = instance_find(obj_player, 0);
    global.kd_tut.t = 0;
    global.kd_tut.base = {
        x      : (_p != noone) ? _p.x : 0,
        weapon : global.kd_weapon,
        nades  : global.kd_grenades
    };
}

/// has the current task been done?
function kd_tut_check(_key)
{
    var _p = instance_find(obj_player, 0);
    if (_p == noone) return false;
    var _b = global.kd_tut.base;
    var _g = instance_find(obj_game, 0);
    switch (_key)
    {
        case "move":    return abs(_p.x - _b.x) > 64;
        case "jump":    return !_p.on_ground && _p.vsp < -1;
        case "dash":    return _p.dash_cool > 0;
        case "shoot":   return mouse_check_button_pressed(mb_left) && !global.ui_block && global.kd_weapon_out;
        case "switch":  return global.kd_weapon != _b.weapon || array_length(global.kd_owned) < 2;      // (only one gun: skip)
        case "grenade": return global.kd_grenades < _b.nades || _b.nades <= 0;                          // (none left: skip)
        case "shield":  return _p.shield_cd > 0;
        case "bag":     return _g != noone && _g.skills_open && _g.inv_tab == 0;
        case "skills":  return _g != noone && _g.skills_open && _g.inv_tab == 1;
        case "close":   return _g != noone && !_g.skills_open;
    }
    return false;
}

/// (obj_guide Step) check the task; when it's done: a cheer, a short pause, then the next one
function kd_tut_update()
{
    if (!kd_tut_active()) return;
    var _tu = global.kd_tut;
    if (kd_key_pressed(vk_f1) && !kd_dlg_active()) { kd_tut_skip(); return; }
    if (!_tu.started) return;
    _tu.t += 1;
    var _steps = kd_tut_steps();
    if (_tu.wait > 0)
    {
        _tu.wait -= 1;
        if (_tu.wait == 0)
        {
            _tu.step += 1;
            if (_tu.step >= array_length(_steps)) { kd_tut_finish(); return; }
            kd_tut_begin_step();
        }
        return;
    }
    if (_tu.t > 6 && kd_tut_check(_steps[_tu.step].key))
    {
        _tu.wait = 40;                                                  // a moment to see the tick
        kd_sfx(snd_confirm, 0.05, 0.6);
        with (obj_guide) { happy = 1; }
    }
}

function kd_tut_finish()
{
    global.kd_tut.started = false;
    kd_tut_save_done();
    kd_dlg_open("BYTE", [
        "You're a natural, builder!",
        "Now destroy the robots. When they're all gone the DOORS unlock - clear every room on the floor and the PORTAL opens. Press M for the map.",
        "Press E to talk to people and pick things up. Good luck out there!"
    ], function() { global.kd_tut = undefined; with (obj_guide) leaving = true; });
}

function kd_tut_skip()
{
    kd_tut_save_done();
    global.kd_tut = undefined;
    with (obj_guide) leaving = true;
    kd_toast("Tutorial skipped  (F1 in a room to replay it)", make_colour_rgb(78, 214, 200));
}

// ---------------------------------------------------------------- the task panel (minimal, like the inventory)
/// a key chip: outlined in teal, its name inside
function kd_tut_key(_x, _y, _txt)
{
    var _w = string_width(_txt) * 0.7 + 14;
    draw_set_colour(make_colour_rgb(11, 12, 18));
    draw_rectangle(_x, _y, _x + _w, _y + 20, false);
    draw_set_colour(make_colour_rgb(78, 214, 200));
    draw_rectangle(_x, _y, _x + _w, _y + 20, true);
    draw_set_halign(fa_center);
    draw_set_valign(fa_middle);
    draw_text_transformed(_x + _w / 2, _y + 11, _txt, kd_ts(0.7), kd_ts(0.7), 0);
    draw_set_halign(fa_left);
    draw_set_valign(fa_top);
    return _w;
}

/// the panel BYTE shows (tutorial tasks + tips): a header (_head, e.g. "TRY IT" / "TIP"), a note in pink (_note,
/// e.g. "3 / 10"), what BYTE says (CAPITAL words in yellow), the keys as chips - or a big tick when _done.
/// _pips / _pips_done = progress dots along the bottom (0 = none). (_cx, _y2) = its bottom middle.
function kd_guide_panel(_cx, _y2, _a, _head, _note, _say, _keys, _done, _pips, _pips_done, _hint = "F1 skip")
{
    var _teal = make_colour_rgb(78, 214, 200), _pink = make_colour_rgb(240, 96, 124), _ok = make_colour_rgb(110, 236, 120);
    draw_set_font(KD_FONT_TEXT);
    var _w = max(260, string_width(_say) * 0.8 + 32), _h = 76;
    var _x1 = round(clamp(_cx - _w / 2, 8, 1272 - _w)), _x2 = _x1 + _w;
    var _y1 = round(clamp(_y2 - _h, 8, 712 - _h)); _y2 = _y1 + _h;
    // glass + a glowing line on top
    draw_set_alpha(0.9 * _a);
    draw_set_colour(make_colour_rgb(22, 24, 34));
    draw_rectangle(_x1, _y1, _x2, _y2, false);
    draw_set_alpha(_a);
    kd_glow_line(_x1, _y1, _x2, _done ? _ok : _teal);
    // header + note, hint on the right
    draw_set_halign(fa_left);
    draw_set_valign(fa_top);
    draw_set_colour(_done ? _ok : _teal);
    draw_text_transformed(_x1 + 12, _y1 + 8, _done ? "NICE!" : _head, kd_ts(0.7), kd_ts(0.7), 0);
    draw_set_colour(_pink);
    draw_text_transformed(_x1 + 70, _y1 + 8, _note, kd_ts(0.7), kd_ts(0.7), 0);
    draw_set_halign(fa_right);
    draw_set_colour(make_colour_rgb(88, 94, 114));
    draw_text_transformed(_x2 - 10, _y1 + 8, _hint, kd_ts(0.6), kd_ts(0.6), 0);
    draw_set_halign(fa_left);
    // what to do: word by word - action / key words (CAPITALS, numbers) in bright yellow, the rest light grey, shadowed
    var _wx = _x1 + 12, _wy = _y1 + 26, _sc = 0.8;
    var _words = string_split(_say, " ");
    for (var i = 0; i < array_length(_words); i++)
    {
        var _wd = _words[i];
        var _wc = kd_word_colour(_wd);                                   // same colours as the dialogue (scr_kd_dialog)
        var _letters = string_lettersdigits(_wd);
        if (_wc == -1 && string_length(_letters) == 1 && string_upper(_letters) == _letters && string_lower(_letters) != _letters) _wc = make_colour_rgb(255, 214, 90);   // single key letters (R, G, E)
        draw_set_colour(c_black);
        draw_text_transformed(_wx + 1, _wy + 1, _wd, _sc, _sc, 0);
        draw_set_colour((_wc != -1) ? _wc : make_colour_rgb(196, 202, 218));
        draw_text_transformed(_wx, _wy, _wd, _sc, _sc, 0);
        _wx += string_width(_wd + " ") * _sc;
    }
    // the keys (or a tick)
    var _kx = _x1 + 12;
    if (_done)
    {
        draw_set_colour(_ok);
        draw_line_width(_kx, _y1 + 58, _kx + 6, _y1 + 64, 3);
        draw_line_width(_kx + 6, _y1 + 64, _kx + 18, _y1 + 50, 3);
    }
    else for (var i = 0; i < array_length(_keys); i++) _kx += kd_tut_key(_kx, _y1 + 48, _keys[i]) + 6;
    // progress pips along the bottom
    for (var i = 0; i < _pips; i++)
    {
        draw_set_colour((i < _pips_done) ? _teal : make_colour_rgb(52, 58, 74));
        draw_rectangle(_x2 - 12 - (_pips - i) * 9, _y2 - 10, _x2 - 12 - (_pips - i) * 9 + 5, _y2 - 7, false);
    }
    draw_set_alpha(1);
    draw_set_colour(c_white);
}

/// the tutorial's panel: "TRY IT  3 / 10" + the task
function kd_tut_panel_draw(_cx, _y2, _a)
{
    if (!kd_tut_active() || !global.kd_tut.started || _a <= 0.01) return;
    var _tu = global.kd_tut;
    var _steps = kd_tut_steps();
    var _s = _steps[min(_tu.step, array_length(_steps) - 1)];
    var _done = (_tu.wait > 0);
    kd_guide_panel(_cx, _y2, _a, "TRY IT", string(_tu.step + 1) + " / " + string(array_length(_steps)), _s.say, _s.keys, _done,
                   array_length(_steps), _tu.step + (_done ? 1 : 0));
}

// ================================================================ TIPS: BYTE comes back the first time you go to pick
// something up (a weapon, gear, a buff, an item, a key), says how, cheers when you've got it, then flies off.
// Each tip shows ONCE (remembered in kd_save.ini, section "tips").
global.kd_tip = undefined;          // { id, say, keys, target, t, wait }

function kd_tip_active() { return variable_global_exists("kd_tip") && is_struct(global.kd_tip); }
function kd_tip_seen(_id)
{
    ini_open(KD_TUT_FILE);
    var _v = ini_read_real("tips", _id, 0);
    ini_close();
    return _v == 1;
}
function kd_tip_mark(_id)
{
    ini_open(KD_TUT_FILE);
    ini_write_real("tips", _id, 1);
    ini_close();
}

/// BYTE flies in with a tip about _target (an instance). Not during the tutorial / another tip, and only once per id.
function kd_tip_show(_id, _say, _keys, _target)
{
    if (is_string(_say)) _say = kd_keys_txt(_say);
    if (kd_tut_active() || kd_tip_active() || kd_tip_seen(_id)) return;
    var _p = instance_find(obj_player, 0);
    if (_p == noone) return;
    kd_tip_mark(_id);
    global.kd_tip = { id : _id, say : _say, keys : _keys, target : _target, t : 0, wait : 0 };
    if (!instance_exists(obj_guide)) instance_create_depth(_p.x - 40, _p.y - 70, -60, obj_guide);
    else with (obj_guide) { leaving = false; alpha = max(alpha, 0.4); }
    kd_sfx(snd_ui_open, 0.05, 0.6);
}

/// (obj_game Step) are you next to something to pick up you haven't had a tip about? -> BYTE comes to help
function kd_tip_scan()
{
    if (kd_tut_active() || kd_tip_active() || global.ui_block) return;
    var _p = instance_find(obj_player, 0);
    if (_p == noone) return;
    var _near = function(_p, _obj, _r)
    {
        var _n = noone, _best = _r;
        with (_obj)
        {
            if (object_index == obj_gun && equipped) continue;       // (the gun in your hands)
            var _d = point_distance(_p.x, _p.y - 10, x, y);
            if (_d < _best) { _best = _d; _n = id; }
        }
        return _n;
    };
    var _i;
    _i = _near(_p, obj_gun, 48);         if (_i != noone) { kd_tip_show("gun",  "A weapon! Press E to PICK it UP.", ["E"], _i); return; }
    _i = _near(_p, obj_acc_pickup, 48);  if (_i != noone) { kd_tip_show("gear", "Gear! Press E to WEAR it - your old one goes in your BAG.", ["E", "I"], _i); return; }
    _i = _near(_p, obj_buff_pickup, 56); if (_i != noone) { kd_tip_show("buff", "A buff! Just WALK into it to power up.", ["A", "D"], _i); return; }
    _i = _near(_p, obj_item, 56);        if (_i != noone) { kd_tip_show("item", "Loot! WALK into items to grab them.", ["A", "D"], _i); return; }
    _i = _near(_p, obj_key_pickup, 64);  if (_i != noone) { kd_tip_show("key",  "A KEY! Grab it - it opens a SEALED door.", ["A", "D"], _i); return; }
}

/// (obj_guide Step) the tip is done once the thing is picked up (it's gone) -> cheer, then fly off. Gives up after 12 s.
function kd_tip_update()
{
    if (!kd_tip_active()) return;
    var _tp = global.kd_tip;
    _tp.t += 1;
    if (_tp.wait > 0)
    {
        _tp.wait -= 1;
        if (_tp.wait == 0) { global.kd_tip = undefined; with (obj_guide) leaving = true; }
        return;
    }
    var _got = !instance_exists(_tp.target);
    if (!_got && _tp.id == "gun") _got = _tp.target.equipped;
    if (_got)
    {
        _tp.wait = 45;
        kd_sfx(snd_confirm, 0.05, 0.6);
        with (obj_guide) happy = 1;
    }
    else if (_tp.t > 60 * 12) { global.kd_tip = undefined; with (obj_guide) leaving = true; }   // you walked off: BYTE goes too
}

/// the tip's panel: "TIP" + what to do
function kd_tip_panel_draw(_cx, _y2, _a)
{
    if (!kd_tip_active() || _a <= 0.01) return;
    var _tp = global.kd_tip;
    kd_guide_panel(_cx, _y2, _a, "TIP", "", _tp.say, _tp.keys, _tp.wait > 0, 0, 0, "BYTE");
}
