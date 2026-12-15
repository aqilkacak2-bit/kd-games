/// scr_kd_robot - TITAN STEEL, the robot boss (obj_robot_boss)
///
/// The robot is built from 11 separate sprites (one per Aseprite layer of robot.aseprite) joined at pivots:
///     hips -> legs, hips -> upper body -> head, upper body -> shoulders -> arm joints -> blaster hands
/// Every part has a local angle (ang) and offset (ox, oy, in art pixels). kd_robot_pose() turns them into
/// positions each step, so moving one joint moves everything attached to it. The robot always faces the camera
/// (it never flips); it fires from the blaster on the player's side.
///
/// Moves
///   walk           stomps along the floor (retro idle keeps running on top)
///   fly            points both blaster hands down and hovers on their thrusters to a new spot
///   laser          the front blaster aims at you while a laser ball charges, then fires. The ball bursts into
///                  smaller balls when it hits a wall or the floor, and those split again into tiny ones.
///   rocket fist    points a blaster hand at you, it sputters... then the hand blasts off the arm like a rocket,
///                  flies straight, bounces off whatever it hits and flies back to snap onto the arm again.
///   INTENSE (with a warning delay - a flashing "!" and a shaking build-up):
///   dive slam      flies up over you, shakes, a red marker shows where it will land... then dives straight
///                  down. Shock waves run along the floor both ways: jump over them.
///   overload       plants its feet, raises both blasters, eyes go red and the screen trembles... then sprays
///                  a fan of laser balls at the ceiling that rain back down in pieces.
/// Below half health it is ENRAGED: faster, shorter warnings, fires twice, more balls.
/// Idle is a retro 4-frame loop: the parts move in whole pixels, the head lags a frame behind, the eyes blink.
///
/// TEST: with KD_ROBOT_TEST on, it flies into the KD Lobby after the intro. Beat it, then press B to fight again.

#macro KD_ROBOT_TEST            true    // spawn the robot boss in the KD Lobby (first room) for testing
#macro KD_ROBOT_SCALE           0.55    // size of the robot (1 = the size of the Aseprite art, 175 px tall)
#macro KD_ROBOT_HP              1200
#macro KD_ROBOT_ROOT_X          143     // the hips pivot in the art = the instance's x / y
#macro KD_ROBOT_ROOT_Y          166
#macro KD_ROBOT_FOOT            67      // art pixels from the hips pivot down to the soles
#macro KD_ROBOT_WALK            0.7     // walk speed (enraged x1.4)
#macro KD_ROBOT_FLY             1.8     // flying speed (enraged x1.3)
#macro KD_ROBOT_HOVER           70      // how high it hovers (px above standing height)
#macro KD_ROBOT_SLAM_DELAY      60      // warning before the dive slam, in steps (enraged: 45)
#macro KD_ROBOT_BARRAGE_DELAY   70      // warning before the overload barrage (enraged: 50)
#macro KD_ROBOT_BALL_DMG        18      // the big laser ball
#macro KD_ROBOT_BOLT_DMG        8       // the smaller balls it breaks into
#macro KD_ROBOT_SHARD_DMG       4       // the tiny balls those break into
#macro KD_ROBOT_SLAM_DMG        20      // landing on you
#macro KD_ROBOT_WAVE_DMG        14      // the shock waves along the floor
#macro KD_ROBOT_FIST_DMG        16      // the rocket fist hitting you
#macro KD_ROBOT_FIST_SPD        8.5     // how fast the fist flies out (enraged x1.2)
#macro KD_ROBOT_FIST_RANGE      380     // how far it flies before turning back
#macro KD_ROBOT_FIST_WIND       34      // aiming before launch, in steps (enraged: 22)
#macro KD_ROBOT_HIT_WHITE      false   // flash the whole robot white when hit (off: only the hit burst shows)
#macro KD_ROBOT_IDLE_FPS       6       // retro idle animation speed (frames per second)
#macro KD_ROBOT_REWARD          20      // chips for beating it
#macro KD_ROBOT_NEON            make_colour_rgb(150, 255, 90)
#macro KD_ROBOT_RAGE            make_colour_rgb(255, 90, 60)

global.kd_robot_spawned = false;     // spawned in this visit to the lobby (reset on Room Start)

// part indices (update order: parents first)
#macro KD_RB_HIPS     0
#macro KD_RB_LEG_L    1
#macro KD_RB_LEG_R    2
#macro KD_RB_BODY     3
#macro KD_RB_HEAD     4
#macro KD_RB_SHLD_L   5
#macro KD_RB_SHLD_R   6
#macro KD_RB_ARM_L    7
#macro KD_RB_ARM_R    8
#macro KD_RB_HAND_L   9     // the blaster on the left of the screen
#macro KD_RB_HAND_R   10    // the blaster on the right of the screen

/// the rig: sprite, parent part, pivot in the art (each sprite's origin sits on its pivot)
function kd_robot_parts()
{
    var _mk = function(_spr, _par, _px, _py)
    {
        return { spr : _spr, par : _par, px : _px, py : _py, ang : 0, ox : 0, oy : 0,
                 wx : 0, wy : 0, wa : 0, vx : 0, vy : 0, va : 0, rest : false, sx : 1, sq : 1 };      // sq = drawn width (3/4 turn)
    };
    return [
        _mk(spr_robot_hips,               -1,           143, 166),
        _mk(spr_robot_leg_left,           KD_RB_HIPS,   116, 168),
        _mk(spr_robot_leg_right,          KD_RB_HIPS,   164, 168),
        _mk(spr_robot_upper_body,         KD_RB_HIPS,   145, 152),
        _mk(spr_robot_head,               KD_RB_BODY,   147, 118),
        _mk(spr_robot_shoulder_left,      KD_RB_BODY,   105, 105),
        _mk(spr_robot_shoulder_right,     KD_RB_BODY,   186, 104),
        _mk(spr_robot_arm_join_left,      KD_RB_SHLD_L, 104, 121),
        _mk(spr_robot_arm_join_right,     KD_RB_SHLD_R, 187, 124),
        _mk(spr_robot_blaster_hand_left,  KD_RB_ARM_L,  101, 143),
        _mk(spr_robot_blaster_hand_right, KD_RB_ARM_R,  191, 143)
    ];
}
/// drawing order, back to front (the same as the Aseprite layers)
function kd_robot_draw_order()
{
    return [KD_RB_HAND_R, KD_RB_HAND_L, KD_RB_ARM_L, KD_RB_ARM_R, KD_RB_SHLD_R, KD_RB_SHLD_L, KD_RB_BODY, KD_RB_HIPS, KD_RB_LEG_L, KD_RB_LEG_R, KD_RB_HEAD];
}

/// (robot) local positions + angles of every part from the local angles / offsets
function kd_robot_pose()
{
    var _s = KD_ROBOT_SCALE;
    for (var _i = 0; _i < array_length(parts); _i++)
    {
        var _p = parts[_i];
        if (_p.par < 0)
        {
            _p.wx = x + _p.ox * _s;
            _p.wy = y + _p.oy * _s;
            _p.wa = _p.ang;
            continue;
        }
        var _q  = parts[_p.par];
        var _vx = (_p.px + _p.ox - _q.px) * _s;
        var _vy = (_p.py + _p.oy - _q.py) * _s;
        var _c  = dcos(_q.wa);
        var _sn = dsin(_q.wa);
        _p.wx = _q.wx + _vx * _c + _vy * _sn;
        _p.wy = _q.wy - _vx * _sn + _vy * _c;
        _p.wa = _q.wa + _p.ang;
    }
}

/// (robot) a point of the art (_cx, _cy) on part _i, in local space
function kd_robot_point(_i, _cx, _cy)
{
    var _p  = parts[_i];
    var _vx = (_cx - _p.px) * KD_ROBOT_SCALE;
    var _vy = (_cy - _p.py) * KD_ROBOT_SCALE;
    return [_p.wx + _vx * dcos(_p.wa) + _vy * dsin(_p.wa), _p.wy - _vx * dsin(_p.wa) + _vy * dcos(_p.wa)];
}
/// (robot) an eye of the head (art x _cx), in the world
function kd_robot_eye(_cx) { return kd_robot_wpt(kd_robot_point(KD_RB_HEAD, _cx, 105)); }
/// (robot) local -> world (mirrored when facing left)
function kd_robot_wpt(_p) { return [x + (_p[0] - x) * face_draw, _p[1]]; }
/// (robot) a direction local <-> world (the same flip both ways)
function kd_robot_wdir(_d) { return (face_draw >= 0) ? _d : 180 - _d; }

/// which way each blaster's barrel points in the art
function kd_robot_native(_hand) { return (_hand == KD_RB_HAND_L) ? point_direction(101, 143, 82, 169) : point_direction(191, 143, 207, 170); }

/// (robot) a blaster's muzzle in the world: [x, y, direction]
function kd_robot_muzzle(_hand)
{
    var _m = (_hand == KD_RB_HAND_L) ? kd_robot_point(_hand, 82, 169) : kd_robot_point(_hand, 207, 170);
    var _w = kd_robot_wpt(_m);
    return [_w[0], _w[1], kd_robot_wdir(parts[_hand].wa + kd_robot_native(_hand))];
}

function kd_robot_solid(_x, _y)
{
    return _x < 0 || _x > room_width || _y < 0 || _y > room_height || position_meeting(_x, _y, obj_solid);
}

function kd_robot_reflect(_dir, _fx, _fy)
{
    var _vx = lengthdir_x(1, _dir), _vy = lengthdir_y(1, _dir);
    if (_fx) _vx = -_vx;
    if (_fy) _vy = -_vy;
    return point_direction(0, 0, _vx, _vy);
}

function kd_robot_paused()
{
    if (kd_intro_active()) return true;
    if (kd_dlg_active()) return true;                       // talking to someone (scr_kd_dialog)
    if (instance_exists(obj_game))
    {
        with (obj_game) if (select_open || settings_open || skills_open || pets_open || shop_open || wp_open) return true;
    }
    return false;
}

/// left / right limits for the robot's x: the room edges, or the chamber walls in the room generator test room
function kd_robot_xmin(_margin)
{
    if (instance_exists(obj_room_gen)) return obj_room_gen.cx0 * obj_room_gen.cell + _margin;
    return _margin;
}
function kd_robot_xmax(_margin)
{
    if (instance_exists(obj_room_gen)) return (obj_room_gen.cx1 + 1) * obj_room_gen.cell - _margin;
    return room_width - _margin;
}

/// called from obj_game's Step: the test spawn in the KD Lobby and the room generator test room
function kd_robot_test_step()
{
    if (!KD_ROBOT_TEST || !kd_gen_room()) return;   // (no boss in the KD Lobby / Multiplayer)
    if (kd_robot_paused() || !instance_exists(obj_player)) return;
    if (instance_exists(obj_robot_boss)) return;
    var _again = kd_key_pressed(ord("B")) && !(variable_global_exists("ui_block") && global.ui_block);
    // the room generator only has the boss in some rooms (obj_room_gen.boss_room); B still calls it in
    // (and not straight away: the room fades in first)
    var _allowed = !(kd_gen_room() && instance_exists(obj_room_gen) && (!obj_room_gen.boss_room || obj_room_gen.t < 60));
    if ((!global.kd_robot_spawned && _allowed) || _again)
    {
        global.kd_robot_spawned = true;
        var _px = obj_player.x;
        var _x0 = kd_robot_xmin(110), _x1 = kd_robot_xmax(110);
        var _x = (_px < (_x0 + _x1) / 2) ? _x1 : _x0;                   // (fallback: the far side of the room)
        var _y = -60;                                                     // drops in from above the room
        if (instance_exists(obj_room_gen)) _y = obj_room_gen.cy0 * obj_room_gen.cell + 4;   // ...or from under the chamber ceiling
        // better: drop in where you can SEE it - beside you, on a floor about your height, with head room for it
        // (big floors put the far side off-screen, and the tight cave rooms could land it inside rock)
        var _spot = kd_robot_spawn_spot(obj_player.x, obj_player.y, _x0, _x1);
        if (is_array(_spot)) { _x = _spot[0]; _y = _spot[1]; }
        instance_create_depth(_x, _y, 10, obj_robot_boss);
        kd_toast("TEST: the TITAN STEEL robot boss is here! (beat it, then B = fight again)", KD_ROBOT_NEON);
    }
}

#macro KD_ROBOT_TALL   130     // px the robot needs above its floor (head to soles, + a little)

/// where the robot can drop in near the player (_px, _py): [x, start y (its hips)] or undefined.
/// 150-260 px to one side (either), on a floor within 120 px of the player's height, with KD_ROBOT_TALL of open air
function kd_robot_spawn_spot(_px, _py, _x0, _x1)
{
    var _s0 = choose(-1, 1);
    for (var _try = 0; _try < 24; _try++)
    {
        var _side = ((_try mod 2) == 0) ? _s0 : -_s0;
        var _cx = clamp(_px + _side * random_range(150, 260), _x0, _x1);
        if (abs(_cx - _px) < 90) continue;                                     // (squeezed against a wall: too close)
        var _fy = -1;
        for (var _yy = _py - 40; _yy < room_height; _yy += 2)
            if (position_meeting(_cx, _yy, obj_solid) || position_meeting(_cx - 18, _yy, obj_solid) || position_meeting(_cx + 18, _yy, obj_solid)) { _fy = _yy; break; }
        if (_fy < 0 || abs(_fy - _py) > 120) continue;
        var _free = 0;                                                         // open air above that floor
        for (var _h = 8; _h <= 220; _h += 8)
        {
            if (collision_rectangle(_cx - 26, _fy - _h, _cx + 26, _fy - _h + 7, obj_solid, false, true) != noone) break;
            _free = _h;
        }
        if (_free < KD_ROBOT_TALL) continue;
        var _stand = _fy - KD_ROBOT_FOOT * KD_ROBOT_SCALE;
        return [_cx, min(_stand, _fy - _free + 96)];                          // it starts just under the ceiling and flies down
    }
    return undefined;
}

function kd_robot_set(_s) { state = _s; st_t = 0; }

/// the floor under the robot (the highest solid below its hips)
/// (never below the chamber's main floor: over a pit / gap it used to find nothing, take the bottom of the map
/// as its floor and sink out of the room)
function kd_robot_floor()
{
    var _lim = kd_robot_floor_max();
    for (var _yy = max(0, y); _yy < _lim; _yy += 2)
    {
        if (position_meeting(x, _yy, obj_solid) || position_meeting(x - 18, _yy, obj_solid) || position_meeting(x + 18, _yy, obj_solid)) return _yy;
    }
    return _lim;
}

/// the lowest floor the robot may stand on: the generated chamber's main floor, else the bottom of the room
function kd_robot_floor_max()
{
    if (instance_exists(obj_room_gen)) return obj_room_gen.floor_row * obj_room_gen.cell;
    return room_height;
}

/// keep TITAN STEEL inside the map: between the chamber walls, its head under the ceiling, its feet above the floor
#macro KD_ROBOT_HEAD  92        // px from its hips up to the top of its head
function kd_robot_keep_in()
{
    x = clamp(x, kd_robot_xmin(40), kd_robot_xmax(40));
    var _top = (instance_exists(obj_room_gen) ? obj_room_gen.cy0 * obj_room_gen.cell : 0) + KD_ROBOT_HEAD;
    var _bot = kd_robot_floor_max() - KD_ROBOT_FOOT * KD_ROBOT_SCALE;
    y = clamp(y, min(_top, _bot), _bot);
}

// ---------------------------------------------------------------- poses
/// both blasters point at the floor: hand thrusters on, legs dangling
function kd_robot_pose_thrust(_k)
{
    var _f = (t div 4) mod 2;
    parts[KD_RB_ARM_R].ang  = -10 * _k;
    parts[KD_RB_HAND_R].ang = (-20 + _f) * _k;
    parts[KD_RB_ARM_L].ang  = 12 * _k;
    parts[KD_RB_HAND_L].ang = (24 - _f) * _k;
    parts[KD_RB_SHLD_L].oy  = -1 / KD_ROBOT_SCALE;
    parts[KD_RB_SHLD_R].oy  = -1 / KD_ROBOT_SCALE;
    parts[KD_RB_LEG_L].ang  = (-3 + ((t div 10) mod 2) * 2) * _k;
    parts[KD_RB_LEG_R].ang  = (3 - ((t div 10) mod 2) * 2) * _k;
    parts[KD_RB_LEG_L].oy   = 1 / KD_ROBOT_SCALE;
    parts[KD_RB_LEG_R].oy   = 1 / KD_ROBOT_SCALE;
}
/// both blasters raised to the ceiling (overload, dive)
function kd_robot_pose_arms_up(_k)
{
    var _r = angle_difference(75, kd_robot_native(KD_RB_HAND_R));
    var _l = angle_difference(105, kd_robot_native(KD_RB_HAND_L));
    parts[KD_RB_ARM_R].ang  = _r * 0.45 * _k;
    parts[KD_RB_HAND_R].ang = _r * 0.55 * _k;
    parts[KD_RB_ARM_L].ang  = _l * 0.45 * _k;
    parts[KD_RB_HAND_L].ang = _l * 0.55 * _k;
    parts[KD_RB_SHLD_L].ang = -12 * _k;
    parts[KD_RB_SHLD_R].ang = 12 * _k;
}
/// (robot) raise the firing arm so its blaster points along aim (shoulder + elbow share the turn)
function kd_robot_aim()
{
    var _local = kd_robot_wdir(aim);
    var _arm = (hand == KD_RB_HAND_L) ? KD_RB_ARM_L : KD_RB_ARM_R;
    var _sh  = parts[parts[_arm].par];
    var _tot = clamp(angle_difference(_local - kd_robot_native(hand), _sh.wa), -115, 115);
    parts[_arm].ang = _tot * 0.45;
    parts[hand].ang = _tot * 0.55 + ((state == "fire" && st_t < 6) ? 8 : 0);       // a kick when it fires
}

// ---------------------------------------------------------------- Step
/// (robot) one step: animation, moving, attacks, the laser balls and the shock waves
function kd_robot_step()
{
    if (kd_robot_paused()) return;
    kd_robot_keep_in();                                     // never outside the map (it flies, dives and drops)
    t += 1;
    st_t += 1;
    if (hit_flash > 0) hit_flash -= 1;
    if (state == "dead") { kd_robot_dead_step(); return; }
    if (hp <= 0 || ko > 0) { kd_robot_die(); return; }

    // burning / frozen / shocked come from obj_kd_npc; frozen or shocked = stalls
    kd_npc_status_step();
    walking = false;
    var _stunned = (freeze > 0 || shock > 0);
    enraged = (hp < hp_max * 0.5);
    var _p = instance_exists(obj_player) ? instance_find(obj_player, 0) : noone;
    var _floor  = kd_robot_floor();
    var _stand  = _floor - KD_ROBOT_FOOT * KD_ROBOT_SCALE;      // hips height when standing
    var _hover  = _stand - KD_ROBOT_HOVER;

    // the robot always faces the camera (no flipping)
    facing = 1;
    face_draw = 1;

    // ---------- retro idle: a 4-frame loop that moves the parts by whole pixels ----------
    for (var _i = 0; _i < array_length(parts); _i++) { parts[_i].ang = 0; parts[_i].ox = 0; parts[_i].oy = 0; }
    var _u   = 1 / KD_ROBOT_SCALE;                          // one world pixel, in art pixels
    var _f   = (t div round(60 / KD_ROBOT_IDLE_FPS)) mod 4;
    var _bob = [0, 1, 2, 1];
    var _hob = _bob[(t div 8) mod 4];                       // the hover bob (slower)
    parts[KD_RB_BODY].oy   = _bob[_f] * _u;                                   // chest goes down 2 px and back
    parts[KD_RB_HEAD].oy   = (_bob[(_f + 3) mod 4] - _bob[_f]) * _u;          // the head lags one frame behind
    parts[KD_RB_SHLD_L].oy = ((_f == 2) ? 1 : 0) * _u;                        // shoulder pads settle on the low frame
    parts[KD_RB_SHLD_R].oy = parts[KD_RB_SHLD_L].oy;
    parts[KD_RB_HAND_L].oy = ((_f == 3 || _f == 0) ? 1 : 0) * _u;             // the blasters swing a frame later
    parts[KD_RB_HAND_R].oy = parts[KD_RB_HAND_L].oy;

    // ---------- falling (only when not hovering and not on the ground) ----------
    if (!hovering && !on_ground && state != "slam_dive")
    {
        vsp = min(vsp + 0.25, 7);
        if (y + vsp >= _stand) { y = _stand; vsp = 0; on_ground = true; kd_robot_land(2); }
        else y += vsp;
    }
    else if (!hovering) y = _stand;

    if (_stunned)
    {
        // a frozen / shocked robot drops out of the air
        if (hovering) { hovering = false; on_ground = false; kd_robot_set("recover"); }
        kd_robot_pose();
        kd_robot_balls_step(_p);
        kd_robot_waves_step(_p);
        return;
    }

    switch (state)
    {
        case "descend":         // thrusters on, coming down (also how it arrives)
            kd_robot_pose_thrust(1);
            y += max(0.8, min(2.4, (_stand - y) * 0.06));
            if (y >= _stand)
            {
                y = _stand; hovering = false; on_ground = true;
                kd_robot_land(1.5);
                kd_robot_set(entered ? "idle" : "enter");
            }
            break;

        case "enter":           // a little roar
            parts[KD_RB_HEAD].ang = (((st_t div 4) mod 2) * 2 - 1) * 5;
            parts[KD_RB_HEAD].oy  = -2 * _u;
            kd_robot_pose_arms_up(min(1, st_t / 12) * 0.5);
            // the cinematic intro banner (scr_kd_boss_intro): name + portrait of the head with glowing eyes
            if (st_t == 1) kd_boss_intro_start("TITAN", "STEEL", spr_robot_head, 0, [[20, 46], [40, 46]], KD_ROBOT_NEON);
            if (st_t == 12) kd_shake(5);                       // (no sound here: the intro plays snd_boss)
            if (st_t > 70 && !kd_boss_intro_active()) { entered = true; kd_robot_set("idle"); }   // waits for the banner
            break;

        case "idle":
            if (st_t > (enraged ? 25 : 45) && instance_exists(_p)) kd_robot_think(_p);
            break;

        case "walk":
            var _dir = sign(target_x - x);
            var _spd = KD_ROBOT_WALK * (enraged ? 1.4 : 1);
            if (abs(target_x - x) <= _spd || st_t > 260) { kd_robot_start_laser(); break; }
            x = clamp(x + _dir * _spd, kd_robot_xmin(50), kd_robot_xmax(50));
            walk_ph += 0.11 * (enraged ? 1.4 : 1);
            var _sw = sin(walk_ph);
            // a heavy stomp: lift one leg, then the other, rocking over the planted foot
            parts[KD_RB_LEG_L].oy   = -max(0, _sw) * 7;
            parts[KD_RB_LEG_R].oy   = -max(0, -_sw) * 7;
            parts[KD_RB_LEG_L].ang  = -max(0, _sw) * 6;
            parts[KD_RB_LEG_R].ang  = max(0, -_sw) * 6;
            parts[KD_RB_HIPS].oy    = -abs(_sw) * 1.5;
            parts[KD_RB_HIPS].ang   = -_sw * 2;
            parts[KD_RB_BODY].ang  += -_sw * 2;
            parts[KD_RB_HEAD].ang  += _sw * 2;
            parts[KD_RB_ARM_L].ang += _sw * 6;
            parts[KD_RB_ARM_R].ang += _sw * 6;
            var _step = floor(walk_ph / pi);
            if (_step != last_step) { last_step = _step; kd_shake(1.5); kd_sfx_p(snd_land, 0.55, 0.05, 0.5); }
            break;

        case "lift":            // point the hands down and rise on the thrusters
            kd_robot_pose_thrust(min(1, st_t / 8));
            if (st_t < 8) { parts[KD_RB_HIPS].oy = st_t * 0.6; break; }       // a small crouch first
            if (st_t == 8) { kd_sfx_p(snd_dash, 0.5, 0.05, 0.8); kd_land_fx(x, _floor, 1.4); }
            hovering = true; on_ground = false;
            y = max(_hover, y - 1.8);
            if (y <= _hover || st_t > 80) kd_robot_set(lift_next);
            break;

        case "fly":             // hover across to target_x, leaning into it
            kd_robot_pose_thrust(1);
            var _fd  = sign(target_x - x);
            var _fs  = KD_ROBOT_FLY * (enraged ? 1.3 : 1);
            x = clamp(x + _fd * _fs, kd_robot_xmin(50), kd_robot_xmax(50));
            y = _hover + _hob;                       // retro hover bob
            parts[KD_RB_HIPS].ang = -_fd * facing * 6;
            if (abs(target_x - x) <= _fs || st_t > 300)
            {
                if (fly_next == "laser") kd_robot_start_laser();
                else kd_robot_set("descend");
            }
            break;

        case "charge":          // aim a blaster at the player
        case "fire":
            if (hovering)
            {
                kd_robot_pose_thrust(1);
                y = _hover + _hob;
            }
            kd_robot_laser_step(_p);
            break;

        case "slam_wind":       // INTENSE: hover over the player, shake, a red marker on the floor... then dive
            kd_robot_pose_thrust(1);
            var _delay = enraged ? 45 : KD_ROBOT_SLAM_DELAY;
            if (instance_exists(_p) && st_t < _delay * 0.65) x = clamp(x + clamp(_p.x - x, -2.6, 2.6), kd_robot_xmin(50), kd_robot_xmax(50));
            y = _hover - 14 + (((t div 2) mod 2) * 2 - 1);                     // higher up, trembling
            parts[KD_RB_HIPS].ox = (((t div 2) mod 2) * 2 - 1) * _u;
            parts[KD_RB_HEAD].ang = -8;                                         // looking down at you
            if (st_t mod 12 == 1) kd_sfx_p(snd_ui_open, 0.6 + st_t * 0.012, 0, 0.5);
            if (st_t >= _delay) { hovering = false; on_ground = false; vsp = 0; kd_robot_set("slam_dive"); kd_sfx_p(snd_dash, 0.4, 0, 1); }
            break;

        case "slam_dive":
            kd_robot_pose_arms_up(1);
            parts[KD_RB_LEG_L].ang = 4; parts[KD_RB_LEG_R].ang = -4;
            y += 9;
            if (y >= _stand) { y = _stand; on_ground = true; kd_robot_slam_impact(_floor); }
            break;

        case "barrage_wind":    // INTENSE: plant, raise both blasters, eyes go red, the room trembles...
            var _bd = enraged ? 50 : KD_ROBOT_BARRAGE_DELAY;
            var _k  = min(1, st_t / 20);
            kd_robot_pose_arms_up(_k);
            parts[KD_RB_HIPS].oy = 3 * _k * _u;                                 // braced
            parts[KD_RB_LEG_L].ang = 6 * _k; parts[KD_RB_LEG_R].ang = -6 * _k;
            parts[KD_RB_HEAD].ang = 6 * _k + ((st_t > _bd * 0.6) ? (((t div 2) mod 2) * 4 - 2) : 0);
            kd_shake(min(2.5, st_t * 0.035));
            if (st_t mod 10 == 1) kd_sfx_p(snd_ui_open, 0.4 + st_t * 0.012, 0, 0.5);
            if (st_t >= _bd) { kd_robot_set("barrage_fire"); shots_left = enraged ? 12 : 8; }
            break;

        case "barrage_fire":    // a fan of laser balls at the ceiling; they come back down in pieces
            kd_robot_pose_arms_up(1);
            parts[KD_RB_HIPS].oy = 3 * _u;
            if (st_t mod 5 == 1 && shots_left > 0)
            {
                var _h = (shots_left mod 2 == 0) ? KD_RB_HAND_R : KD_RB_HAND_L;
                parts[_h].ang += 10;
                kd_robot_pose();
                var _m = kd_robot_muzzle(_h);
                array_push(bolts, { x : _m[0], y : _m[1], dir : _m[2] + random_range(-22, 22), spd : random_range(3.4, 4.2), gen : 1, b : 0, life : 260 });
                shots_left -= 1;
                kd_shake(2);
                kd_sfx_p(snd_shoot, 0.6, 0.08, 0.7);
            }
            if (shots_left <= 0 && st_t > 20) { recover_len = 50; kd_robot_set("recover"); }
            break;

        case "rocket_wind":     // ROCKET FIST: aim a hand at the player, it shakes and sputters...
        case "rocket_out":      // ...the hand is off, flying (kd_robot_fist_step), the arm stays pointed
            kd_robot_rocket_step(_p);
            break;

        case "recover":         // catching its breath = your chance to hit it
            if (hovering) { kd_robot_pose_thrust(1); y = _hover + _hob; }
            else
            {
                parts[KD_RB_HEAD].oy  += 1 * _u;
                parts[KD_RB_HEAD].ang = -4;
                parts[KD_RB_HIPS].oy  = ((st_t < recover_len * 0.5) ? 2 : 1) * _u;
            }
            if (st_t > recover_len)
            {
                recover_len = enraged ? 20 : 32;
                kd_robot_set(hovering ? "descend" : "idle");
            }
            break;
    }

    kd_robot_pose();
    if (state == "charge" || state == "fire" || state == "rocket_wind" || state == "rocket_out") { kd_robot_aim(); kd_robot_pose(); }
    kd_robot_fist_step(_p);

    // dust kicked up under the thrusters
    if (hovering && t mod 14 == 0 && _floor - y < 160) kd_land_fx(x + random_range(-14, 14), _floor, 0.8);

    // touching the robot hurts
    if (instance_exists(_p) && place_meeting(x, y, obj_player)) kd_player_damage(12, x, y - 20);
    kd_robot_balls_step(_p);
    kd_robot_waves_step(_p);
}

function kd_robot_land(_v)
{
    kd_shake(min(10, 3 + _v * 1.2));
    kd_sfx_p(snd_land, 0.45, 0.05, 1);
    var _fy = y + KD_ROBOT_FOOT * KD_ROBOT_SCALE;
    kd_land_fx(x - 24, _fy, 1.3);                  // landing smoke (scr_kd_hitfx)
    kd_land_fx(x + 24, _fy, 1.3);
    kd_land_fx(x, _fy, 1.7);
}

/// the dive slam hits the floor: a big shake, shock waves both ways, and anyone underneath gets flattened
function kd_robot_slam_impact(_floor)
{
    kd_shake(12);
    global.kd_flash = max(global.kd_flash, 0.25);
    kd_sfx_p(snd_land, 0.3, 0, 1);
    kd_sfx_p(snd_ricochet, 0.5, 0, 0.8);
    kd_land_fx(x - 40, _floor, 1.6);
    kd_land_fx(x + 40, _floor, 1.6);
    kd_land_fx(x, _floor, 2.2);
    for (var _d = -1; _d <= 1; _d += 2) array_push(waves, { x : x + _d * 20, fy : _floor, dir : _d, spd : enraged ? 3.8 : 3.2, life : 150 });
    if (instance_exists(obj_player))
    {
        var _me = id;
        with (obj_player)
        {
            if (abs(x - _me.x) < 55 && y > _floor - 60)
            {
                var _px0 = x, _py0 = y, _sh = kd_shield_up(shield_fx);
                kd_player_damage(KD_ROBOT_SLAM_DMG, _me.x, _floor);
                if (!_sh && x == _px0 && y == _py0) kd_tumble_start(_me.x, _floor + 10, 0.8);
            }
        }
    }
    recover_len = 50;
    kd_robot_set("recover");
}

/// pick the next move
function kd_robot_think(_p)
{
    var _d = abs(_p.x - x);
    var _r = irandom(99);
    intense_cd -= 1;
    if (intense_cd <= 0 && _r < (enraged ? 60 : 45))
    {
        // an INTENSE move, with a warning
        intense_cd = enraged ? 2 : 3;
        if (irandom(1) == 0) { lift_next = "slam_wind"; kd_robot_set("lift"); }
        else kd_robot_set("barrage_wind");
        return;
    }
    if (_d > 220 || _r < 35)
    {
        // walk to a spot beside the player
        var _side = (irandom(1) == 0) ? -1 : 1;
        target_x = clamp(_p.x + _side * irandom_range(90, 150), kd_robot_xmin(70), kd_robot_xmax(70));
        if (abs(target_x - x) < 30) target_x = clamp(x - sign(_p.x - x) * 80, kd_robot_xmin(70), kd_robot_xmax(70));
        kd_robot_set("walk");
    }
    else if (_r < 65)
    {
        // fly over to the other side of the player
        target_x = clamp(_p.x + sign(_p.x - x) * irandom_range(80, 140), kd_robot_xmin(70), kd_robot_xmax(70));
        lift_next = "fly";
        fly_next  = (irandom(1) == 0) ? "laser" : "descend";
        kd_robot_set("lift");
    }
    else if (_r < 83 && _d > 50) kd_robot_start_rocket();
    else kd_robot_start_laser();
}

// ---------------------------------------------------------------- rocket fist
function kd_robot_start_rocket()
{
    hand = KD_RB_HAND_R;                 // the hand on the player's side
    if (instance_exists(obj_player) && obj_player.x < x) hand = KD_RB_HAND_L;
    kd_robot_set("rocket_wind");
}

/// (robot) a point of the art on the flying fist (the hand's pivot = its wrist sits at fist.x, fist.y)
function kd_robot_fist_point(_cx, _cy)
{
    var _p  = parts[fist.hand];
    var _vx = (_cx - _p.px) * KD_ROBOT_SCALE;
    var _vy = (_cy - _p.py) * KD_ROBOT_SCALE;
    return [fist.x + _vx * dcos(fist.wa) + _vy * dsin(fist.wa), fist.y - _vx * dsin(fist.wa) + _vy * dcos(fist.wa)];
}
/// the fist's knuckles / muzzle end in the world
function kd_robot_fist_front()
{
    return (fist.hand == KD_RB_HAND_L) ? kd_robot_fist_point(82, 169) : kd_robot_fist_point(207, 170);
}

/// (robot) the wind-up and the wait while the fist is out
function kd_robot_rocket_step(_p)
{
    var _wind = enraged ? 22 : KD_ROBOT_FIST_WIND;
    if (state == "rocket_wind")
    {
        // the arm follows the player, then locks for the last few steps so you can dodge
        if (instance_exists(_p) && st_t < _wind - 8)
        {
            var _m = kd_robot_muzzle(hand);
            var _want = point_direction(_m[0], _m[1], _p.x, _p.y - 13);
            aim = (st_t == 1) ? _want : aim + angle_difference(_want, aim) * 0.2;
        }
        parts[KD_RB_BODY].ang += -5;                                  // pulls the arm back
        parts[KD_RB_HEAD].ang += 4;
        parts[hand].ox = (((t div 2) mod 2) * 2 - 1) * 1.5;          // the hand rattles on its wrist
        if (st_t mod 8 == 1) kd_sfx_p(snd_ui_open, 0.7 + st_t * 0.02, 0, 0.45);
        if (st_t >= _wind)
        {
            // BLAST OFF: the hand leaves the arm
            kd_robot_pose(); kd_robot_aim(); kd_robot_pose();
            var _h = parts[hand];
            fist = { hand : hand, x : _h.wx, y : _h.wy, wa : _h.wa, dir : aim, spd : KD_ROBOT_FIST_SPD * (enraged ? 1.2 : 1),
                     phase : "out", dist : 0, t : 0, hit : false, trail : [] };
            kd_robot_set("rocket_out");
            kd_shake(4);
            kd_sfx_p(snd_dash, 0.6, 0.05, 1);
            kd_sfx_p(snd_shoot, 0.4, 0.05, 0.8);
            kd_land_fx(_h.wx, _h.wy + 6, 0.9);                         // a puff from the empty wrist
        }
    }
    else
    {
        parts[KD_RB_BODY].ang += (st_t < 8) ? 7 : 2;                  // the kick of the launch
        if (!is_struct(fist)) { recover_len = enraged ? 22 : 36; kd_robot_set("recover"); }
    }
}

/// (robot) the flying fist: out in a straight line, bounce off what it hits, home back to the wrist and snap on
function kd_robot_fist_step(_p)
{
    if (!is_struct(fist)) return;
    var _f = fist;
    _f.t += 1;
    array_push(_f.trail, [_f.x, _f.y]);
    if (array_length(_f.trail) > 10) array_delete(_f.trail, 0, 1);
    if (_f.phase == "out")
    {
        var _nx = _f.x + lengthdir_x(_f.spd, _f.dir);
        var _ny = _f.y + lengthdir_y(_f.spd, _f.dir);
        var _fr = kd_robot_fist_front();
        if (kd_robot_solid(_fr[0] + lengthdir_x(_f.spd, _f.dir), _fr[1] + lengthdir_y(_f.spd, _f.dir)) || _f.dist >= KD_ROBOT_FIST_RANGE || _f.t > 90)
        {
            // CLANG: hits the wall / floor (or runs out of range) and turns back
            if (_f.dist < KD_ROBOT_FIST_RANGE && _f.t <= 90)
            {
                kd_vfx_impact(_fr[0], _fr[1], _f.dir + 180, false, -1, 0, 100000, 1.3);
                kd_shake(5);
                kd_sfx_p(snd_ricochet, 0.6, 0.05, 0.9);
            }
            _f.phase = "stop";
            _f.t = 0;
        }
        else { _f.x = _nx; _f.y = _ny; _f.dist += _f.spd; }
    }
    else if (_f.phase == "stop")
    {
        // a short hang in the air (sputtering), so it reads like a rocket turning around
        _f.x += (((_f.t div 2) mod 2) * 2 - 1) * 0.6;
        if (_f.t >= 14) { _f.phase = "back"; _f.spd = 1.5; _f.t = 0; kd_sfx_p(snd_dash, 0.8, 0.05, 0.6); }
    }
    else
    {
        // fly back to the wrist, faster and faster, and snap on
        var _w = parts[_f.hand];
        _f.spd = min(_f.spd + 0.45, 11);
        var _d = point_distance(_f.x, _f.y, _w.wx, _w.wy);
        if (_d <= _f.spd + 2 || _f.t > 160)
        {
            fist = -1;
            kd_shake(3);
            kd_sfx_p(snd_land, 1.3, 0.05, 0.7);                          // clunk
            kd_vfx_impact(_w.wx, _w.wy, 90, false, KD_ROBOT_NEON, 0, 100000, 0.6);
            return;
        }
        var _dir = point_direction(_f.x, _f.y, _w.wx, _w.wy);
        _f.x += lengthdir_x(_f.spd, _dir);
        _f.y += lengthdir_y(_f.spd, _dir);
        _f.dir = _dir + 180;                                            // still knuckles-first away from the robot
    }
    // smashing into the player (once per trip out, and once on the way back)
    if (instance_exists(_p))
    {
        var _fc = kd_robot_fist_front();
        var _mx = (_fc[0] + _f.x) / 2, _my = (_fc[1] + _f.y) / 2;
        if (point_distance(_mx, _my, _p.x, _p.y - 13) < 16 && !_f.hit)
        {
            _f.hit = true;
            kd_player_damage(KD_ROBOT_FIST_DMG, _mx, _my);
        }
        if (_f.phase == "back" && _f.t == 1) _f.hit = false;             // it can hit you again on the way back
    }
}

function kd_robot_start_laser()
{
    shots_left = (enraged && !hovering) ? 2 : 1;
    hand = KD_RB_HAND_R;                 // the blaster on the player's side
    if (instance_exists(obj_player) && obj_player.x < x) hand = KD_RB_HAND_L;
    kd_robot_set("charge");
}

// ---------------------------------------------------------------- laser ball
/// (robot) charging and firing a laser ball
function kd_robot_laser_step(_p)
{
    var _charge = enraged ? 34 : 48;
    // the aim follows the player, and locks for the last few steps so you can dodge
    if (instance_exists(_p) && state == "charge" && st_t < _charge - 10)
    {
        var _m = kd_robot_muzzle(hand);
        var _want = point_direction(_m[0], _m[1], _p.x, _p.y - 13);
        aim = (st_t == 1) ? _want : aim + angle_difference(_want, aim) * 0.15;
    }
    // wind-up: lean back, head cocked toward the target
    parts[KD_RB_BODY].ang += 4;
    parts[KD_RB_HEAD].ang += -6;
    if (state == "charge")
    {
        if (st_t == 1) kd_sfx_p(snd_ui_open, 0.5, 0, 0.6);
        if (st_t >= _charge)
        {
            kd_robot_set("fire");
            kd_robot_pose(); kd_robot_aim(); kd_robot_pose();
            var _m2 = kd_robot_muzzle(hand);
            array_push(bolts, { x : _m2[0], y : _m2[1], dir : aim, spd : enraged ? 4 : 3.3, gen : 0, b : 0, life : 300 });
            kd_shake(3);
            kd_sfx_p(snd_shoot, 0.45, 0.05, 1);
        }
    }
    else
    {
        parts[KD_RB_BODY].ang += (st_t < 6) ? 6 : 0;               // recoil
        if (st_t >= 18)
        {
            shots_left -= 1;
            if (shots_left > 0)
            {
                hand = (hand == KD_RB_HAND_L) ? KD_RB_HAND_R : KD_RB_HAND_L;     // the other blaster
                kd_robot_set("charge");
                st_t = 14;                                                    // a shorter charge
            }
            else kd_robot_set("recover");
        }
    }
}

/// size of a laser ball: 0 = the big one, 1 = the balls it breaks into, 2 = the tiny ones
function kd_robot_ball_r(_gen) { return (_gen == 0) ? 6 : ((_gen == 1) ? 3 : 1.8); }

/// the laser balls: the big one breaks into smaller balls when it hits something, those break into tiny ones
function kd_robot_balls_step(_p)
{
    for (var _i = array_length(bolts) - 1; _i >= 0; _i--)
    {
        var _b = bolts[_i];
        _b.life -= 1;
        var _nx = _b.x + lengthdir_x(_b.spd, _b.dir);
        var _ny = _b.y + lengthdir_y(_b.spd, _b.dir);
        var _dead = (_b.life <= 0);
        if (!_dead && kd_robot_solid(_nx, _ny))
        {
            var _fx = kd_robot_solid(_nx, _b.y), _fy = kd_robot_solid(_b.x, _ny);
            if (!_fx && !_fy) { _fx = true; _fy = true; }
            var _rd = kd_robot_reflect(_b.dir, _fx, _fy);
            if (_b.gen == 0)
            {
                // the big ball bursts into a fan of smaller balls
                var _n = enraged ? 6 : 4;
                for (var _k = 0; _k < _n; _k++)
                {
                    var _bd = _rd + lerp(-30, 30, _k / (_n - 1)) + random_range(-5, 5);
                    array_push(bolts, { x : _b.x, y : _b.y, dir : _bd, spd : random_range(3, 4.2), gen : 1, b : 0, life : 240 });
                }
                kd_vfx_impact(_b.x, _b.y, _rd, false, -1, 0, 100000, 1.2);
                kd_shake(3);
                kd_sfx_p(snd_ricochet, 0.8, 0.1, 0.7);
                _dead = true;
            }
            else if (_b.gen == 1)
            {
                // a ball breaks into 2 tiny ones
                for (var _k2 = -1; _k2 <= 1; _k2 += 2)
                    array_push(bolts, { x : _b.x, y : _b.y, dir : _rd + _k2 * random_range(16, 28), spd : _b.spd * 0.9, gen : 2, b : 0, life : 160 });
                kd_sfx_p(snd_ricochet, 1.2, 0.15, 0.25);
                _dead = true;
            }
            else
            {
                _b.b += 1;
                _b.dir = _rd;
                if (_b.b >= 2) _dead = true;
            }
        }
        else if (!_dead) { _b.x = _nx; _b.y = _ny; }
        // touching you
        if (!_dead && instance_exists(_p) && point_distance(_b.x, _b.y, _p.x, _p.y - 13) < kd_robot_ball_r(_b.gen) + 6)
        {
            var _dmg = KD_ROBOT_SHARD_DMG;
            if (_b.gen == 0) _dmg = KD_ROBOT_BALL_DMG; else if (_b.gen == 1) _dmg = KD_ROBOT_BOLT_DMG;
            kd_player_damage(_dmg, _b.x, _b.y);
            _dead = true;
        }
        if (_dead) array_delete(bolts, _i, 1);
    }
}

/// the shock waves from the dive slam: run along the floor until they hit a wall - jump over them
function kd_robot_waves_step(_p)
{
    for (var _i = array_length(waves) - 1; _i >= 0; _i--)
    {
        var _w = waves[_i];
        _w.life -= 1;
        _w.x += _w.dir * _w.spd;
        var _dead = (_w.life <= 0) || kd_robot_solid(_w.x + _w.dir * 4, _w.fy - 4) || !kd_robot_solid(_w.x, _w.fy + 2);
        if (!_dead && instance_exists(_p) && abs(_p.x - _w.x) < 7 && _p.y > _w.fy - 6 && _p.y < _w.fy + 6)
        {
            kd_player_damage(KD_ROBOT_WAVE_DMG, _w.x, _w.fy);
            _dead = true;
        }
        if (_dead) array_delete(waves, _i, 1);
    }
}

// ---------------------------------------------------------------- death
function kd_robot_die()
{
    kd_robot_set("dead");
    if (is_struct(fist)) { parts[fist.hand].wx = fist.x; parts[fist.hand].wy = fist.y; parts[fist.hand].wa = fist.wa; }   // the fist falls where it is
    fist = -1;
    bolts = [];
    waves = [];
    ko = 0; burn = 0; freeze = 0; shock = 0;
    floor_y = kd_robot_floor();
    // every part flies off its joint (from where it is drawn now)
    var _sg = (face_draw >= 0) ? 1 : -1;
    for (var _i = 0; _i < array_length(parts); _i++)
    {
        var _p = parts[_i];
        _p.wx = x + (_p.wx - x) * face_draw;
        _p.wa = _p.wa * _sg;
        _p.sx = _sg;
        _p.vx = (_p.wx - x) * 0.06 + random_range(-1.5, 1.5);
        _p.vy = random_range(-5.5, -2.5);
        _p.va = random_range(-12, 12);
    }
    // the head comes off as a trophy you can pick up and carry (scr_kd_boss_head)
    var _hd = parts[KD_RB_HEAD];
    _hd.vy = random_range(-6, -4.5);                                  // it pops up highest
    kd_boss_head_spawn(_hd);
    _hd.gone = true;
    kd_chips_add(KD_ROBOT_REWARD);
    kd_toast("TITAN STEEL defeated! +" + string(KD_ROBOT_REWARD) + " chips" + (KD_ROBOT_TEST && (room == rm_lobby || kd_gen_room()) ? "  (B = fight again)" : ""), KD_ROBOT_NEON);
    kd_shake(10);
    global.kd_flash = max(global.kd_flash, 0.35);
}

function kd_robot_dead_step()
{
    // explosions pop off the wreck for a second
    if (st_t < 70 && st_t mod 8 == 0)
    {
        var _p = parts[irandom(array_length(parts) - 1)];
        kd_vfx_impact(_p.wx, _p.wy, random(360), false, -1, 0, 100000, 1.6);
        var _fx = instance_create_depth(_p.wx, _p.wy, -50, obj_kd_fx);
        _fx.kind = "boom";
        _fx.r    = random_range(14, 24);
        _fx.life = 20;
        kd_shake(5);
        kd_sfx_p(snd_land, 0.4, 0.1, 0.8);
    }
    for (var _i = 0; _i < array_length(parts); _i++)
    {
        var _q = parts[_i];
        if (_q.rest) continue;
        _q.vy = min(_q.vy + 0.22, 6);
        _q.wx += _q.vx;
        _q.wy += _q.vy;
        _q.wa += _q.va;
        if (_q.wy >= floor_y - 6 && _q.vy > 0)
        {
            _q.wy = floor_y - 6;
            if (abs(_q.vy) < 1.2) { _q.rest = true; _q.wa = round(_q.wa / 90) * 90; kd_land_fx(_q.wx, floor_y, 0.7); }
            else { _q.vy *= -0.35; _q.vx *= 0.6; _q.va *= 0.5; }
        }
        _q.wx = clamp(_q.wx, kd_robot_xmin(10), kd_robot_xmax(10));
    }
    if (st_t > 300) instance_destroy();
}

// ---------------------------------------------------------------- Draw
/// a thruster flame out of a muzzle: [x, y, direction]
function kd_robot_flame(_m, _big)
{
    var _fl = [7, 10, 8, 12];
    var _L  = _fl[(t div 3) mod 4] * (_big ? 1.6 : 1);
    var _w  = 3 * (_big ? 1.3 : 1);
    var _tx = _m[0] + lengthdir_x(_L, _m[2]), _ty = _m[1] + lengthdir_y(_L, _m[2]);
    var _ax = lengthdir_x(_w, _m[2] + 90), _ay = lengthdir_y(_w, _m[2] + 90);
    var _neon = enraged ? KD_ROBOT_RAGE : KD_ROBOT_NEON;
    draw_circle_colour(_m[0], _m[1], _w * 2.6, merge_colour(c_black, _neon, 0.6), c_black, false);
    draw_triangle_colour(_m[0] + _ax, _m[1] + _ay, _m[0] - _ax, _m[1] - _ay, _tx, _ty, _neon, _neon, c_black, false);
    draw_triangle_colour(_m[0] + _ax * 0.45, _m[1] + _ay * 0.45, _m[0] - _ax * 0.45, _m[1] - _ay * 0.45,
                         _m[0] + lengthdir_x(_L * 0.55, _m[2]), _m[1] + lengthdir_y(_L * 0.55, _m[2]), c_white, c_white, _neon, false);
}

function kd_robot_draw()
{
    var _s = KD_ROBOT_SCALE;
    var _a = 1;
    var _dead = (state == "dead");
    if (_dead) _a = clamp((300 - st_t) / 60, 0, 1);
    var _neon = enraged ? KD_ROBOT_RAGE : KD_ROBOT_NEON;
    var _fd = face_draw;
    var _sg = (_fd >= 0) ? 1 : -1;
    var _floor = kd_robot_floor();

    if (!_dead)
    {
        // shadow (smaller the higher it flies)
        var _h = clamp(1 - (_floor - (y + KD_ROBOT_FOOT * _s)) / 200, 0.3, 1);
        draw_set_alpha(0.3 * _h);
        draw_set_colour(c_black);
        draw_ellipse(x - 40 * _s * _h, _floor - 3, x + 40 * _s * _h, _floor + 2, false);
        draw_set_alpha(1);
        // INTENSE warning: a flashing red marker where the dive slam will land
        if (state == "slam_wind" && (t div 4) mod 2 == 0)
        {
            draw_set_alpha(0.55);
            draw_set_colour(KD_ROBOT_RAGE);
            draw_rectangle(x - 55, _floor - 3, x + 55, _floor - 1, false);
            draw_rectangle(x - 55, _floor - 9, x - 53, _floor - 1, false);
            draw_rectangle(x + 53, _floor - 9, x + 55, _floor - 1, false);
            draw_set_alpha(1);
        }
    }

    // the parts
    var _col = c_white;
    if (freeze > 0) _col = make_colour_rgb(160, 210, 255);
    else if (burn > 0 && (t div 4) mod 2 == 0) _col = make_colour_rgb(255, 180, 140);
    var _ord = kd_robot_draw_order();
    for (var _i = 0; _i < array_length(_ord); _i++)
    {
        var _p = parts[_ord[_i]];
        var _c = _col;
        if (_dead && variable_struct_exists(_p, "gone")) continue;       // the head became obj_boss_head
        if (is_struct(fist) && _ord[_i] == fist.hand)
        {
            // the rocket fist, off the arm: a fading trail, a thruster flame from the wrist, then the hand itself
            var _fs = fist;
            gpu_set_blendmode(bm_add);
            for (var _tr = 0; _tr < array_length(_fs.trail); _tr++)
            {
                var _tk = (_tr + 1) / array_length(_fs.trail);
                draw_circle_colour(_fs.trail[_tr][0], _fs.trail[_tr][1], 2 + 5 * _tk, merge_colour(c_black, enraged ? KD_ROBOT_RAGE : KD_ROBOT_NEON, 0.45 * _tk), c_black, false);
            }
            if (_fs.phase != "stop" || (_fs.t div 2) mod 2 == 0)
            {
                var _ff = kd_robot_fist_front();
                // out: the flame blasts from the wrist; back: the knuckle blaster fires the other way to push it home
                if (_fs.phase == "back") kd_robot_flame([_ff[0], _ff[1], _fs.dir], false);
                else kd_robot_flame([_fs.x, _fs.y, _fs.dir + 180], _fs.phase == "out");
            }
            gpu_set_blendmode(bm_normal);
            draw_sprite_ext(_p.spr, 0, round(_fs.x), round(_fs.y), _s * _p.sq, _s, _fs.wa, _c, _a);
            if (KD_ROBOT_HIT_WHITE && hit_flash > 0)
            {
                gpu_set_fog(true, c_white, 0, 1);
                draw_sprite_ext(_p.spr, 0, round(_fs.x), round(_fs.y), _s * _p.sq, _s, _fs.wa, c_white, 0.6);
                gpu_set_fog(false, c_white, 0, 0);
            }
            continue;
        }
        if (_dead) draw_sprite_ext(_p.spr, 0, round(_p.wx), round(_p.wy), _s * _p.sx, _s, _p.wa, _c, _a);
        else draw_sprite_ext(_p.spr, 0, round(x + (_p.wx - x) * _fd), round(_p.wy), _s * _fd * _p.sq, _s, _p.wa * _sg, _c, _a);
    }
    if (KD_ROBOT_HIT_WHITE && hit_flash > 0 && !_dead)
    {
        gpu_set_fog(true, c_white, 0, 1);
        for (var _j = 0; _j < array_length(_ord); _j++)
        {
            var _q = parts[_ord[_j]];
            if (is_struct(fist) && _ord[_j] == fist.hand) continue;      // flashed with the fist above
            draw_sprite_ext(_q.spr, 0, round(x + (_q.wx - x) * _fd), round(_q.wy), _s * _fd * _q.sq, _s, _q.wa * _sg, c_white, 0.6);
        }
        gpu_set_fog(false, c_white, 0, 0);
    }

    gpu_set_blendmode(bm_add);
    if (!_dead)
    {
        // eyes: a stepped glow, red during an intense move, and a blink every few seconds
        var _f = (t div round(60 / KD_ROBOT_IDLE_FPS)) mod 4;
        var _pl = [0.5, 0.65, 0.85, 0.65];
        var _pulse = _pl[_f];
        var _intense = (state == "slam_wind" || state == "slam_dive" || state == "barrage_wind" || state == "barrage_fire");
        var _eye = _intense ? KD_ROBOT_RAGE : _neon;
        if (_intense) _pulse = ((t div 3) mod 2 == 0) ? 1 : 0.6;
        var _e1 = kd_robot_eye(131);
        var _e2 = kd_robot_eye(151);
        var _blink = (t mod 210) < 8 && !_intense && state != "charge" && state != "fire";
        if (!_blink)
        {
            draw_circle_colour(_e1[0], _e1[1], 6 * _s * 2, merge_colour(c_black, _eye, _pulse), c_black, false);
            draw_circle_colour(_e2[0], _e2[1], 6 * _s * 2, merge_colour(c_black, _eye, _pulse), c_black, false);
        }

        // hand thrusters
        var _thr = hovering || state == "descend" || (state == "lift" && st_t >= 8);
        if (_thr)
        {
            var _big = (state == "slam_wind" || state == "lift");
            if (!((state == "charge" || state == "fire") && hand == KD_RB_HAND_L)) kd_robot_flame(kd_robot_muzzle(KD_RB_HAND_L), _big);
            if (!((state == "charge" || state == "fire") && hand == KD_RB_HAND_R)) kd_robot_flame(kd_robot_muzzle(KD_RB_HAND_R), _big);
        }

        // charging: a laser ball grows in the muzzle
        if (state == "charge")
        {
            var _charge = enraged ? 34 : 48;
            var _k = clamp(st_t / _charge, 0, 1);
            var _m = kd_robot_muzzle(hand);
            var _r = 1 + 5 * _k + ((t div 3) mod 2);
            draw_circle_colour(_m[0], _m[1], _r * 2.4, merge_colour(c_black, _neon, 0.7), c_black, false);
            draw_circle_colour(_m[0], _m[1], _r, _neon, _neon, false);
            draw_circle_colour(_m[0], _m[1], _r * 0.45, c_white, c_white, false);
        }
        // overload: both blasters glow brighter and brighter
        if (state == "barrage_wind")
        {
            var _bd = enraged ? 50 : KD_ROBOT_BARRAGE_DELAY;
            var _k2 = clamp(st_t / _bd, 0, 1);
            for (var _hh = KD_RB_HAND_L; _hh <= KD_RB_HAND_R; _hh++)
            {
                var _mm = kd_robot_muzzle(_hh);
                var _rr = 2 + 6 * _k2 + ((t div 2) mod 2);
                draw_circle_colour(_mm[0], _mm[1], _rr * 2.6, merge_colour(c_black, KD_ROBOT_RAGE, 0.7), c_black, false);
                draw_circle_colour(_mm[0], _mm[1], _rr, _neon, _neon, false);
                draw_circle_colour(_mm[0], _mm[1], _rr * 0.45, c_white, c_white, false);
            }
        }
    }
    // the laser balls
    for (var _b = 0; _b < array_length(bolts); _b++)
    {
        var _o  = bolts[_b];
        var _r2 = kd_robot_ball_r(_o.gen);
        var _tx = _o.x - lengthdir_x(_o.spd * 3, _o.dir);
        var _ty = _o.y - lengthdir_y(_o.spd * 3, _o.dir);
        draw_line_width_colour(_tx, _ty, _o.x, _o.y, _r2 * 1.6, c_black, merge_colour(c_black, _neon, 0.6));      // trail
        draw_circle_colour(_o.x, _o.y, _r2 * 2.4, merge_colour(c_black, _neon, 0.7), c_black, false);             // glow
        draw_circle_colour(_o.x, _o.y, _r2, _neon, _neon, false);
        draw_circle_colour(_o.x, _o.y, _r2 * 0.45, c_white, c_white, false);                                      // hot core
    }
    // the shock waves
    for (var _wv = 0; _wv < array_length(waves); _wv++)
    {
        var _w  = waves[_wv];
        var _whs = [10, 13, 11, 14];
        var _wh = _whs[(t div 3) mod 4];
        draw_rectangle_colour(_w.x - 3, _w.fy - _wh, _w.x + 3, _w.fy, c_black, c_black, KD_ROBOT_RAGE, KD_ROBOT_RAGE, false);
        draw_rectangle_colour(_w.x - 1, _w.fy - _wh * 0.7, _w.x + 1, _w.fy, c_white, c_white, c_white, c_white, false);
        draw_rectangle_colour(_w.x - _w.dir * 14, _w.fy - 3, _w.x, _w.fy, c_black, KD_ROBOT_RAGE, KD_ROBOT_RAGE, c_black, false);
    }
    gpu_set_blendmode(bm_normal);
    // eyelids (drawn normally, over the eyes)
    if (!_dead && (t mod 210) < 8 && !(state == "slam_wind" || state == "slam_dive" || state == "barrage_wind" || state == "barrage_fire") && state != "charge" && state != "fire")
    {
        var _l1 = kd_robot_eye(131);
        var _l2 = kd_robot_eye(151);
        draw_set_colour(make_colour_rgb(34, 40, 46));
        draw_rectangle(round(_l1[0] - 6 * _s), round(_l1[1] - 4 * _s), round(_l1[0] + 6 * _s), round(_l1[1] + 4 * _s), false);
        draw_rectangle(round(_l2[0] - 6 * _s), round(_l2[1] - 4 * _s), round(_l2[0] + 6 * _s), round(_l2[1] + 4 * _s), false);
    }
    draw_set_colour(c_white);
}

/// the health bar across the top of the screen, and a big "!" over the robot before an intense move
function kd_robot_draw_gui()
{
    if (state == "dead" || kd_robot_paused() || kd_boss_intro_active()) return;
    var _w = 520, _x = 640 - _w / 2, _y = 52;
    var _col = enraged ? KD_ROBOT_RAGE : KD_ROBOT_NEON;
    draw_set_font(KD_FONT_TEXT);
    draw_set_halign(fa_center);
    draw_set_valign(fa_bottom);
    draw_set_colour(c_black);
    draw_text(641, _y - 3, "TITAN STEEL" + (enraged ? "  - ENRAGED" : ""));
    draw_set_colour(_col);
    draw_text(640, _y - 4, "TITAN STEEL" + (enraged ? "  - ENRAGED" : ""));
    draw_set_colour(make_colour_rgb(20, 22, 30));
    draw_rectangle(_x - 3, _y - 3, _x + _w + 3, _y + 12, false);
    draw_set_colour(make_colour_rgb(60, 66, 80));
    draw_rectangle(_x, _y, _x + _w, _y + 9, false);
    draw_set_colour(_col);
    draw_rectangle(_x, _y, _x + _w * clamp(hp / hp_max, 0, 1), _y + 9, false);

    // the warning "!" before the dive slam / overload
    if ((state == "slam_wind" || state == "barrage_wind") && (t div 5) mod 2 == 0)
    {
        var _cam = view_camera[0];
        var _gx = (x - camera_get_view_x(_cam)) * 1280 / camera_get_view_width(_cam);
        var _gy = (y - 120 * KD_ROBOT_SCALE - camera_get_view_y(_cam)) * 720 / camera_get_view_height(_cam);
        draw_set_font(KD_FONT_TITLE);
        var _sc = 4;
        draw_set_colour(c_black);
        for (var _ox = -4; _ox <= 4; _ox += 4) for (var _oy = -4; _oy <= 4; _oy += 4) draw_text_transformed(_gx + _ox, _gy + _oy, "!", _sc, _sc, 0);
        draw_set_colour(KD_ROBOT_RAGE);
        draw_text_transformed(_gx, _gy, "!", _sc, _sc, 0);
        draw_text_transformed(_gx + 1, _gy, "!", _sc, _sc, 0);
    }
    draw_set_colour(c_white);
    draw_set_halign(fa_left);
    draw_set_valign(fa_top);
}
