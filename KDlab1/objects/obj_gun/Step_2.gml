/// obj_gun - End Step  (runs after the player has moved, so the weapon never lags behind)
if (!equipped)
{
    // lying on a table / floor; disappears once the player owns this weapon
    if (kd_weapon_owned(weapon_key)) { instance_destroy(); exit; }
    bob += 1.6;                 // slow levitation (Draw: up and down a few pixels)
    image_angle = 0;
    image_yscale = 1;
    exit;
}

if (!instance_exists(owner)) { instance_destroy(); exit; }

visible = global.kd_weapon_out && owner.mode != "ladder" && owner.throw_t <= 0 && !kd_tumbling(owner)
          && !kd_boss_head_held_by(owner);       // both hands are full holding the boss's head   // put away while throwing a grenade
var _melee = (weapon.type == "melee");

// aim pivot at chest height (moves with the body bob)
var _sx = owner.x + owner.facing * KD_AIM_X;
var _sy = owner.y + KD_AIM_Y + owner.draw_bob - owner.recoil_lift;

// aim at the mouse (mouse_x / mouse_y are room coordinates)
aim_dir = point_direction(_sx, _sy, kd_mouse_wx(), kd_mouse_wy());
if (kd_touch_on()) aim_dir = kd_aim_dir(owner, _sx, _sy);      // touch: the aim button, or straight ahead before you aim (scr_kd_touch)

// standing on the floor, guns can't point more than 40 degrees down:
// a long barrel aimed straight down went into the floor and made you look like you were floating on it
if (!_melee && owner.mode == "normal" && owner.on_ground && aim_dir > 220 && aim_dir < 320)
{
    if (aim_dir < 270) aim_dir = 220;
    else aim_dir = 320;
}

recoil   = max(0, recoil - 0.5);
// weapon squash & stretch: spring back to normal with a little wobble
wsq_v += (1 - wsq) * 0.35;
wsq_v *= 0.62;
wsq    = clamp(wsq + wsq_v, 0.55, 1.5);
cooldown = max(0, cooldown - 1);
if (flash > 0) flash -= 1;
if (burst_timer > 0) burst_timer -= 1;

// flip so the weapon is never upside-down when aiming left
if (aim_dir > 90 && aim_dir < 270) image_yscale = -1;
else image_yscale = 1;

#macro KD_GUN_PULL_IN 3            // guns are held this many px closer to the body than their hold_dist (the hand stays by the shoulder)
var _dist = (_melee ? weapon.hold_dist : max(2, weapon.hold_dist - KD_GUN_PULL_IN)) - recoil;   // chest pivot -> grip
if (_melee)
{
    // blade angle: raised over the shoulder at rest, sweeps through the arc while swinging
    var _off = 55;
    if (swing_t > 0)
    {
        swing_t -= 1;
        var _u = 1 - swing_t / weapon.swing_time;    // 0 -> 1 through the swing
        var _e = 1 - power(1 - _u, 3);                // fast start, soft finish
        _off = swing_dir * lerp(weapon.arc, -weapon.arc, _e);
        if (_u > 0.1 && _u < 0.9) kd_sword_hit();
    }
    image_angle = aim_dir + image_yscale * _off;
    // the hand follows half of the blade's turn so the arm moves with the slash
    var _ga = aim_dir + image_yscale * _off * 0.5;
    x = _sx + lengthdir_x(_dist, _ga);
    y = _sy + lengthdir_y(_dist, _ga);
}
else
{
    x = _sx + lengthdir_x(_dist, aim_dir);
    y = _sy + lengthdir_y(_dist, aim_dir);
    kick_ang = max(0, kick_ang - 1.5);
    image_angle = aim_dir + kick_ang * image_yscale;     // recoil: the muzzle flips up, then settles
}

depth = owner.depth - 1;
if (visible) kd_axefx_emit(weapon_key, x, y, image_angle, weapon.muzzle_x, swing_t > 0, true);   // axe effects (scr_kd_axefx)

// ---------- attacking ----------
var _fire = false;
if (weapon.auto) _fire = mouse_check_button(mb_left);
else _fire = mouse_check_button_pressed(mb_left);
var _can = visible && !global.ui_block && !global.mouse_over_ui && !kd_emote_wheel_open();   // not while choosing an emote
if (kd_touch_on())
{
    // touch: only the fire button shoots (a finger on the joystick is not a click); semi-auto guns fire when it goes down
    var _was = variable_instance_exists(id, "tc_fire_prev") ? tc_fire_prev : false;
    _fire = weapon.auto ? global.kd_tc.fire : (global.kd_tc.fire && !_was);
    tc_fire_prev = global.kd_tc.fire;
    _can = visible && !global.ui_block && !kd_emote_wheel_open();
}

if (_can && _fire && cooldown == 0 && burst_left == 0)
{
    switch (weapon.type)
    {
        case "melee":
            cooldown   = round(weapon.fire_delay * kd_rate_mult());
            swing_dir  = -swing_dir;
            swing_t    = weapon.swing_time;
            swing_hit  = [];
            swing_from = aim_dir + image_yscale * swing_dir * weapon.arc;
            kd_weapon_punch(0.3);                // the blade stretches out into the swing
            kd_net_shot(x, y, aim_dir, weapon_key);   // online: the others see the swing (kd_net_msg)
            if (kd_net_duel_on())                     // a duel: the same reach check their side uses -> they flash red when it lands
            {
                var _dn = global.kd_net, _dw = kd_duel();
                if (variable_struct_exists(_dn.others, _dw.who))
                {
                    var _do = variable_struct_get(_dn.others, _dw.who);
                    var _dd = point_distance(x, y, _do.dx, _do.dy - 13);
                    var _da = abs(angle_difference(point_direction(x, y, _do.dx, _do.dy - 13), aim_dir));
                    if (_dd <= weapon.reach + 12 && (_da <= weapon.arc + 25 || _dd < 14)) { _do.flash = 8; kd_sfx_p(snd_hit, 1, 0.1, 0.5); }
                }
            }
            kd_axe_swing_snd(weapon_key, weapon.pitch, 0.6);   // each axe its own swing sound (scr_kd_axefx)
            break;
        case "beam":
            beam_on = 3;                         // stays on while the button is held
            break;
        case "magnet":
            mag_on = 3;                          // pulls while the button is held (scr_kd_magnet)
            break;
        case "grapple":
            break;                               // the hook is fired by obj_player (kd_grapple_input)
        case "lightning":
            cooldown = round(weapon.fire_delay * kd_rate_mult());
            kd_lightning_fire();
            break;
        default:
            cooldown    = round(weapon.fire_delay * kd_rate_mult());
            burst_left  = weapon.burst;
            burst_timer = 0;
    }
}

// laser: update the beam every step it is on
if (weapon.type == "beam" && beam_on > 0)
{
    kd_beam_update();
    beam_on -= 1;
}

// magnet gun: pull while held, fling when let go (or put away)
if (weapon.type == "magnet")
{
    kd_magnet_step(visible && mag_on > 0);
    if (mag_on > 0) mag_on -= 1;
}

// guns: shots come out here (one per trigger pull, or a burst spread over a few steps)
if (weapon.type == "gun" && burst_left > 0 && burst_timer == 0)
{
    if (visible) kd_gun_shoot();
    burst_left  -= 1;
    burst_timer  = weapon.burst_gap;
}
if (!visible) { burst_left = 0; swing_t = 0; beam_on = 0; }

// the animated muzzle flash plays through once (at the sprite's own speed)
if (muzzle_k > 0)
{
    muzzle_k += sprite_get_speed(spr_fx_muzzle) / game_get_speed(gamespeed_fps);
    if (muzzle_k >= sprite_get_number(spr_fx_muzzle) + 1) muzzle_k = 0;
}

// the flamethrower's fire stream: loops while you hold fire, then dies out
if (flame_on > 0)
{
    flame_on -= 1;
    flame_f = (flame_f + sprite_get_speed(spr_fx_flamethrower) / game_get_speed(gamespeed_fps)) mod sprite_get_number(spr_fx_flamethrower);
}
