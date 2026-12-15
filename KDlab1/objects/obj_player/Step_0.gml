/// obj_player - Step
var _blocked = variable_global_exists("ui_block") && global.ui_block;   // typing / panel open
if (global.kd_intro_hide) { hsp = 0; vsp = 0; exit; }                  // waiting for the KD Lobby intro beam
kd_emote_step(_blocked);                                                 // Z = emote wheel (scr_kd_emote)

// thrown by an explosion: no control until back on your feet (scr_kd_weapons)
if (kd_tumbling(id))
{
    kd_tumble_step();
    hurt_t += 1;
    if (invul > 0) invul -= 1;
    if (hit_flash > 0) hit_flash -= 1;
    if (hit_blink > 0) hit_blink -= 1;
    hsp = 0; vsp = 0; state = "idle";
    on_ground = !kd_tumbling(id) || tumble.phase != "air";
    exit;
}

// health: regenerates after 2 seconds without damage
hurt_t += 1;
if (invul > 0) invul -= 1;
if (hit_flash > 0) hit_flash -= 1;
if (hit_blink > 0) hit_blink -= 1;
if (hurt_t > 120 && hp < hp_max) hp = min(hp_max, hp + 0.25 * kd_regen_mult());   // skill: Second Wind

// abilities: F = shield dome for ~3 s (blocks explosions), H = heal 40 HP
if (shield_cd > 0) shield_cd -= 1;
if (heal_cd > 0) heal_cd -= 1;
if (!_blocked && kd_key_pressed(ord("F")) && shield_cd <= 0)
{
    shield_fx = kd_vfx_shield(id);
    shield_cd = kd_shield_cd();          // skill: Firewall
}
if (!_blocked && kd_key_pressed(ord("H")) && heal_cd <= 0)
{
    hp = min(hp_max, hp + kd_heal_amount());   // skill: Field Medic
    kd_vfx_heal(id);
    heal_cd = kd_heal_cd();
}

// G = throw a grenade at the mouse; recoil spring from shooting downward
if (!_blocked && kd_nade_pressed()) kd_grenade_try_throw(id);      // G, or the touch G button (scr_kd_touch)
kd_grenade_throw_step(id);
kd_recoil_step(id);

// Q = holster / draw the weapon
if (!_blocked && kd_key_pressed(ord("Q")) && instance_exists(gun))
{
    global.kd_weapon_out = !global.kd_weapon_out;
    kd_sfx(snd_holster, 0.05);
}

// 1-9, 0, -, = : switch to a weapon you own. Mouse wheel = next / previous
if (!_blocked && array_length(global.kd_owned) > 0)
{
    var _order = kd_weapon_order();
    var _keys  = kd_weapon_keys();
    for (var _n = 0; _n < array_length(_order); _n++)
    {
        if (kd_key_pressed(_keys[_n]) && kd_weapon_owned(_order[_n]) && global.kd_weapon != _order[_n])
        {
            kd_equip(id, _order[_n]);
            kd_sfx(snd_holster, 0.05);
        }
    }
    if (array_length(global.kd_owned) > 1)
    {
        if (mouse_wheel_up())   kd_weapon_cycle(id, -1);
        if (mouse_wheel_down()) kd_weapon_cycle(id, 1);
    }
}

// ---------- input ----------
var _tc = global.kd_tc;                                        // + touch controls (scr_kd_touch)
var _right = kd_key_held(vk_right) || kd_key_held(ord("D")) || _tc.right;
var _left  = kd_key_held(vk_left)  || kd_key_held(ord("A")) || _tc.left;
var _down  = kd_key_held(vk_down)  || kd_key_held(ord("S")) || _tc.down;
var _up    = kd_key_held(vk_up)    || kd_key_held(ord("W")) || _tc.up;
var _jump  = kd_key_pressed(vk_space) || _tc.jump;

if (_blocked)
{
    _right = false; _left = false; _down = false; _up = false; _jump = false;
}

var _h = _right - _left;
var _v = _down - _up;

var _spd = move_speed;
if (kd_key_held(vk_shift) || abs(_tc.mv_kx) > 0.85) _spd = run_speed;   // hold SHIFT to run (touch: push the stick all the way)

var _moving = false;
var _dt = 1 / game_get_speed(gamespeed_fps);

// ================= DASH (R) - movement.ts port, VFX in obj_dash_fx =================
if (dash_cool > 0) dash_cool -= _dt;
if (mode == "normal" && on_ground) dash_air_used = false;
if (!_blocked && mode == "normal" && (kd_key_pressed(ord("R")) || _tc.dash) && dash_cool <= 0 && !(dash_air_used && !on_ground))
{
    var _ddir = facing;
    if (_h != 0) _ddir = sign(_h);
    mode      = "dash";
    dash_t    = 0;
    dash_dir  = _ddir;
    dash_x0   = x;
    dash_cool = dash_cooldown;
    hsp = 0;
    vsp = 0;
    skid_v = 0;
    if (!on_ground) dash_air_used = true;
    kd_sfx(snd_dash, 0.06);
    kd_shake(1.5);
    var _fx = instance_create_depth(x, y, depth + 1, obj_dash_fx);
    _fx.owner    = id;
    _fx.dir      = _ddir;
    _fx.x0       = x;
    _fx.g        = y;
    _fx.grounded = on_ground;
    _fx.dist     = dash_distance;
    _fx.d0       = dash_windup;
    _fx.d1       = dash_windup + dash_time;
}

// ================= GRAPPLING HOOK GUN (left click with weapon "grapple", scr_kd_grapple) =================
kd_grapple_input(_blocked);

// ================= NORMAL: walk / jump / fall =================
if (mode == "normal")
{
    // --- one-way platforms (scr_kd_oneway): DOWN while standing on one drops you through it ---
    if (drop_t > 0) drop_t -= 1;
    on_ground = kd_player_solid(x, y + 1);
    if (on_ground && _down && kd_drop_ok() && kd_player_on_oneway())
    {
        drop_t    = KD_ONEWAY_DROP;
        on_ground = false;
        y        += 1;                      // feet now inside the strip, so it no longer holds you
        vsp       = max(vsp, 1);
    }

    // --- grab a ladder (UP while in front of it, or DOWN while standing on top of it) ---
    var _lad = instance_place(x, y, obj_ladder);
    if (_lad == noone && _down) _lad = instance_place(x, y + 2, obj_ladder);
    if (_lad != noone)
    {
        var _cx = (_lad.bbox_left + _lad.bbox_right + 1) / 2;
        if (abs(x - _cx) <= 8)
        {
            if ((_up && y > _lad.bbox_top) || (_down && y < _lad.bbox_bottom + 1))
            {
                mode = "ladder";
                ladder = _lad;
                x = _cx;
                hsp = 0;
                vsp = 0;
            }
        }
    }

    // --- step onto stairs (DOWN at the top, UP at the bottom) ---
    if (mode == "normal" && on_ground)
    {
        var _st = instance_nearest(x, y, obj_stairs);
        if (_st != noone)
        {
            if (_down && abs(x - _st.top_x) <= 6 && abs(y - _st.top_y) <= 2)
            {
                mode = "stairs"; stairs = _st; x = _st.top_x; y = _st.top_y;
            }
            else if (_up && abs(x - _st.bottom_x) <= 6 && abs(y - _st.bottom_y) <= 2)
            {
                mode = "stairs"; stairs = _st; x = _st.bottom_x; y = _st.bottom_y;
            }
        }
    }
}

if (mode == "normal")
{
    hsp = _h * _spd;
    if (_h != 0) facing = sign(_h);

    // skid after a dash
    if (skid_v > 0)
    {
        hsp += dash_dir * skid_v * _dt;
        skid_v = max(0, skid_v - 2300 * (dash_distance / 200) * _dt);
    }

    // swing speed kept after letting go of the grappling hook: lasts in the air, fades fast on the ground
    if (fling_h != 0)
    {
        hsp += fling_h;
        fling_h *= (on_ground || sign(_h) == -sign(fling_h)) ? 0.6 : 0.97;
        if (abs(fling_h) < 0.05) fling_h = 0;
    }

    if (on_ground && _jump) { vsp = -jump_speed; kd_sfx(snd_jump, 0.05, 0.8); sq_y = 1.32; sq_v = 0; }   // stretch on take-off
    // DOUBLE JUMP: one more jump in the air (back again once you land)
    if (!variable_instance_exists(id, "air_jumps")) air_jumps = 1;
    if (on_ground) air_jumps = 1;
    else if (_jump && air_jumps > 0)
    {
        air_jumps -= 1;
        vsp = -jump_speed * 0.9;
        kd_sfx(snd_jump, 0.05, 1.15);
        sq_y = 1.25; sq_v = 0;
        repeat (6) { var _pf = instance_create_depth(x + random_range(-6, 6), y, depth + 1, obj_kd_fx); _pf.kind = "smoke"; _pf.r = 4; _pf.life = 14; _pf.vy = random_range(0.1, 0.5); }   // a puff under your feet
    }
    var _was_ground = on_ground;
    var _fall_speed = vsp;
    // jetpack: hold SPACE in the air to fly (unlocked in the skill tree)
    jet_on = false;
    if (kd_skill_has("jetpack") && !on_ground && !_blocked && !_jump && (kd_key_held(vk_space) || (kd_touch_on() && _tc.up)) && jet_fuel > 0)
    {
        jet_on   = true;
        vsp      = max(vsp - 0.55, -2.4);
        jet_fuel = max(0, jet_fuel - 1);
    }
    if (on_ground) jet_fuel = min(jet_fuel_max, jet_fuel + 2);
    vsp = min(vsp + grav, max_fall);

    // horizontal collision
    if (hsp != 0)
    {
        if (kd_player_solid(x + hsp, y))
        {
            while (!kd_player_solid(x + sign(hsp), y)) x += sign(hsp);
            hsp = 0;
        }
        x += hsp;
    }

    // vertical collision
    if (kd_player_solid(x, y + vsp))
    {
        while (!kd_player_solid(x, y + sign(vsp))) y += sign(vsp);
        vsp = 0;
        y = round(y);
        while (kd_player_solid(x, y)) y -= 1;
    }
    y += vsp;

    on_ground = kd_player_solid(x, y + 1);
    _moving = (hsp != 0);
    if (on_ground && !_was_ground && _fall_speed > 1)                                       // squash on landing: harder fall = flatter
    {
        sq_y = 1 - clamp(0.14 + (_fall_speed - 2) * 0.05, 0.14, 0.38);
        sq_v = 0;
    }
    if (on_ground && !_was_ground && _fall_speed > 2) kd_sfx(snd_land, 0.08, 0.7);
    if (on_ground && !_was_ground && _fall_speed > 2) kd_land_fx(x, y, 0.8 + min(0.6, (_fall_speed - 2) * 0.15));   // landing smoke
    if (on_ground && !_was_ground && _fall_speed > 4) kd_shake(min(6, (_fall_speed - 3) * 2));     // hard landing
    if (on_ground && !_was_ground && _fall_speed > 4) { var _ld = kd_sprfx(spr_fx_land_dust, x, y + 1, 0, 0.55); _ld.depth = 40; }   // + a dust burst (pvfx)
}
// ================= LADDER =================
else if (mode == "ladder")
{
    hsp = 0;
    vsp = 0;
    y += _v * climb_speed;
    _moving = (_v != 0);

    var _top = ladder.bbox_top;
    var _bot = ladder.bbox_bottom + 1;
    if (y <= _top)
    {
        y = _top;            // reached the floor above
        mode = "normal";
    }
    else if (y >= _bot)
    {
        y = _bot;            // reached the floor below
        mode = "normal";
    }

    if (mode == "ladder")
    {
        if (_jump && !kd_player_solid(x, y))
        {
            mode = "normal";             // jump off
            vsp = -jump_speed * 0.7;
            sq_y = 1.2; sq_v = 0;        // a smaller stretch
        }
        else if (_h != 0 && !kd_player_solid(x + _h * 2, y))
        {
            mode = "normal";             // step off sideways
            facing = sign(_h);
        }
    }
}
// ================= STAIRS =================
else if (mode == "stairs")
{
    hsp = 0;
    vsp = 0;
    // up = climb, down = descend; left / right walk along them (stairs can rise to the right OR the left)
    var _rs = sign(stairs.top_x - stairs.bottom_x);
    var _dir = _h;
    if (_dir == 0) _dir = -_v * _rs;

    var _slope = (stairs.top_y - stairs.bottom_y) / (stairs.top_x - stairs.bottom_x);
    x += _dir * stairs_speed;
    if (_dir != 0) facing = _dir;
    _moving = (_dir != 0);

    var _st_t = (x - stairs.bottom_x) / (stairs.top_x - stairs.bottom_x);   // 0 = bottom, 1 = top
    if (_st_t >= 1)
    {
        x = stairs.top_x; y = stairs.top_y; mode = "normal";
    }
    else if (_st_t <= 0)
    {
        x = stairs.bottom_x; y = stairs.bottom_y; mode = "normal";
    }
    else
    {
        y = stairs.bottom_y + (x - stairs.bottom_x) * _slope;
    }
}

// ================= GRAPPLING: swinging on the rope (scr_kd_grapple) =================
else if (mode == "grapple")
{
    kd_grapple_swing(_h, _v, _jump);
}

// ================= DASHING =================
else if (mode == "dash")
{
    hsp = 0;
    vsp = 0;
    dash_t += _dt;
    if (dash_t >= dash_windup)
    {
        // eased burst (same curve as movement.ts)
        var _u  = clamp((dash_t - dash_windup) / dash_time, 0, 1);
        var _tx = dash_x0 + dash_dir * dash_distance * (1 - power(1 - _u, 1.6));
        var _st = _tx - x;
        if (_st != 0)
        {
            if (kd_player_solid(x + _st, y))
            {
                while (!kd_player_solid(x + sign(_st), y)) x += sign(_st);
                dash_t = dash_windup + dash_time;          // hit a wall: stop
            }
            else x += _st;
        }
    }
    if (!(instance_exists(gun) && gun.visible)) facing = dash_dir;
    if (dash_t >= dash_windup + dash_time)
    {
        mode   = "normal";
        skid_v = 350 * (dash_distance / 200);              // skid speed (px/s)
        if (kd_player_solid(x, y + 1)) kd_sfx(snd_skid, 0.1, 0.7);
    }
}

// keep inside the room
x = clamp(x, 8, room_width - 8);

// with a gun out, the character faces the mouse (aim) instead of the walking direction
if (instance_exists(gun) && gun.visible && mode != "ladder")
{
    if (kd_touch_on() && (variable_struct_exists(global.kd_tc, "stick_dir") || global.kd_tc.aim_id >= 0))   // touch: face where you aim (or the auto-aimed enemy)
    {
        var _fd = kd_aim_dir(id, x, y - 12);
        if (_fd < 90 || _fd > 270) facing = 1; else facing = -1;
    }
    else if (!kd_touch_on() && mouse_x > x + 1) facing = 1;     // (touch before you aim: face the way you walk -
    else if (!kd_touch_on() && mouse_x < x - 1) facing = -1;    //  the "mouse" is just whichever finger touched last)
}

// ---------- animation ----------
var _new_state = "idle";
if (_moving || mode == "ladder") _new_state = "walk";
if (_new_state != state)
{
    state = _new_state;
    anim_frame = 0;
    anim_timer = 0;
}

var _advance = true;
if (mode == "ladder" && !_moving) _advance = false;      // hold still on the ladder
if ((mode == "normal" || mode == "grapple") && !on_ground)
{
    state = "walk";                                       // in the air (or on the rope): legs apart
    anim_frame = 2;
    _advance = false;
}
if (mode == "dash")
{
    state = "walk";                                       // dash pose: long stride
    anim_frame = 2;
    _advance = false;
}

if (_advance)
{
    var _fps = kd_anim_fps(state);
    if (state == "walk" && _spd == run_speed && mode == "normal") _fps = _fps * 1.5;
    anim_timer += _fps / game_get_speed(gamespeed_fps);
    if (anim_timer >= 1)
    {
        anim_timer -= 1;
        anim_frame = (anim_frame + 1) mod kd_anim_length(state);
    }
}

// body bob for this frame (used by obj_gun / obj_hand to stay in the hand)
draw_bob = kd_anim_bob(state, anim_frame);

// front arm swing (used by obj_hand when no gun is out)
var _target = 0;
if (mode == "ladder")
{
    _target = 150;                                    // arm up, holding the ladder
    if (_moving) _target = 150 + sin(current_time / 90) * 20;
}
else if (mode == "dash") _target = -60;                // arm thrown back while dashing
else if ((mode == "normal" || mode == "grapple") && !on_ground) _target = -40;  // arm back while in the air
else if (state == "walk") _target = kd_arm_swing("walk", anim_frame, anim_timer);
else _target = sin(current_time / 450) * 3;            // tiny idle sway
arm_swing = lerp(arm_swing, _target, 0.35);
// back arm: opposite swing while walking, same pose otherwise
var _target_back = _target;
if (mode == "normal" && on_ground && state == "walk") _target_back = -_target * KD_BACK_SWING;
if (mode == "ladder") _target_back = 300 - _target;          // other hand on the next rung
arm_swing_back = lerp(arm_swing_back, _target_back, 0.35);

// footsteps on the two "foot down" frames of the walk cycle (also on stairs / ladders, quieter)
if (state == "walk" && anim_frame != step_prev_frame && (anim_frame == 1 || anim_frame == 4))
{
    if (mode == "normal" && on_ground) kd_sfx(snd_step, 0.15, 0.55);
    else if (mode == "stairs")         kd_sfx(snd_step, 0.15, 0.45);
    else if (mode == "ladder")         kd_sfx(snd_step, 0.25, 0.3);
}
step_prev_frame = anim_frame;

// squash & stretch: spring back to normal (with a little wobble); stretch a bit while falling / rising fast
var _sq_air = (mode == "normal" && !on_ground) ? clamp(abs(vsp) * 0.03, 0, 0.12) : 0;
sq_v += (1 + _sq_air - sq_y) * 0.3;
sq_v *= 0.7;
sq_y  = clamp(sq_y + sq_v, 0.6, 1.45);
sq_x  = 1 / sq_y;                                  // keeps the same "volume": tall = thin, short = wide

// dust / colour trail behind the feet
kd_trail_step(id);

// jetpack flame: smoke puffs + engine sound
if (mode != "normal") jet_on = false;
jet_t += 1;
if (jet_on)
{
    if (jet_t mod 3 == 0)
    {
        var _jp = instance_create_depth(x - facing * 6 + random_range(-2, 2), y - 4, depth + 1, obj_trail);
        _jp.image_xscale = choose(-0.8, 0.8);
        _jp.image_yscale = 0.8;
        _jp.col  = choose(make_colour_rgb(160, 240, 80), make_colour_rgb(90, 200, 70), make_colour_rgb(170, 180, 170));
        _jp.glow = true;
    }
    if (jet_t mod 7 == 0) kd_sfx_p(snd_dash, 0.45, 0.1, 0.22);
}
