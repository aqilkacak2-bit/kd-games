/// scr_kd_grapple - the GRAPPLING HOOK GUN (weapon "grapple", key C, spr_grapple_gun) + obj_grapple
///
///   left click       shoot the hook at the mouse (out of the gun's muzzle)
///   it hits a wall / ceiling / platform / crate / grapple ring: it holds on (player mode "grapple")
///       keep holding left click to hang on. It reels you in by itself; A / D swing you,
///       W climbs the rope faster, S lets rope out. Let go = drop off and keep your speed.
///       Switching or holstering the hook gun also lets go.
///       SPACE = jump off the rope with a boost.
///   it hits an enemy / NPC, a coin, an item or the boss's head: it YANKS it back to you
///       (enemies get stunned and bonked when they arrive).
///
/// obj_player: Step -> kd_grapple_input(...) every step, and kd_grapple_swing(...) in mode "grapple".

#macro KD_HOOK_SPEED     10      // px per step while flying out
#macro KD_HOOK_RANGE     190     // how far it reaches
#macro KD_HOOK_BACK      12      // px per step coming back
#macro KD_HOOK_REEL      1.2     // rope shortens by itself this much per step while you hang on
#macro KD_HOOK_CLIMB     2.5     // W / S: extra rope in / out per step
#macro KD_HOOK_MIN_ROPE  22
#macro KD_HOOK_SWING     0.16    // A / D push while swinging
#macro KD_HOOK_YANK_DMG  8
#macro KD_HOOK_COL       make_colour_rgb(150, 160, 176)

/// where the rope leaves the player: the hook gun's muzzle (or the chest if the gun is away)
function kd_grapple_anchor(_p)
{
    if (instance_exists(_p.gun) && _p.gun.visible && _p.gun.weapon.type == "grapple")
    {
        var _m = [_p.x, _p.y - 15];
        with (_p.gun) _m = kd_gun_muzzle();
        return _m;
    }
    return [_p.x + _p.facing * 3, _p.y - 15];
}

/// is the hook gun in your hands right now?
function kd_grapple_gun_ready(_p)
{
    return instance_exists(_p.gun) && _p.gun.visible && _p.gun.weapon.type == "grapple";
}

/// (obj_player Step) the hook gun (weapon "grapple"): left click shoots, hold to hang on, let go to drop
function kd_grapple_input(_blocked)
{
    if (!variable_instance_exists(id, "grapple")) grapple = noone;
    var _ready = kd_grapple_gun_ready(id);
    var _held  = _ready && mouse_check_button(mb_left) && !_blocked && !global.mouse_over_ui;
    var _press = _ready && mouse_check_button_pressed(mb_left) && !_blocked && !global.mouse_over_ui;
    if (kd_touch_on())
    {
        // touch: the FIRE button shoots the hook (a finger on the joystick is not a click), the way the gun aims
        var _was = variable_instance_exists(id, "tc_hook_prev") ? tc_hook_prev : false;
        _held  = _ready && global.kd_tc.fire && !_blocked;
        _press = _held && !_was;
        tc_hook_prev = global.kd_tc.fire;
    }

    // shoot (only when no hook is out, on your feet or in the air, not on a ladder / stairs / dash)
    if (_press && !instance_exists(grapple) && mode == "normal" && !kd_tumbling(id))
    {
        var _a = kd_grapple_anchor(id);
        grapple = instance_create_depth(_a[0], _a[1], depth - 3, obj_grapple);
        grapple.owner = id;
        grapple.dir   = kd_aim_dir(id, _a[0], _a[1]);       // the way the gun points (touch) / at the mouse
        // aim help: a grapple ring in reach, close to where you aimed, gets the hook
        var _ring = kd_grapple_ring_target(_a[0], _a[1], grapple.dir);
        if (_ring != noone) grapple.dir = point_direction(_a[0], _a[1], _ring.x, _ring.y);
        kd_sfx_p(snd_shoot, 0.55, 0.05, 0.6);
    }
    // let go of the button: drop off the rope / pull the hook back
    if (!_held && instance_exists(grapple) && grapple.state != "back" && grapple.state != "yank")
    {
        if (mode == "grapple") kd_grapple_release(false);
        else grapple.state = "back";
    }
}

/// (obj_player) leave the rope. _jump = true: hop off with a boost
function kd_grapple_release(_jump)
{
    if (mode == "grapple") mode = "normal";
    fling_h = hsp;                                    // keep swinging speed (obj_player normal mode uses it)
    if (_jump)
    {
        vsp = min(vsp - 1.5, -jump_speed * 0.9);
        kd_sfx(snd_jump, 0.05, 0.8);
        sq_y = 1.3; sq_v = 0;
    }
    if (instance_exists(grapple)) grapple.state = "back";
}

/// (obj_player Step, mode "grapple") swing on the rope like a pendulum
function kd_grapple_swing(_h, _v, _jump)
{
    var _g = grapple;
    if (!instance_exists(_g) || _g.state != "hold") { mode = "normal"; fling_h = hsp; return; }
    if (_jump) { kd_grapple_release(true); return; }

    // rope length: reels in by itself; W climbs faster, S lets out
    _g.rope = clamp(_g.rope - KD_HOOK_REEL + _v * KD_HOOK_CLIMB, KD_HOOK_MIN_ROPE, KD_HOOK_RANGE + 20);

    // gravity + your push, then the rope holds you on a circle round the hook
    vsp  = min(vsp + grav, max_fall);
    hsp += _h * KD_HOOK_SWING;
    hsp *= 0.995;
    if (_h != 0) facing = sign(_h);
    var _nx = x + hsp, _ny = y + vsp;
    var _cy = _ny - 13;                                             // the body centre hangs on the rope
    var _d  = point_distance(_g.x, _g.y, _nx, _cy);
    if (_d > _g.rope)
    {
        var _a = point_direction(_g.x, _g.y, _nx, _cy);
        _nx = _g.x + lengthdir_x(_g.rope, _a);
        _ny = _g.y + lengthdir_y(_g.rope, _a) + 13;
        hsp = _nx - x;                                              // only the swing along the circle is left
        vsp = _ny - y;
    }
    hsp = clamp(hsp, -6, 6);
    vsp = clamp(vsp, -6, 6);

    // move with walls / floors (same as walking)
    if (hsp != 0)
    {
        if (kd_player_solid(x + hsp, y))
        {
            while (!kd_player_solid(x + sign(hsp), y)) x += sign(hsp);
            hsp = 0;
        }
        else x += hsp;
    }
    if (vsp != 0)
    {
        if (kd_player_solid(x, y + vsp))
        {
            while (!kd_player_solid(x, y + sign(vsp))) y += sign(vsp);
            vsp = 0;
        }
        else y += vsp;
    }
    on_ground = kd_player_solid(x, y + 1);
}

/// the grapple ring (obj_grapple_point) the hook should go for: in reach, within KD_HOOK_ASSIST degrees
/// of where you aimed, nothing solid in the way; the one closest to your aim wins. noone = none.
#macro KD_HOOK_ASSIST    22
function kd_grapple_ring_target(_ax, _ay, _dir)
{
    var _best = noone, _best_d = KD_HOOK_ASSIST + 1;
    with (obj_grapple_point)
    {
        if (point_distance(_ax, _ay, x, y) > KD_HOOK_RANGE) continue;
        var _off = abs(angle_difference(point_direction(_ax, _ay, x, y), _dir));
        if (_off > KD_HOOK_ASSIST || _off >= _best_d) continue;
        if (kd_hard_line(_ax, _ay, x, y)) continue;
        _best = id; _best_d = _off;
    }
    return _best;
}

/// the grapple ring at (_x, _y), if the hook touches one
function kd_grapple_ring_at(_x, _y)
{
    var _r = noone;
    with (obj_grapple_point) if (point_distance(_x, _y, x, y) <= 7) _r = id;
    return _r;
}

/// (obj_grapple) something the hook can grab and drag back: enemies / NPCs, coins, items, the boss's head
function kd_grapple_grab_at(_x, _y)
{
    var _n = collision_circle(_x, _y, 6, obj_kd_npc, false, true);
    if (_n != noone && _n.hp > 0 && _n.object_index != obj_robot_boss) return _n;
    var _i = collision_circle(_x, _y, 6, obj_boss_head, false, true);
    if (_i != noone && !_i.held) return _i;
    _i = collision_circle(_x, _y, 6, obj_item, false, true);
    if (_i != noone) return _i;
    _i = collision_circle(_x, _y, 6, obj_pickup, false, true);
    if (_i != noone) return _i;
    return noone;
}
