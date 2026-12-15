/// scr_kd_buffs - timed BUFFS and DEBUFFS on the player (icons: spr_buff_icons, 15 frames)
///
///   BUFFS   come from breaking crates (KD_CRATE_BUFF_CHANCE)      - green frame on the HUD
///   DEBUFFS come from getting hit by enemies (KD_HIT_DEBUFF_CHANCE) - red frame on the HUD
/// Getting the same one again just refreshes its timer. They show as a row of icons on the HUD
/// (next to the skill-tree bar) with a sweep timer; hover one to see what it does.
///
/// Stats they change (all multiply together, plus skills, items and your accessory):
///   dmg    damage you deal          (kd_dmg_mult, scr_kd_skills)
///   rate   fire rate                (kd_rate_mult)
///   speed  move / run speed         (kd_skills_apply)
///   taken  damage you take          (kd_player_damage, scr_kd_world)
///   hp     health per second (+ heal, - damage over time)

#macro KD_CRATE_BUFF_CHANCE   0.08    // a broken crate gives you a random buff (rare: buffs are permanent)
#macro KD_HIT_DEBUFF_CHANCE   0.15    // a hit from an enemy gives you a random debuff
#macro KD_BUFF_TIME           12      // seconds a buff lasts
#macro KD_DEBUFF_TIME         5       // seconds a debuff lasts

global.kd_buffs = [];                 // active: { id, t (steps left), max }

/// every buff / debuff: icon frame, name, what it does, good or bad, and its stats
function kd_buff_data()
{
    static d = [
        { name : "Crushed",     desc : "-25% damage",                 good : false, dmg : 0.75 },
        { name : "Hot Rounds",  desc : "+25% damage",                 good : true,  dmg : 1.25 },
        { name : "Nano Heal",   desc : "+3 health per second",        good : true,  hp : 3 },
        { name : "Exposed",     desc : "take +30% damage",            good : false, taken : 1.3 },
        { name : "Deadeye",     desc : "+15% damage, +15% fire rate", good : true,  dmg : 1.15, rate : 1.15 },
        { name : "Comms Boost", desc : "+20% speed",                  good : true,  speed : 1.2 },
        { name : "Hexed",       desc : "-25% speed",                  good : false, speed : 0.75 },
        { name : "Jammed",      desc : "-40% fire rate",              good : false, rate : 0.6 },
        { name : "Rapid Fire",  desc : "+35% fire rate",              good : true,  rate : 1.35 },
        { name : "Sharp Edge",  desc : "+25% damage",                 good : true,  dmg : 1.25 },
        { name : "Overheat",    desc : "-30% fire rate",              good : false, rate : 0.7 },
        { name : "Iron Plate",  desc : "take -35% damage",            good : true,  taken : 0.65 },
        { name : "Bleeding",    desc : "-2 health per second",        good : false, hp : -2 },
        { name : "Hard Hat",    desc : "take -20% damage",            good : true,  taken : 0.8 },
        { name : "Poison",      desc : "-3 health per second",        good : false, hp : -3 },
        // DRINKS from the bus stop vending machine (scr_kd_busstop): good, but they wear off (timed), drawn with
        // an existing icon
        { name : "Volt Fizz",   desc : "+20% speed",                  good : true,  speed : 1.2,  timed : true, icon : 5 },
        { name : "Lychee Rush", desc : "+25% fire rate",              good : true,  rate : 1.25,  timed : true, icon : 8 },
        { name : "Iron Tea",    desc : "take -20% damage",            good : true,  taken : 0.8,  timed : true, icon : 13 }
    ];
    return d;
}

/// give the player buff / debuff number _id for _secs seconds (again = refresh the timer)
function kd_buff_add(_id, _secs)
{
    var _all = kd_buff_data();
    var _b = _all[_id];
    var _steps = round(_secs * 60);
    var _found = false;
    for (var i = 0; i < array_length(global.kd_buffs); i++)
    {
        if (global.kd_buffs[i].id == _id) { global.kd_buffs[i].t = _steps; global.kd_buffs[i].max = _steps; global.kd_buffs[i].sq = 1.4; _found = true; }   // refreshed: pops again
    }
    if (!_found) array_push(global.kd_buffs, { id : _id, t : _steps, max : _steps, sq : 1.7, sv : 0 });   // sq = squash & stretch spring (pops in)
    kd_toast((_b.good ? "BUFF  " : "DEBUFF  ") + _b.name + ":  " + _b.desc + ((_b.good && !(_b[$ "timed"] ?? false)) ? "  (permanent)" : "  (" + string(_secs) + "s)"),
             _b.good ? make_colour_rgb(120, 236, 120) : make_colour_rgb(255, 110, 100), false, true);   // (compact)
    kd_sfx_p(_b.good ? snd_confirm : snd_hit, _b.good ? 1.2 : 0.8, 0.05, 0.6);
    with (obj_player) kd_skills_apply(id);           // speed changes apply now
}

/// steps left on buff / debuff number _id (0 = not active)
function kd_buff_left(_id)
{
    if (!variable_global_exists("kd_buffs")) return 0;
    for (var i = 0; i < array_length(global.kd_buffs); i++) if (global.kd_buffs[i].id == _id) return global.kd_buffs[i].t;
    return 0;
}
#macro KD_BUFF_POISON 14              // the Poison debuff's number (kd_buff_data)

/// a random good one / bad one
function kd_buff_random_good()
{
    var _d = kd_buff_data(), _ids = [];
    for (var i = 0; i < array_length(_d); i++) if (_d[i].good && !(_d[i][$ "timed"] ?? false)) array_push(_ids, i);   // (not the drinks)
    kd_buff_add(_ids[irandom(array_length(_ids) - 1)], KD_BUFF_TIME);
}
function kd_buff_random_bad()
{
    var _d = kd_buff_data(), _ids = [];
    for (var i = 0; i < array_length(_d); i++) if (!_d[i].good) array_push(_ids, i);
    kd_buff_add(_ids[irandom(array_length(_ids) - 1)], KD_DEBUFF_TIME);
}

/// the combined multiplier of a stat ("dmg", "rate", "speed", "taken") from everything active
function kd_buff_mult(_stat)
{
    if (!variable_global_exists("kd_buffs")) return 1;
    var _m = 1, _d = kd_buff_data();
    for (var i = 0; i < array_length(global.kd_buffs); i++)
    {
        var _b = _d[global.kd_buffs[i].id];
        if (variable_struct_exists(_b, _stat)) _m *= variable_struct_get(_b, _stat);
    }
    return _m;
}

/// (obj_game Step) count down; heal / hurt over time twice a second; drop the finished ones
function kd_buff_step()
{
    if (!variable_global_exists("kd_buffs") || array_length(global.kd_buffs) == 0) return;
    if (global.ui_block) return;                                   // paused in menus
    var _d = kd_buff_data(), _changed = false;
    for (var i = array_length(global.kd_buffs) - 1; i >= 0; i--)
    {
        var _a = global.kd_buffs[i];
        var _b = _d[_a.id];
        if (!_b.good || (_b[$ "timed"] ?? false)) _a.t -= 1;        // BUFFS are permanent - only debuffs (and drinks) wear off
        _a.sv = (_a.sv + (1 - _a.sq) * 0.28) * 0.68;                  // the squash & stretch settles with a wobble
        _a.sq += _a.sv;
        if (variable_struct_exists(_b, "hp") && (_b.good ? global.kd_frame : _a.t) mod 30 == 0)
        {
            with (obj_player)
            {
                if (_b.hp > 0) hp = min(hp_max, hp + _b.hp / 2);
                else hp = max(1, hp + _b.hp / 2);                   // damage over time never finishes you off
            }
        }
        if (_a.t <= 0) { array_delete(global.kd_buffs, i, 1); _changed = true; }
    }
    if (_changed) with (obj_player) kd_skills_apply(id);
}

/// (Draw GUI) the row of active icons from (_x, _y): big icons with a white outline, a grey bar that
/// fills from the top as the time runs out, squash & stretch when they pop in; hover one for its info
function kd_buff_hud(_x, _y, _mx, _my)
{
    if (!variable_global_exists("kd_buffs") || array_length(global.kd_buffs) == 0) return;
    var _d = kd_buff_data(), _sc = 2, _sz = 22 * _sc, _gap = 8, _tip = -1;
    for (var i = 0; i < array_length(global.kd_buffs); i++)
    {
        var _a = global.kd_buffs[i], _b = _d[_a.id];
        var _cx = _x + i * (_sz + _gap) + _sz / 2, _cy = _y + _sz / 2;
        var _sq = variable_struct_exists(_a, "sq") ? _a.sq : 1;
        var _xs = _sc * (2 - _sq), _ys = _sc * _sq;                    // stretch tall = thinner, squash = wider
        var _blink = (_a.t < 120) && ((_a.t div 8) mod 2 == 0);
        var _al = _blink ? 0.5 : 1;
        // (no extra outline: the icon art already has its own white border)
        draw_sprite_ext(spr_buff_icons, _d[_a.id][$ "icon"] ?? _a.id, _cx, _cy, _xs, _ys, 0, c_white, _al);
        // time used up: a grey bar coming down from the top
        var _used = 1 - _a.t / max(1, _a.max);
        if (_used > 0)
        {
            var _hw = 10 * _xs, _hh = 10 * _ys;                         // the icon's art is 20 px inside its 22 px frame
            draw_set_alpha(0.6);
            draw_set_colour(make_colour_rgb(40, 40, 48));
            draw_rectangle(_cx - _hw, _cy - _hh, _cx + _hw - 1, _cy - _hh + 2 * _hh * _used, false);
            draw_set_alpha(1);
        }
        // seconds left (not on a permanent buff)
        if (!kd_buff_data()[_a.id].good)
        {
        draw_set_font(KD_FONT_TEXT);
        draw_set_halign(fa_right);
        draw_set_valign(fa_bottom);
        draw_set_colour(c_black);
        draw_text_transformed(_cx + _sz / 2 + 1, _cy + _sz / 2 + 3, string(ceil(_a.t / 60)), 0.7, 0.7, 0);
        draw_set_colour(c_white);
        draw_text_transformed(_cx + _sz / 2, _cy + _sz / 2 + 2, string(ceil(_a.t / 60)), 0.7, 0.7, 0);
        }
        if (point_in_rectangle(_mx, _my, _cx - _sz / 2, _cy - _sz / 2, _cx + _sz / 2, _cy + _sz / 2)) _tip = i;
    }
    // hover tooltip
    if (_tip >= 0)
    {
        var _b2 = _d[global.kd_buffs[_tip].id];
        var _tx = _x + _tip * (_sz + _gap), _ty = _y + _sz + 10;
        draw_set_halign(fa_left);
        draw_set_valign(fa_top);
        var _w = max(string_width(_b2.name), string_width(_b2.desc)) * 0.7 + 20;
        kd_hud_frame(_tx, _ty, _tx + _w, _ty + 42, _b2.good ? make_colour_rgb(110, 236, 120) : make_colour_rgb(255, 90, 90));
        draw_set_colour(_b2.good ? make_colour_rgb(150, 255, 150) : make_colour_rgb(255, 140, 130));
        draw_text_transformed(_tx + 10, _ty + 6, _b2.name, kd_ts(0.7), kd_ts(0.7), 0);
        draw_set_colour(KD_HUD_TEXT);
        draw_text_transformed(_tx + 10, _ty + 23, _b2.desc, kd_ts(0.62), kd_ts(0.62), 0);
    }
    draw_set_halign(fa_left);
    draw_set_valign(fa_top);
    draw_set_colour(c_white);
}