/// scr_kd_magnet - the MAGNET GUN (weapon "magnet", key V). Everything here runs in the scope of obj_gun.
///
///   hold fire   a magnetic field pulls things in, in a cone in front of the gun (KD_MAG_RANGE, KD_MAG_CONE):
///                 coins, hearts and items fly to you (and get picked up)
///                 enemies, enemy bullets and the boss's head get CAUGHT and float at the gun
///   let go      everything caught is FLUNG forward:
///                 enemies take damage (and more if they slam into a wall)
///                 caught enemy bullets become YOUR bullets (obj_enemy_shot.reflected) and hit enemies
///                 the boss's head flies like a throw
///
/// obj_gun: Step -> kd_magnet_step(on)   Draw -> kd_magnet_draw()

#macro KD_MAG_RANGE      150     // how far the pull reaches
#macro KD_MAG_CONE       32      // half-angle of the cone (degrees)
#macro KD_MAG_PULL       3.2     // pull speed (px per step) for small things
#macro KD_MAG_PULL_ENEMY 2.0     // pull speed for enemies
#macro KD_MAG_CATCH      12      // things this close to the gun get caught
#macro KD_MAG_MAX_HOLD   6       // most things it can hold at once
#macro KD_MAG_FLING      6.5     // fling speed
#macro KD_MAG_FLING_DMG  12      // damage to a flung enemy
#macro KD_MAG_SLAM_DMG   15      // extra damage when a flung enemy hits a wall
#macro KD_MAG_BLUE       make_colour_rgb(90, 170, 255)
#macro KD_MAG_RED        make_colour_rgb(255, 90, 90)

/// is (_x, _y) inside the magnet's cone from the muzzle?
function kd_magnet_cone(_mx, _my, _dir, _x, _y)
{
    var _d = point_distance(_mx, _my, _x, _y);
    if (_d > KD_MAG_RANGE) return false;
    if (_d < 14) return true;
    return abs(angle_difference(point_direction(_mx, _my, _x, _y), _dir)) <= KD_MAG_CONE;
}

/// where caught things float: just in front of the magnet
function kd_magnet_hold_point()
{
    var _m = kd_gun_muzzle();
    return [_m[0] + lengthdir_x(9, aim_dir), _m[1] + lengthdir_y(9, aim_dir)];
}

/// is this something the magnet catches and holds (not just pulls to you)?
function kd_magnet_catchable(_i)
{
    if (!instance_exists(_i)) return false;
    if (_i.object_index == obj_enemy_shot) return !_i.reflected;
    if (_i.object_index == obj_boss_head)  return !_i.held;
    if (_i.object_index == obj_enemy)      return _i.kind != "boss" && _i.hp > 0;
    return false;
}

function kd_magnet_holding(_i)
{
    for (var _k = 0; _k < array_length(mag_held); _k++) if (mag_held[_k] == _i) return true;
    return false;
}

/// (obj_gun End Step) the magnet: pull while _on, fling everything when it turns off
function kd_magnet_step(_on)
{
    mag_t += 1;
    for (var _k = array_length(mag_held) - 1; _k >= 0; _k--) if (!instance_exists(mag_held[_k])) array_delete(mag_held, _k, 1);

    if (_on)
    {
        var _m  = kd_gun_muzzle();
        var _mx = _m[0], _my = _m[1], _dir = aim_dir;
        var _hp = kd_magnet_hold_point();
        var _pl = owner;
        if (mag_t mod 16 == 0) kd_sfx_p(snd_dash, 0.35, 0.05, 0.18);          // a low hum

        // coins / hearts and items: pulled straight to you (they pick themselves up)
        with (obj_pickup) if (kd_magnet_cone(_mx, _my, _dir, x, y - 6))
        {
            var _d = point_direction(x, y - 6, _pl.x, _pl.y - 12);
            x += lengthdir_x(4, _d); y += lengthdir_y(4, _d);
            hsp = 0; vsp = 0;
        }
        with (obj_item) if (kd_magnet_cone(_mx, _my, _dir, x, y - 6))
        {
            var _d2 = point_direction(x, y - 6, _pl.x, _pl.y - 12);
            x += lengthdir_x(KD_MAG_PULL, _d2); y += lengthdir_y(KD_MAG_PULL, _d2);
            vsp = 0;
        }

        // enemies, enemy bullets, the boss's head: pulled to the gun and caught
        var _cands = [];
        with (obj_enemy_shot) if (puddle <= 0) array_push(_cands, id);     // (not poison puddles on the floor)
        with (obj_boss_head)  array_push(_cands, id);
        with (obj_enemy)      array_push(_cands, id);
        for (var _c = 0; _c < array_length(_cands); _c++)
        {
            var _i = _cands[_c];
            if (!kd_magnet_catchable(_i) || kd_magnet_holding(_i)) continue;
            var _cy = (_i.object_index == obj_enemy) ? _i.y - 13 * _i.scale : ((_i.object_index == obj_boss_head) ? _i.y - 6 : _i.y);
            if (!kd_magnet_cone(_mx, _my, _dir, _i.x, _cy)) continue;
            var _sp = (_i.object_index == obj_enemy) ? KD_MAG_PULL_ENEMY : KD_MAG_PULL * 1.4;
            var _pd = point_direction(_i.x, _cy, _hp[0], _hp[1]);
            _i.x += lengthdir_x(_sp, _pd);
            _i.y += lengthdir_y(_sp, _pd);
            if (_i.object_index == obj_enemy) { _i.hsp = 0; _i.vsp = 0; _i.shock = max(_i.shock, 3); }
            if (_i.object_index == obj_boss_head) { _i.vx = 0; _i.vy = 0; _i.rest = false; }
            if (point_distance(_i.x, _cy, _hp[0], _hp[1]) < KD_MAG_CATCH && array_length(mag_held) < KD_MAG_MAX_HOLD)
            {
                array_push(mag_held, _i);
                kd_sfx_p(snd_hit, 1.8, 0.1, 0.35);
            }
        }

        // caught things float round the front of the magnet
        for (var _k2 = 0; _k2 < array_length(mag_held); _k2++)
        {
            var _h  = mag_held[_k2];
            var _oa = mag_t * 9 + _k2 * (360 / max(1, array_length(mag_held)));
            var _ox = _hp[0] + lengthdir_x(2 + _k2 * 1.5, _oa);
            var _oy = _hp[1] + lengthdir_y(2 + _k2 * 1.5, _oa);
            if (_h.object_index == obj_enemy)
            {
                _h.x = _ox; _h.y = _oy + 13 * _h.scale;
                _h.hsp = 0; _h.vsp = 0; _h.shock = max(_h.shock, 3);
            }
            else if (_h.object_index == obj_boss_head)
            {
                _h.x = _ox; _h.y = _oy + 6; _h.vx = 0; _h.vy = 0; _h.va = 4; _h.rest = false;
            }
            else
            {
                _h.x = _ox; _h.y = _oy; _h.life = max(_h.life, 60);   // a caught bullet
            }
        }
    }
    else if (array_length(mag_held) > 0) kd_magnet_release();

    // flung enemies fly, and slam into walls
    for (var _f = array_length(mag_flung) - 1; _f >= 0; _f--)
    {
        var _fl = mag_flung[_f];
        if (!instance_exists(_fl.inst) || _fl.t <= 0) { array_delete(mag_flung, _f, 1); continue; }
        _fl.t -= 1;
        var _slam = false;
        with (_fl.inst)
        {
            if (place_meeting(x + _fl.vx, y + _fl.vy, obj_solid)) _slam = true;
            else { x += _fl.vx; y += _fl.vy; hsp = 0; }
        }
        if (_slam)
        {
            kd_npc_damage(_fl.inst, KD_MAG_SLAM_DMG);
            _fl.inst.hit_flash = 10;
            kd_vfx_impact(_fl.inst.x, _fl.inst.y - 13, point_direction(0, 0, _fl.vx, _fl.vy), false, -1, 0, _fl.inst.y, 1);
            kd_shake(4);
            kd_sfx_p(snd_land, 0.7, 0.05, 0.9);
            array_delete(mag_flung, _f, 1);
            continue;
        }
        _fl.vx *= 0.92;
        _fl.vy  = _fl.vy * 0.92 + 0.12;
    }
}

/// fling everything the magnet holds, along the aim
function kd_magnet_release()
{
    var _dir = aim_dir;
    for (var _k = 0; _k < array_length(mag_held); _k++)
    {
        var _i = mag_held[_k];
        if (!instance_exists(_i)) continue;
        if (_i.object_index == obj_enemy_shot)
        {
            _i.dir = _dir + random_range(-5, 5);
            _i.spd = 5.5;
            _i.reflected = true;                       // it hits enemies now, not you
            _i.life = 150;
            _i.dmg  = max(_i.dmg * 2, 10);
        }
        else if (_i.object_index == obj_boss_head)
        {
            _i.vx = lengthdir_x(5.5, _dir);
            _i.vy = lengthdir_y(5.5, _dir) - 1;
            _i.va = -sign(lengthdir_x(1, _dir) + 0.01) * 14;
            _i.thrown = true;
            _i.rest = false;
        }
        else
        {
            kd_npc_damage(_i, KD_MAG_FLING_DMG);
            _i.hit_flash = 8;
            _i.shock = max(_i.shock, 30);
            array_push(mag_flung, { inst : _i, vx : lengthdir_x(KD_MAG_FLING, _dir), vy : lengthdir_y(KD_MAG_FLING, _dir) - 1, t : 26 });
        }
    }
    mag_held = [];
    kd_weapon_punch(-0.32);
    if (instance_exists(owner)) kd_recoil_kick(owner, _dir, 1.4);
    kd_shake(3);
    kd_sfx_p(snd_dash, 1.3, 0.05, 0.8);
}

/// (obj_gun Draw) the magnetic field: rings rushing into the magnet (blue / red), a glow round what it holds
function kd_magnet_draw()
{
    var _m = kd_gun_muzzle();
    gpu_set_blendmode(bm_add);
    if (mag_on > 0)
    {
        for (var _r = 0; _r < 4; _r++)
        {
            var _k   = _r / 4 - mag_t * 0.03;                          // 1 -> 0: each ring moves in
            _k -= floor(_k);                                            // wrap into 0..1 (frac() keeps the minus sign: rings went BEHIND the gun)
            var _rad = 10 + (KD_MAG_RANGE - 10) * _k;
            draw_set_alpha(0.35 * (1 - _k) + 0.05);
            draw_set_colour((_r mod 2 == 0) ? KD_MAG_BLUE : KD_MAG_RED);
            var _px = -1, _py = -1;
            for (var _a = -KD_MAG_CONE; _a <= KD_MAG_CONE; _a += 8)
            {
                var _qx = _m[0] + lengthdir_x(_rad, aim_dir + _a), _qy = _m[1] + lengthdir_y(_rad, aim_dir + _a);
                if (_px != -1) draw_line_width(_px, _py, _qx, _qy, 1.5);
                _px = _qx; _py = _qy;
            }
        }
        draw_set_alpha(0.5 + 0.2 * sin(mag_t / 3));
        draw_circle_colour(_m[0], _m[1], 5 + random(1.5), KD_MAG_BLUE, c_black, false);
    }
    if (array_length(mag_held) > 0)
    {
        var _hp = kd_magnet_hold_point();
        draw_set_alpha(0.45);
        draw_circle_colour(_hp[0], _hp[1], 10 + 2 * sin(mag_t / 4), KD_MAG_BLUE, c_black, false);
    }
    draw_set_alpha(1);
    gpu_set_blendmode(bm_normal);
    draw_set_colour(c_white);
}
