/// NEON DUNGEON - a Neon Abyss style run.
///
///   Training Range -> the neon portal -> a RANDOM run of 7-9 rooms (kd_run_plan):
///       it opens with a fight and ends with the BOSS; fights, treasure rooms and one shop are shuffled in between.
///   Every fight arena gets freshly generated platforms (kd_arena_generate) and sometimes a second wave.
///   Fight arenas lock until every enemy is down. Enemies drop coins.
///   Items stack (take Bouncy Code twice = 2 bounces). They last until the run ends.
///   Die -> back to the range with chips for the skill tree.  Beat the boss -> +15 chips.
///
/// Enemies are children of obj_kd_npc, so every weapon, burn, freeze and shock already works on them.

#macro KD_FLOOR_Y 208

// ================================================================ the run
function kd_run_active()
{
    return variable_global_exists("kd_run") && is_struct(global.kd_run);
}

/// a new room order for every run: fight first, boss last, 3-4 more fights + 1-2 treasure rooms + 1 shop in between.
/// Rules: no two calm rooms in a row, no more than 3 fights in a row, the shop never in the first 3 rooms.
function kd_run_plan()
{
    repeat (40)
    {
        var _mid = [];
        repeat (3 + irandom(1)) array_push(_mid, "fight");
        repeat (1 + irandom(1)) array_push(_mid, "treasure");
        array_push(_mid, "shop");
        for (var _i = array_length(_mid) - 1; _i > 0; _i--)
        {
            var _j = irandom(_i);
            var _t = _mid[_i];
            _mid[_i] = _mid[_j];
            _mid[_j] = _t;
        }
        var _plan = ["fight"];
        for (var _m = 0; _m < array_length(_mid); _m++) array_push(_plan, _mid[_m]);
        array_push(_plan, "boss");
        var _ok = true;
        var _streak = 1;
        for (var _k = 1; _k < array_length(_plan); _k++)
        {
            var _calm      = (_plan[_k] == "treasure" || _plan[_k] == "shop");
            var _prev_calm = (_plan[_k - 1] == "treasure" || _plan[_k - 1] == "shop");
            if (_calm && _prev_calm) _ok = false;
            if (_plan[_k] == "shop" && _k < 3) _ok = false;
            if (_plan[_k] == "fight") _streak += 1; else _streak = 0;
            if (_streak > 3) _ok = false;
        }
        if (_ok) return _plan;
    }
    return ["fight", "fight", "treasure", "fight", "shop", "fight", "boss"];
}

function kd_run_start()
{
    randomize();            // a different dungeon every time
    global.kd_run = {
        plan  : kd_run_plan(),
        idx   : 0,
        coins : 0,
        items : {},
        kills : 0,
        hp    : -1
    };
    // items bought in the KD Item Shop come with you
    var _b = kd_backpack();
    var _names = variable_struct_get_names(_b);
    if (array_length(_names) > 0)
    {
        for (var _i = 0; _i < array_length(_names); _i++) variable_struct_set(global.kd_run.items, _names[_i], variable_struct_get(_b, _names[_i]));
        global.kd_backpack = {};
        kd_toast("Backpack unpacked: " + string(array_length(_names)) + " item type(s) ready for this run", make_colour_rgb(64, 226, 110));
    }
}

/// 1.0 in the first arena, a bit tougher in each one after
function kd_run_level()
{
    if (!kd_run_active()) return 1;
    return 1 + 0.12 * global.kd_run.idx;
}

/// walk through the exit: next arena (the room restarts and builds a new layout)
function kd_run_next()
{
    if (!kd_run_active()) return;
    if (instance_exists(obj_player)) global.kd_run.hp = obj_player.hp;
    global.kd_run.idx += 1;
    kd_sfx(snd_door, 0.03);
    room_restart();
}

/// the run is over: back to the Training Range with chips
function kd_run_end(_win)
{
    if (!kd_run_active()) return;
    var _r = global.kd_run;
    var _chips = _win ? 15 : max(1, _r.idx * 2);
    kd_chips_add(_chips);
    if (_win)
    {
        kd_toast("DUNGEON CLEARED!  +" + string(_chips) + " chips  (" + string(_r.kills) + " enemies down)", make_colour_rgb(255, 214, 90));
        kd_sfx(snd_levelup, 0);
    }
    else
    {
        kd_toast("You fell in arena " + string(_r.idx + 1) + ".  +" + string(_chips) + " chips - spend them with K", make_colour_rgb(255, 110, 110));
        kd_sfx(snd_ui_close);
    }
    global.kd_run = undefined;
    global.kd_prev_room = rm_dungeon;
    room_goto(rm_range);
}

// ================================================================ items (they stack)
function kd_run_items()
{
    static _defs = [
        { key : "hollow",   name : "Hollow Points", desc : "+20% damage.",                           icon : 0, col : make_colour_rgb(255, 214, 90)  },
        { key : "overclock",name : "Overclock",     desc : "Shoot 15% faster.",                      icon : 1, col : make_colour_rgb(255, 214, 90)  },
        { key : "bouncy",   name : "Bouncy Code",   desc : "Bullets bounce off walls one more time.",icon : 2, col : make_colour_rgb(255, 84, 170)  },
        { key : "multi",    name : "Multithread",   desc : "Every shot fires one more bullet.",      icon : 3, col : make_colour_rgb(90, 236, 250)  },
        { key : "bigdata",  name : "Big Data",      desc : "Bigger bullets that pierce one more enemy.", icon : 4, col : make_colour_rgb(110, 170, 255) },
        { key : "fire",     name : "Hot Fix",       desc : "Hits can set enemies on fire.",          icon : 5, col : make_colour_rgb(255, 150, 60)  },
        { key : "cryo",     name : "Cold Cache",    desc : "Hits can freeze enemies.",               icon : 6, col : make_colour_rgb(170, 240, 255) },
        { key : "heap",     name : "Heap Memory",   desc : "+25 max health.",                        icon : 7, col : make_colour_rgb(110, 240, 130) },
        { key : "coffee",   name : "Kopi O",        desc : "Move 10% faster.",                       icon : 8, col : make_colour_rgb(220, 170, 120) },
        { key : "pet",      name : "Bug Pet",       desc : "A little bug flies with you and shoots enemies.", icon : 9, col : make_colour_rgb(110, 240, 130) },
        // robot pets (each copy adds another robot)
        { key : "laserbot", name : "Laser Bot",     desc : "Robot pet: zaps the nearest enemy with a laser.",        icon : 10, col : make_colour_rgb(255, 84, 170) },
        { key : "shieldbot",name : "Shield Bot",    desc : "Robot pet: circles you and blocks enemy bullets.",       icon : 11, col : make_colour_rgb(90, 236, 250) },
        { key : "rocketbot",name : "Rocket Bot",    desc : "Robot pet: fires homing mini rockets.",                  icon : 12, col : make_colour_rgb(255, 150, 60) },
        { key : "coinbot",  name : "Coin Bot",      desc : "Robot pet: fetches coins for you from anywhere.",       icon : 13, col : make_colour_rgb(255, 214, 60) }
    ];
    return _defs;
}

function kd_run_item_def(_key)
{
    var _d = kd_run_items();
    for (var _i = 0; _i < array_length(_d); _i++) if (_d[_i].key == _key) return _d[_i];
    return _d[0];
}

/// how many of an item you hold this run (0 outside a run)
function kd_item_count(_key)
{
    if (!kd_run_active()) return 0;
    var _it = global.kd_run.items;
    return variable_struct_exists(_it, _key) ? variable_struct_get(_it, _key) : 0;
}

function kd_item_give(_key)
{
    if (!kd_run_active()) return;
    var _d = kd_run_item_def(_key);
    variable_struct_set(global.kd_run.items, _key, kd_item_count(_key) + 1);
    var _n = kd_item_count(_key);
    kd_toast(_d.name + ((_n > 1) ? "  x" + string(_n) : "") + "  -  " + _d.desc, _d.col);
    kd_sfx(snd_levelup, 0);
    with (obj_player)
    {
        kd_skills_apply(id);
        kd_vfx_powerup(id);
    }
    kd_pets_sync();
}

function kd_item_random()
{
    var _d = kd_run_items();
    return _d[irandom(array_length(_d) - 1)].key;
}

/// pets: one per pet item (Bug Pet + the four robots); they line up behind you
function kd_pet_kinds() { return ["pet", "laserbot", "shieldbot", "rocketbot", "coinbot"]; }

// ---------- robot pets FOUND in generated rooms (asleep on the floor; E wakes them and they follow you) ----------
#macro KD_PET_LUCK      20     // % chance a room has a sleeping robot pet (+3 per room deeper, up to 45)
#macro KD_PET_LUCK_TWO   5     // % of those lucky rooms that have two

/// the pets you've woken up this game (kinds) - they follow you from room to room
function kd_found_pets()
{
    if (!variable_global_exists("kd_found_pets") || !is_array(global.kd_found_pets)) global.kd_found_pets = [];
    return global.kd_found_pets;
}
function kd_found_pet_count(_kind)
{
    var _l = kd_found_pets(), _n = 0;
    for (var i = 0; i < array_length(_l); i++) if (_l[i] == _kind) _n += 1;
    return _n;
}
function kd_tame_pet_count()
{
    var _n = 0;
    with (obj_pet) if (!wild) _n += 1;
    return _n;
}
/// roll the room's luck: how many pets sleep here (0, 1 or 2) - ALWAYS rolls the same number of randoms
/// so the rest of the seeded room stays the same
function kd_pet_luck_count()
{
    var _r1 = irandom(99), _r2 = irandom(99);
    var _ch = min(45, KD_PET_LUCK + (global.kd_gen_rooms - 1) * 3);
    if (_r1 >= _ch) return 0;
    return (_r2 < KD_PET_LUCK_TWO) ? 2 : 1;
}
/// which pet: common ones more often, the shield bot is the rare lucky find
function kd_pet_luck_kind()
{
    var _r = irandom(99);
    if (_r < 30) return "pet";          // Bug Pet       30%
    if (_r < 55) return "coinbot";      // Coin Bot      25%
    if (_r < 75) return "laserbot";     // Laser Bot     20%
    if (_r < 92) return "rocketbot";    // Rocket Bot    17%
    return "shieldbot";                 // Shield Bot     8%
}
function kd_pet_name(_kind)
{
    switch (_kind)
    {
        case "pet":       return "BUG PET";
        case "laserbot":  return "LASER BOT";
        case "shieldbot": return "SHIELD BOT";
        case "rocketbot": return "ROCKET BOT";
        case "coinbot":   return "COIN BOT";
    }
    return "ROBOT PET";
}

function kd_pets_sync()
{
    if (!instance_exists(obj_player)) return;
    var _p = instance_find(obj_player, 0);
    var _kinds = kd_pet_kinds();
    for (var _k = 0; _k < array_length(_kinds); _k++)
    {
        var _kind = _kinds[_k];
        var _have = 0;
        with (obj_pet) if (kind == _kind && !wild) _have += 1;
        repeat (kd_item_count(_kind) + ((kd_companion() == _kind) ? 1 : 0) + kd_found_pet_count(_kind) - _have)   // run items + Pet Bay companion + pets found in rooms
        {
            var _pet = instance_create_depth(_p.x, _p.y - 30, -3, obj_pet);
            _pet.kind = _kind;
            _pet.idx  = kd_tame_pet_count() - 1;
            if (_kind == "shieldbot") _pet.orbit = random(360);
        }
    }
}

/// robot pet weapons: damage every enemy close to a point (never hurts the player)
function kd_pet_blast(_x, _y, _r, _dmg)
{
    with (obj_enemy)
    {
        if (point_distance(_x, _y, x, y - 13 * scale) <= _r + 6 * scale)
            kd_npc_hit(id, point_direction(_x, _y, x, y), 3, "", _dmg);
    }
    var _f = instance_create_depth(_x, _y, -20, obj_kd_fx);
    _f.kind = "boom";
    _f.r    = _r;
    _f.life = 14;
    kd_shake(2);
    kd_sfx_p(snd_land, 1.2, 0.1, 0.5);
}

// ================================================================ arenas
/// platforms for a 480 x 240 arena: [x, y, width, height].
/// The player jumps about 24 px, so every level is 22 px above the last:
///   level 1 = a block standing on the floor (y 186, 22 high), level 2 / 3 = thin platforms at y 164 / 142
function kd_boss_layouts()
{
    return [
        [[60, 186, 60, 22], [360, 186, 60, 22], [130, 164, 50, 6], [300, 164, 50, 6]],
        [[40, 186, 50, 22], [390, 186, 50, 22], [190, 164, 100, 6]],
        [[70, 186, 70, 22], [340, 186, 70, 22]]
    ];
}

/// one random strip of platforms from _x0 to _x1, built left to right as steps: the level only ever goes UP one
/// step at a time (so everything can be climbed from the left) and can drop any distance.
function kd_arena_strip(_x0, _x1)
{
    var _out = [];
    var _x  = _x0 + irandom(26);
    var _lv = 0;
    while (_x1 - _x >= 36)
    {
        var _r = irandom(99);
        if (_lv == 0) _lv = 1;
        else if (_lv == 3)
        {
            if (_r < 50) _lv = 2; else if (_r < 80) _lv = 1; else _lv = 0;
        }
        else
        {
            if (_r < 58) _lv += 1; else if (_r < 78) _lv -= 1; else if (_r >= 90) _lv = 0;
        }
        if (_lv == 0) { _x += 28 + irandom(30); continue; }
        var _w = min(_x1 - _x, 36 + irandom(26));
        if (_lv == 1) array_push(_out, [_x, 186, _w, 22]);
        else if (_lv == 2) array_push(_out, [_x, 164, _w, 6]);
        else array_push(_out, [_x, 142, _w, 6]);
        _x += _w + 10;
    }
    return _out;
}

/// a fresh fight arena: usually mirrored left / right, sometimes one lopsided strip
function kd_arena_generate()
{
    repeat (20)
    {
        var _lay;
        if (irandom(99) < 65)
        {
            _lay = kd_arena_strip(56, 232);
            var _n = array_length(_lay);
            for (var _i = 0; _i < _n; _i++)
            {
                var _p = _lay[_i];
                array_push(_lay, [480 - _p[0] - _p[2], _p[1], _p[2], _p[3]]);
            }
        }
        else _lay = kd_arena_strip(56, 436);
        if (array_length(_lay) >= 3 && array_length(_lay) <= 8) return _lay;
    }
    return [[80, 186, 80, 22], [320, 186, 80, 22], [170, 164, 140, 6]];
}

/// (runs inside obj_dungeon) an invisible solid + remember it for drawing
function kd_arena_solid(_x, _y, _w, _h)
{
    var _s = instance_create_depth(_x, _y, 0, obj_solid);
    _s.image_xscale = _w;
    _s.image_yscale = _h;
    array_push(solids, [_x, _y, _w, _h]);
}

/// (runs inside obj_dungeon) queue a wave: each enemy appears from a portal a moment later
function kd_arena_wave(_n)
{
    var _idx = global.kd_run.idx;
    for (var _i = 0; _i < _n; _i++)
    {
        var _r = irandom(99);
        var _k = "chaser";
        if (_r >= 40) _k = "shooter";
        if (_r >= 65) _k = "flyer";
        if (_r >= 76 && _idx >= 1) _k = "robot";            // the flying robot, from the 2nd arena on
        if (_r >= 85 && _idx >= 1) _k = "bomber";
        var _sx = random_range(150, 440);
        var _sy = KD_FLOOR_Y;
        // standing on the floor where a block is: stand on top of the block instead
        for (var _b = 0; _b < array_length(platforms); _b++)
        {
            var _pb = platforms[_b];
            if (_pb[3] > 6 && _sx > _pb[0] - 8 && _sx < _pb[0] + _pb[2] + 8) _sy = _pb[1];
        }
        if (_k == "flyer" || _k == "robot") _sy = random_range(70, 120);
        else if (array_length(platforms) > 0 && irandom(2) == 0)
        {
            var _pl = platforms[irandom(array_length(platforms) - 1)];
            _sx = _pl[0] + random_range(8, _pl[2] - 8);
            _sy = _pl[1];
        }
        array_push(queue, { kind : _k, x : _sx, y : _sy, t : 30 + _i * 14 });
    }
}

/// a pedestal with an item on it (price 0 = free)
function kd_pedestal(_x, _key, _price)
{
    var _o = instance_create_depth(_x, KD_FLOOR_Y, 40, obj_run_item);
    _o.key   = _key;
    _o.price = _price;
    return _o;
}

/// coins / hearts that pop out and fall
function kd_drop(_x, _y, _type, _n)
{
    repeat (_n)
    {
        var _o = instance_create_depth(_x, _y, -2, obj_pickup);
        _o.type = _type;
    }
}

// ================================================================ enemies
function kd_enemy_spawn(_kind, _x, _y)
{
    var _e = instance_create_depth(_x, _y, -1, obj_enemy);
    with (_e) kd_enemy_setup(_kind);
    kd_vfx_impact(_x, _y - 14 * _e.scale, 90, false, -1, 0, _y, 0.7);
    kd_sfx_p(snd_dash, 1.6, 0.05, 0.4);
    return _e;
}

/// (runs inside obj_enemy)
function kd_enemy_setup(_k)
{
    kind = _k;
    // ground walkers: how long it's been stuck, chewing on a crate, and a little personality so a pack spreads out
    stuck_t   = 0;
    chew_t    = 0;
    back_t    = 0;                       // > 0 = backing off from a wall it couldn't get over
    near_dist = random_range(6, 22);     // how close it wants to get before it slows down
    spd_mul   = random_range(0.85, 1.15);
    toxic     = false;                   // throws poison globs at you (kd_enemy_lob_poison)
    fly_stuck = 0;                       // flyers: steps it's been pressing into a block without getting anywhere (kd_fly_unstick)
    fly_det_t = 0;                       // > 0 = taking a detour round the block, in direction (fly_det_x, fly_det_y)
    fly_det_x = 0;
    fly_det_y = 0;
    fly_px    = 0;                       // where it was last step
    fly_py    = 0;
    embed_t   = 0;                       // steps it's been stuck INSIDE a block (kd_enemy_rescue)
    lost_t    = 0;                       // steps it's been out of your reach: no line of sight + not hurt
    last_hp   = -1;
    switch (_k)
    {
        case "chaser":
            hp_max = 40; spd = 0.9; contact = 10;
            neon = make_colour_rgb(255, 60, 140);
            npc_name = choose("Glitch", "Bug", "Null Pointer");
            break;
        case "shooter":
            hp_max = 30; spd = 0.6; contact = 6;
            neon = make_colour_rgb(70, 232, 246);
            npc_name = choose("Spammer", "Popup", "Clickbait");
            atk_t = 60 + irandom(40);
            break;
        case "flyer":
            hp_max = 24; spd = 0.9; contact = 8; flying = true; grav = 0;
            neon = make_colour_rgb(255, 222, 96);
            npc_name = choose("Drone", "Pinger", "Ad Bot");
            atk_t = 90 + irandom(60);
            break;
        case "robot":                    // the flying robot (scr_kd_robot_enemy)
            kd_robot_e_setup();
            break;
        case "copter":                   // the little propeller robot (spr_copter_bot): hovers over you and drops shots
            hp_max = 28; spd = 1.15; contact = 8; flying = true; grav = 0;
            neon = make_colour_rgb(255, 70, 90);
            npc_name = choose("Rotor", "Buzz Cam", "Spy Copter");
            atk_t = 80 + irandom(60);
            break;
        case "walker":                   // the little spider robot (spr_walker_bot): walks at you on 4 legs
            hp_max = 45; spd = 0.7; contact = 10;
            neon = make_colour_rgb(255, 140, 60);
            npc_name = choose("Crawler", "Scrap Spider", "Daemon");
            if (random(1) < KD_TOXIC_CHANCE)     // a TOXIC spider: green, and lobs poison globs from a distance
            {
                toxic = true;
                neon  = make_colour_rgb(110, 255, 90);
                npc_name = choose("Toxic Crawler", "Sludge Spider", "Venom.exe");
                atk_t = 60 + irandom(60);
            }
            break;
        case "bomber":
            hp_max = 50; spd = 0.45; contact = 0;
            neon = make_colour_rgb(255, 150, 60);
            npc_name = "Fork Bomb";
            break;
        case "boss":
            hp_max = 900; spd = 0.7; contact = 18;
            neon = make_colour_rgb(255, 50, 70);
            npc_name = "MERGE CONFLICT";
            scale = 2;
            image_xscale = 2;
            image_yscale = 2;
            atk_t = 90;
            break;
    }
    hp_max = round(hp_max * kd_run_level());
    hp = hp_max;
}

/// (runs inside obj_enemy) move with walls / floors; flyers float freely
function kd_enemy_move()
{
    if (kind == "robot" || kind == "copter") { kd_robot_e_move(); return; }     // flies, but walls stop it (scr_kd_robot_enemy) - no more parking inside a wall
    blocked = false;
    if (flying)
    {
        x = clamp(x + hsp, 16, room_width - 16);
        y = clamp(y + vsp, 30, KD_FLOOR_Y - 4);
        return;
    }
    vsp = min(vsp + grav, 5);
    if (hsp != 0)
    {
        if (place_meeting(x + hsp, y, obj_solid))
        {
            var _g = 0;
            while (!place_meeting(x + sign(hsp), y, obj_solid) && _g < 8) { x += sign(hsp); _g += 1; }
            hsp = 0;
            blocked = true;
        }
        else x += hsp;
    }
    if (vsp != 0)
    {
        if (place_meeting(x, y + vsp, obj_solid))
        {
            var _g2 = 0;
            while (!place_meeting(x, y + sign(vsp), obj_solid) && _g2 < 8) { y += sign(vsp); _g2 += 1; }
            vsp = 0;
        }
        else y += vsp;
    }
    on_ground = place_meeting(x, y + 1, obj_solid);
    x = clamp(x, 12, room_width - 12);
}

/// (runs inside obj_enemy) a ground walker (crawler / chaser): walks at you, but
///   - SPREADS OUT: its own speed + stopping distance, and walkers close to each other push apart (no stacking)
///   - GETS OVER THINGS: when blocked it measures the obstacle and jumps just high enough to clear it
///   - CHEWS CRATES: a crate stack too tall to jump (or stuck a while) gets bitten until it breaks
///   - BACKS OFF from a wall it can't get over, then tries again
#macro KD_WALK_SEP     18          // px: walkers closer than this push apart
#macro KD_WALK_SEP_F   0.55        // how hard
#macro KD_WALK_CHEW    30          // steps between bites on a crate
function kd_walker_ai(_p, _dx, _fast)
{
    var _sp = spd * spd_mul * _fast;
    var _dir = facing;
    if (back_t > 0) { back_t -= 1; _dir = -facing; }
    hsp = _dir * _sp;
    if (back_t <= 0 && abs(_dx) < near_dist) hsp *= 0.15;              // close enough: creep, don't all pile onto one spot
    // push away from walkers right next to it
    var _me = id, _push = 0;
    with (obj_enemy)
    {
        if (id == _me || flying || !(kind == "walker" || kind == "chaser")) continue;
        var _ex = _me.x - x;
        if (abs(_ex) < KD_WALK_SEP && abs(_me.y - y) < 24)
        {
            var _s = (_ex != 0) ? sign(_ex) : ((_me.id > id) ? 1 : -1);
            _push += _s * (1 - abs(_ex) / KD_WALK_SEP);
        }
    }
    hsp += clamp(_push, -1.5, 1.5) * KD_WALK_SEP_F;
    // blocked: how tall is the thing in front? jump just over it, or chew it if it's a crate too tall to jump
    if (blocked && on_ground)
    {
        stuck_t += 1;
        var _fx = x + sign(hsp == 0 ? _dir : hsp) * 3;
        var _h = 0;
        while (place_meeting(_fx, y - _h, obj_solid) && _h < 80) _h += 2;
        var _crate = instance_place(_fx, y, obj_item_box);
        if (_h <= 56 && stuck_t < 50)
            vsp = -sqrt(2 * grav * (_h + 8));                           // enough to clear it
        else if (_crate != noone)
        {
            hsp = 0;                                                    // too tall / stuck: chew through the crate
            chew_t -= 1;
            if (chew_t <= 0)
            {
                chew_t = KD_WALK_CHEW;
                kd_box_damage(_crate, 6);
                kd_sfx_p(snd_hit, 1.5, 0.1, 0.35);
            }
        }
        else if (stuck_t > 90) { back_t = 40 + irandom(30); stuck_t = 0; }   // a wall: back off and come again
    }
    else if (!blocked) stuck_t = max(0, stuck_t - 2);
    // you're above it nearby: sometimes it hops up after you
    if (on_ground && !blocked && _p.y < y - 24 && abs(_dx) < 60 && irandom(30) == 0) vsp = -3.6;
}

/// (runs inside obj_enemy) a glowing shot
function kd_enemy_shoot(_dir, _spd, _dmg)
{
    var _s = instance_create_depth(x, y - 16 * scale, -4, obj_enemy_shot);
    _s.dir = _dir;
    _s.spd = _spd;
    _s.dmg = _dmg;
    _s.col = neon;
    kd_sfx_p(snd_shoot, 0.6 + 0.4 * random(1), 0.05, 0.35);
}

#macro KD_TOXIC_CHANCE   0.35   // chance a spider walker is a toxic one
#macro KD_TOXIC_COPTER   0.3    // chance a copter's shot is a poison glob
#macro KD_TOXIC_RELOAD   130    // steps between a toxic spider's throws (+ up to 50)
#macro KD_POISON_GRAV    0.16   // the glob's gravity (it flies in an arc)
#macro KD_POISON_DMG     4      // a direct hit's damage...
#macro KD_POISON_SECS    4      // ...plus this many seconds of the Poison debuff (kd_buff, -3 HP / s)
#macro KD_POISON_PUDDLE  90     // a glob that misses leaves a puddle this many steps; standing in it poisons you

/// (runs inside obj_enemy) LOB a poison glob in an arc so it lands on the player
function kd_enemy_lob_poison(_p)
{
    var _sx = x, _sy = y - 14 * scale;
    var _tx = _p.x + _p.hsp * 20, _ty = _p.y - 10;                 // aim a bit ahead of where you're running
    var _T  = clamp(point_distance(_sx, _sy, _tx, _ty) / 3, 22, 55);  // flight time (steps)
    var _s = instance_create_depth(_sx, _sy, -4, obj_enemy_shot);
    _s.lob  = true;
    _s.hv   = (_tx - _sx) / _T;
    _s.vv   = (_ty - _sy - 0.5 * KD_POISON_GRAV * _T * _T) / _T;
    _s.dir  = point_direction(0, 0, _s.hv, _s.vv);
    _s.spd  = point_distance(0, 0, _s.hv, _s.vv);
    _s.dmg  = KD_POISON_DMG;
    _s.col  = make_colour_rgb(110, 255, 90);
    kd_sfx_p(snd_shoot, 0.45 + 0.1 * random(1), 0.05, 0.35);
}

#macro KD_FLY_STUCK   30     // steps a flyer can press into a block before it takes a detour
#macro KD_FLY_DETOUR  50     // how long the detour lasts (steps)

/// (runs inside obj_enemy, after its AI set hsp / vsp) FLYERS: if it's trying to move (_want = the speed it wants)
/// but hasn't got anywhere for a while - a block between it and its spot by you - it flies round: sideways
/// (your way first), else up, else down, and picks the other side of you to hover at
function kd_fly_unstick(_want)
{
    if (fly_det_t > 0)
    {
        fly_det_t -= 1;
        var _ds = max(1, spd);
        hsp = lerp(hsp, fly_det_x * _ds, 0.3);
        vsp = lerp(vsp, fly_det_y * _ds, 0.3);
        if (place_meeting(x + fly_det_x * 4, y + fly_det_y * 4, obj_solid)) fly_det_t = 0;   // the detour's blocked too: think again
        fly_px = x; fly_py = y; fly_stuck = 0;
        return;
    }
    if (_want > 0.3 && point_distance(x, y, fly_px, fly_py) < _want * 0.25) fly_stuck += 1;
    else fly_stuck = max(0, fly_stuck - 2);
    fly_px = x; fly_py = y;
    if (fly_stuck < KD_FLY_STUCK) return;
    fly_stuck = 0;
    var _s = (instance_exists(obj_player) && obj_player.x != x) ? sign(obj_player.x - x) : choose(-1, 1);
    var _dirs = [[_s, 0], [-_s, 0], [0, -1], [_s, -1], [-_s, -1], [0, 1]];
    for (var i = 0; i < array_length(_dirs); i++)
    {
        var _ox = _dirs[i][0], _oy = _dirs[i][1];
        if (!place_meeting(x + _ox * 12, y + _oy * 12, obj_solid) && !place_meeting(x + _ox * 28, y + _oy * 28, obj_solid))
        {
            fly_det_x = _ox;
            fly_det_y = _oy;
            fly_det_t = KD_FLY_DETOUR;
            break;
        }
    }
    if (variable_instance_exists(id, "rb_side")) rb_side = -rb_side;            // the robot: hover on your other side for a bit
}

#macro KD_EMBED_STEPS  20     // stuck inside a block this long: popped out to the nearest open spot
#macro KD_LOST_STEPS   720    // out of your reach this long (12 s: you can't see it and haven't hurt it): it beams in near you

/// a free spot for this enemy's mask near (_cx, _cy), searching outwards from _r0 to _r1 px. undefined = none.
/// _see = it must also have a clear line to the player from there
function kd_enemy_free_spot(_cx, _cy, _r0, _r1, _see)
{
    var _p = instance_exists(obj_player) ? instance_find(obj_player, 0) : noone;
    for (var _r = _r0; _r <= _r1; _r += 8)
    {
        var _a0 = irandom(11) * 30;
        for (var _a = 0; _a < 360; _a += 30)
        {
            var _x = round(_cx + lengthdir_x(_r, _a0 + _a)), _y = round(_cy + lengthdir_y(_r, _a0 + _a));
            if (_x < 16 || _x > room_width - 16 || _y < 40 || _y > room_height - 4) continue;
            if (place_meeting(_x, _y, obj_solid)) continue;
            if (_see && _p != noone && collision_line(_x, _y - 13 * scale, _p.x, _p.y - 13, obj_solid, false, true) != noone) continue;
            return [_x, _y];
        }
    }
    return undefined;
}

/// (runs inside obj_enemy, every step) never let an enemy end up where you can't kill it:
///   - stuck INSIDE a block (spawned there / thrown in by an explosion): pop it out to the nearest open spot
///   - out of reach for a long time (no line of sight to you and you haven't hurt it): it beams in near you
function kd_enemy_rescue()
{
    if (!instance_exists(obj_player) || kind == "boss") return;
    var _p = instance_find(obj_player, 0);
    // 1) inside a block
    if (place_meeting(x, y, obj_solid))
    {
        embed_t += 1;
        if (embed_t >= KD_EMBED_STEPS)
        {
            embed_t = 0;
            var _s = kd_enemy_free_spot(x, y, 8, 200, false);
            if (is_undefined(_s)) _s = kd_enemy_free_spot(_p.x, _p.y - 20, 48, 160, true);
            if (!is_undefined(_s)) { x = _s[0]; y = _s[1]; hsp = 0; vsp = 0; }
        }
    }
    else embed_t = 0;
    // 2) out of your reach
    if (last_hp < 0 || hp < last_hp) lost_t = 0;                                       // you hurt it: it's reachable
    last_hp = hp;
    var _seen = (collision_line(x, y - 13 * scale, _p.x, _p.y - 13, obj_solid, false, true) == noone);
    lost_t = _seen ? 0 : lost_t + 1;
    if (lost_t >= KD_LOST_STEPS)
    {
        lost_t = 0;
        var _s2 = kd_enemy_free_spot(_p.x, _p.y - 20, 56, 180, true);
        if (!is_undefined(_s2))
        {
            kd_sprfx(spr_fx_teleport, x, y, 0, 0.75);                                  // beams out...
            x = _s2[0]; y = _s2[1]; hsp = 0; vsp = 0;
            var _tb = kd_sprfx(spr_fx_teleport, x, y, 0, 0.75);                        // ...and back in where you can reach it
            _tb.depth = 20;
            kd_sfx_p(snd_dash, 1.5, 0.05, 0.35);
        }
    }
}

/// (runs inside obj_enemy)
function kd_enemy_ai()
{
    var _stun = (freeze > 0 || shock > 0);
    if (!instance_exists(obj_player) || _stun)
    {
        hsp = 0;
        var _fall = flying && freeze > 0;                    // FROZEN flyers drop out of the air like a block of ice
        if (flying && !_fall) vsp = 0;
        if (_fall) vsp = min(vsp + 0.3, 7);
        var _was = vsp;
        kd_enemy_move();
        if (_fall && _was > 2.5 && vsp == 0)                 // ...and land with a thud (then fly again when it thaws)
        {
            kd_shake(3);
            kd_land_fx(x, bbox_bottom, 1);
            kd_sfx_p(snd_land, 0.7, 0.05, 0.8);
        }
        return;
    }
    var _p  = kd_enemy_target(id);          // (the duel tower host: the nearer of the two players - scr_kd_net)
    var _dx = _p.x - x;
    var _dist = point_distance(x, y - 13 * scale, _p.x, _p.y - 13);
    if (_dx != 0) facing = sign(_dx);
    var _fast = (burn > 0) ? 1.4 : 1;
    atk_t -= 1;

    switch (kind)
    {
        case "chaser":
        case "walker":
            kd_walker_ai(_p, _dx, _fast);
            if (toxic && atk_t <= 0 && _dist > 40 && _dist < 220)
            {
                kd_enemy_lob_poison(_p);
                atk_t = KD_TOXIC_RELOAD + irandom(50);
            }
            break;

        case "shooter":
            var _want = 0;
            if (abs(_dx) < 70) _want = -sign(_dx);
            else if (abs(_dx) > 150) _want = sign(_dx);
            hsp = _want * spd * _fast;
            if (on_ground && blocked) vsp = -3.4;
            if (atk_t <= 0 && _dist < 260)
            {
                kd_enemy_shoot(point_direction(x, y - 16, _p.x, _p.y - 13), 2.6, 8);
                atk_t = 100 + irandom(40);
            }
            break;

        case "flyer":
            var _tx = _p.x - facing * 30;
            var _ty = _p.y - 50 + sin(anim_t / 20) * 10;
            var _d  = point_direction(x, y, _tx, _ty);
            var _sp = (point_distance(x, y, _tx, _ty) > 8) ? spd : 0;
            hsp = lerp(hsp, lengthdir_x(_sp, _d), 0.08);
            vsp = lerp(vsp, lengthdir_y(_sp, _d), 0.08);
            if (atk_t <= 0)
            {
                kd_enemy_shoot(point_direction(x, y - 16, _p.x, _p.y - 13), 2.2, 7);
                atk_t = 120 + irandom(40);
            }
            break;

        case "robot":
            kd_robot_e_ai(_p, _dx, _fast);
            break;

        case "copter":
            // circles over your head, swapping sides now and then; fires a quick shot down at you
            var _side = ((anim_t div 180) mod 2 == 0) ? 1 : -1;
            var _tx = _p.x + _side * 44 + sin(anim_t / 31) * 16;
            var _ty = _p.y - 64 + sin(anim_t / 17) * 8;
            if (kd_hard_meeting(_tx, _ty)) _ty += 24;                       // (keep out of a low ceiling)
            var _d  = point_direction(x, y, _tx, _ty);
            var _sp = (point_distance(x, y, _tx, _ty) > 6) ? spd * _fast : 0;
            hsp = lerp(hsp, lengthdir_x(_sp, _d), 0.06);
            vsp = lerp(vsp, lengthdir_y(_sp, _d), 0.06);
            kd_fly_unstick(_sp);                                            // a block in the way: go round it
            if (atk_t <= 0 && _dist < 280)
            {
                if (random(1) < KD_TOXIC_COPTER) kd_enemy_lob_poison(_p);     // now and then it drops a poison glob instead
                else kd_enemy_shoot(point_direction(x, y - 10, _p.x, _p.y - 13), 2.6, 7);
                atk_t = 100 + irandom(50);
            }
            break;

        case "bomber":
            if (fuse > 0)
            {
                hsp = 0;
                fuse -= 1;
                if (fuse == 0)
                {
                    kd_explode(x, y - 12, 36, 10, 40);
                    hp = 0;
                }
            }
            else
            {
                hsp = facing * spd * _fast;
                if (on_ground && blocked) vsp = -3.4;
                if (_dist < 26)
                {
                    fuse = 45;
                    kd_sfx_p(snd_skid, 1.8, 0.05, 0.7);
                    bubble_text = "sudo rm -rf";
                    bubble_timer = 45;
                }
            }
            break;

        case "boss":
            kd_boss_ai(_p, _dx);
            break;
    }
    kd_enemy_move();

    // touching the player hurts
    if (contact > 0 && place_meeting(x, y, obj_player)) kd_player_damage(contact, x, y - 13 * scale);
}

/// (runs inside obj_enemy) MERGE CONFLICT: walks, slams, bursts, aims
function kd_boss_ai(_p, _dx)
{
    switch (phase)
    {
        case 0:     // walk at the player
            hsp = facing * spd;
            if (on_ground && blocked) vsp = -4;
            if (atk_t <= 0) { phase = irandom_range(1, 3); atk_t = 40; hsp = 0; }
            break;
        case 1:     // jump + ground slam
            if (atk_t == 39) { vsp = -5.2; hsp = clamp(_dx / 40, -3, 3); jumping = true; kd_sfx_p(snd_jump, 0.5, 0.05, 1); }
            if (jumping && atk_t < 34 && on_ground)
            {
                jumping = false;
                hsp = 0;
                kd_shake(9);
                kd_sfx_p(snd_land, 0.4, 0.05, 1);
                kd_vfx_impact(x, y, 90, false, kd_pal().wall, 90, y, 1.6);
                if (abs(_p.x - x) < 70 && _p.y >= y - 6) kd_player_damage(20, x, y);
                kd_enemy_shoot(0, 2.4, 10);
                kd_enemy_shoot(180, 2.4, 10);
                phase = 0;
                atk_t = 90;
            }
            if (atk_t < -150) { phase = 0; atk_t = 60; jumping = false; }
            break;
        case 2:     // spinning radial bursts
            hsp = 0;
            if (atk_t > 0 && atk_t mod 12 == 0) for (var _i = 0; _i < 12; _i++) kd_enemy_shoot(_i * 30 + atk_t * 3, 2, 10);
            if (atk_t <= 0) { phase = 0; atk_t = 100; }
            break;
        case 3:     // three aimed spreads
            hsp = 0;
            if (atk_t == 30 || atk_t == 15 || atk_t == 0)
            {
                var _d = point_direction(x, y - 26, _p.x, _p.y - 13);
                for (var _k = -1; _k <= 1; _k++) kd_enemy_shoot(_d + _k * 12, 3.2, 10);
            }
            if (atk_t <= 0) { phase = 0; atk_t = 100; }
            break;
    }
    // calls for help at half health
    if (!summoned && hp < hp_max / 2)
    {
        summoned = true;
        kd_enemy_spawn("chaser", 60, KD_FLOOR_Y);
        kd_enemy_spawn("chaser", 420, KD_FLOOR_Y);
        kd_toast("MERGE CONFLICT calls for help!", neon);
    }
}

/// (runs inside obj_enemy) down: loot, effects, gone
function kd_enemy_die()
{
    if (kd_run_active()) global.kd_run.kills += 1;
    // the room generator's goal (obj_room_gen): walking + flying robots destroyed in this room
    if (kd_gen_room() && (kind == "walker" || kind == "robot" || kind == "copter")) global.kd_gen_kills = (variable_global_exists("kd_gen_kills") ? global.kd_gen_kills : 0) + 1;
    var _boss = (kind == "boss");
    kd_vfx_impact(x, y - 13 * scale, 90, false, -1, 0, y, _boss ? 2 : 1.1);
    var _f = instance_create_depth(x, y - 13 * scale, -20, obj_kd_fx);
    _f.kind = "boom";
    _f.r    = _boss ? 50 : 14;
    _f.life = _boss ? 30 : 16;
    kd_shake(_boss ? 14 : 3);
    if (!_boss)                                                 // every enemy blows up: the big explosion (spr_fx_enemy_explode, "enemy_Explode" pack)
    {
        var _sz = (kind == "robot") ? 1.25 : ((kind == "walker") ? 1 : 0.85);
        var _ex = kd_sprfx(spr_fx_enemy_explode, x, y - 13 * scale, 0, _sz);
        if (irandom(1) == 0) _ex.image_xscale = -_ex.image_xscale;       // (a little variety)
    }
    if (_boss) global.kd_flash = 0.5;
    kd_sfx_p(snd_hit, 0.7, 0.1, 0.8);
    kd_drop(x, y - 10, "coin", _boss ? 15 : irandom_range(1, 2));
    if (irandom(9) == 0 || _boss) kd_drop(x, y - 10, "heart", 1);
    if (instance_exists(fire_fx)) fire_fx.owner = noone;
    instance_destroy();
}

// ================================================================ HUD (obj_dungeon Draw GUI)
function kd_run_hud()
{
    var _r = global.kd_run;
    var _n = array_length(_r.plan);
    // ---------- progress bar (top centre):  [start] - 1 - 2 - ? - 3 - $ - 4 - [!] ----------
    var _w  = 34;
    var _gap = 14;
    var _x0 = 640 - (_n * _w + (_n - 1) * _gap) / 2;
    var _y0 = 74;
    draw_set_colour(make_colour_rgb(190, 90, 30));
    draw_line_width(_x0 - 40, _y0 + _w / 2, _x0 + _n * (_w + _gap) + 26, _y0 + _w / 2, 2);
    var _fight = 0;
    draw_set_halign(fa_center);
    for (var _i = 0; _i < _n; _i++)
    {
        var _t = _r.plan[_i];
        var _lab = "";
        if (_t == "fight") { _fight += 1; _lab = string(_fight); }
        if (_t == "treasure") _lab = "?";
        if (_t == "shop")     _lab = "$";
        if (_t == "boss")     _lab = "!";
        var _bx = _x0 + _i * (_w + _gap);
        var _cur = (_i == _r.idx);
        var _col = make_colour_rgb(190, 84, 20);
        if (_t == "boss")     _col = make_colour_rgb(200, 30, 60);
        if (_t == "treasure") _col = make_colour_rgb(120, 50, 200);
        if (_t == "shop")     _col = make_colour_rgb(30, 140, 90);
        if (_i < _r.idx)      _col = merge_colour(_col, c_black, 0.55);
        if (_cur)
        {
            gpu_set_blendmode(bm_add);
            draw_circle_colour(_bx + _w / 2, _y0 + _w / 2, _w, make_colour_rgb(120, 90, 10), c_black, false);
            gpu_set_blendmode(bm_normal);
            _col = make_colour_rgb(255, 196, 30);
        }
        draw_set_colour(_col);
        draw_roundrect_ext(_bx, _y0, _bx + _w, _y0 + _w, 6, 6, false);
        draw_set_colour(_cur ? c_white : merge_colour(_col, c_white, 0.4));
        draw_roundrect_ext(_bx, _y0, _bx + _w, _y0 + _w, 6, 6, true);
        draw_set_colour(_cur ? make_colour_rgb(60, 30, 0) : c_white);
        draw_text_transformed(_bx + _w / 2, _y0 + 7, _lab, kd_ts(0.9), kd_ts(0.9), 0);
    }
    draw_set_halign(fa_left);

    // ---------- coins + items (left, under the skill pill) ----------
    kd_draw_chip(28, 258, 8);
    draw_set_colour(make_colour_rgb(255, 214, 60));
    draw_text_transformed(44, 248, "x " + string(_r.coins), kd_ts(0.9), kd_ts(0.9), 0);
    var _d = kd_run_items();
    var _ix = 16;
    for (var _k = 0; _k < array_length(_d); _k++)
    {
        var _c = kd_item_count(_d[_k].key);
        if (_c <= 0) continue;
        draw_set_alpha(0.85);
        draw_set_colour(make_colour_rgb(18, 14, 40));
        draw_roundrect_ext(_ix, 276, _ix + 34, 310, 6, 6, false);
        draw_set_alpha(1);
        draw_set_colour(_d[_k].col);
        draw_roundrect_ext(_ix, 276, _ix + 34, 310, 6, 6, true);
        draw_sprite_ext(spr_run_items, _d[_k].icon, _ix + 17, 293, 1.6, 1.6, 0, c_white, 1);
        if (_c > 1)
        {
            draw_set_colour(c_white);
            draw_text_transformed(_ix + 22, 296, "x" + string(_c), kd_ts(0.55), kd_ts(0.55), 0);
        }
        _ix += 40;
    }

    // ---------- boss health (bottom centre) ----------
    with (obj_enemy)
    {
        if (kind != "boss") continue;
        var _bw = 600;
        var _bx1 = 640 - _bw / 2;
        var _by1 = 640;
        draw_set_alpha(0.85);
        draw_set_colour(make_colour_rgb(20, 8, 16));
        draw_roundrect_ext(_bx1 - 10, _by1 - 30, _bx1 + _bw + 10, _by1 + 22, 10, 10, false);
        draw_set_alpha(1);
        draw_set_colour(neon);
        draw_set_halign(fa_center);
        draw_text_transformed(640, _by1 - 26, npc_name, 1, 1, 0);
        draw_set_halign(fa_left);
        draw_set_colour(make_colour_rgb(50, 20, 30));
        draw_rectangle(_bx1, _by1, _bx1 + _bw, _by1 + 12, false);
        draw_set_colour(neon);
        draw_rectangle(_bx1, _by1, _bx1 + _bw * clamp(hp / hp_max, 0, 1), _by1 + 12, false);
        draw_set_colour(c_white);
        draw_rectangle(_bx1, _by1, _bx1 + _bw, _by1 + 12, true);
    }
    draw_set_colour(c_white);
}
