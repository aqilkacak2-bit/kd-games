/// obj_bullet - Step  (built-in speed / direction move it)
life -= 1;
var _hit  = false;
var _wall = false;

// ---------- motion per kind ----------
switch (kind)
{
    case "rocket":
        speed = min(speed + 0.3, 9);           // starts slow, speeds up
        image_angle = direction;
        if (life mod 2 == 0)
        {
            var _s = instance_create_depth(x - lengthdir_x(5, direction), y - lengthdir_y(5, direction), depth + 1, obj_kd_fx);
            _s.kind = "smoke";
            _s.life = 26;
            _s.r    = 2.5;
        }
        break;
    case "grenade":
        vspeed += grav;
        image_angle += 14 * sign(hspeed);
        break;
    case "flame":
        speed  *= 0.95;                        // flames slow down and drift up
        vspeed -= 0.035;
        break;
}

// ---------- new guns ----------
if (homing > 0)
{
    // Async Seeker: turn toward the nearest enemy (or boss)
    var _tg = instance_nearest(x, y, obj_enemy);
    var _bs = instance_nearest(x, y, obj_robot_boss);
    if (_bs != noone && (_tg == noone || point_distance(x, y, _bs.x, _bs.y) < point_distance(x, y, _tg.x, _tg.y))) _tg = _bs;
    if (_tg != noone && point_distance(x, y, _tg.x, _tg.y) < 320)
    {
        direction += clamp(angle_difference(point_direction(x, y, _tg.x, _tg.y - 8), direction), -homing, homing);
        image_angle = direction;
    }
}
if (wave > 0)
{
    // Hot Path: two bullets weaving around the aim line
    direction = base_dir + wave * sin((life_max - life) * 0.3 + degtorad(wave_ph));
    image_angle = direction;
}
if (boomerang)
{
    // Callback Disc: spins out, then flies back to you
    image_angle += 25;
    if (!returning && life_max - life > 40) { returning = true; hit_list = []; }
    if (returning && instance_exists(obj_player))
    {
        var _pl = instance_nearest(x, y, obj_player);
        direction = point_direction(x, y, _pl.x, _pl.y - 12);
        speed = min(speed + 0.4, 9);
        if (point_distance(x, y, _pl.x, _pl.y - 12) < 12) { instance_destroy(); exit; }
    }
}
if (pull > 0)
{
    // Garbage Collector: drag nearby enemies in
    image_angle += 12;
    var _ox = x, _oy = y, _pf = pull;
    with (obj_enemy)
    {
        var _pd = point_distance(x, y, _ox, _oy);
        if (_pd < 110 && _pd > 6)
        {
            var _mx2 = lengthdir_x(_pf, point_direction(x, y, _ox, _oy));
            var _my2 = lengthdir_y(_pf, point_direction(x, y, _ox, _oy));
            if (!kd_hard_meeting(x + _mx2, y)) x += _mx2;
            if (!kd_hard_meeting(x, y + _my2)) y += _my2;
        }
    }
}

// ---------- walls ----------
if (boomerang || pull > 0) { }   // discs and orbs pass through walls
else if (kind == "grenade")
{
    // grenades bounce and roll, losing energy each time
    var _b = false;
    if (kd_hard_meeting(x + hspeed, y)) { hspeed = -hspeed * 0.6; _b = true; }
    if (kd_hard_meeting(x, y + vspeed))
    {
        if (thrown && !landed && vspeed > 0) { landed = true; life = min(life, 45); }   // landed: explodes in 0.75 s
        vspeed = -vspeed * 0.5;
        hspeed *= 0.8;
        if (abs(vspeed) < 0.6) vspeed = 0;
        _b = true;
    }
    if (_b && speed > 1) kd_sfx_p(snd_step, 1.3, 0.1, 0.5);
}
else if (bounces > 0)
{
    // Recursion Blaster: look one step ahead and mirror off whatever wall is there
    var _bounced = false;
    var _in_dir = direction;
    var _nrm = 90;
    if (kd_hard_meeting(x + hspeed, y)) { hspeed = -hspeed; _bounced = true; _nrm = (hspeed > 0) ? 0 : 180; }
    if (kd_hard_meeting(x, y + vspeed)) { vspeed = -vspeed; _bounced = true; _nrm = (vspeed < 0) ? 90 : 270; }
    if (_bounced)
    {
        bounces -= 1;
        image_angle = direction;
        // impact.ts "ricochet": glancing streak + chips off the wall
        kd_vfx_impact(x, y, _in_dir, true, kd_pal().wall, _nrm, (_nrm == 90) ? y + 1 : 100000, 0.6);
        kd_sfx(snd_ricochet, 0.15, 0.35);
    }
}
else if (kd_hard_meeting(x, y))
{
    if (kind == "flame")
    {
        speed = 0; life = min(life, 6);                         // flames splash on walls
        // ...and burn CRATES: each flame that reaches one scorches it a little (about 1 s of flaming breaks one)
        var _fbox = instance_place(x, y, obj_item_box);
        if (_fbox == noone) _fbox = instance_place(x + lengthdir_x(3, direction), y + lengthdir_y(3, direction), obj_item_box);
        if (_fbox != noone && !scorched)
        {
            scorched = true;
            if (irandom(1) == 0) kd_box_damage(_fbox, 1);
            if (irandom(5) == 0)
            {
                var _sm = instance_create_depth(x, y - 2, depth - 1, obj_kd_fx);   // a puff of smoke off the wood
                _sm.kind = "smoke";
                _sm.life = 30;
                _sm.r    = 3;
            }
        }
    }
    else _wall = true;
}

// ---------- item boxes take damage from bullets ----------
if (_wall && kind != "flame")
{
    var _box = instance_place(x, y, obj_item_box);
    if (_box != noone) kd_box_damage(_box, max(damage, 5));
}

// ---------- people ----------
var _npc = remote ? noone : instance_place(x, y, obj_kd_npc);
// online DUEL: my duel partner's shots hurt me (scr_kd_net)
// (the player has no collision mask - it's drawn in code - so check the distance to its body, like enemy shots do;
//  also halfway back along this step, so a fast bullet can't skip past)
if (remote && duel_dmg > 0 && kd_net_duel_on() && net_from == kd_duel().who && instance_exists(obj_player))
{
    var _dp = instance_find(obj_player, 0);
    if (point_distance(x, y, _dp.x, _dp.y - 13) < 12 || point_distance(x - hspeed / 2, y - vspeed / 2, _dp.x, _dp.y - 13) < 12)
    {
        kd_player_damage(duel_dmg, x, y);
        _hit = true;
    }
}
// ...and MY shots stop on my duel partner (a hit spark + they flash red; their phone takes off the health)
if (!remote && kd_net_duel_on() && kd_net_duel_foe_hit(x, y, hspeed, vspeed)) _hit = true;
if (_npc != noone)
{
    var _seen = false;
    for (var _i = 0; _i < array_length(hit_list); _i++) if (hit_list[_i] == _npc) _seen = true;
    if (!_seen)
    {
        array_push(hit_list, _npc);
        global.kd_hit_pt = [x, y];      // where the bullet actually hit: kd_hit_fx puts the hit effect here
        if (ignite > 0 && _npc.freeze <= 0 && irandom(99) < 15 * ignite) _npc.burn = max(_npc.burn, 120);
        if (chill > 0 && irandom(99) < 12 * chill) { _npc.freeze = max(_npc.freeze, 90); _npc.burn = 0; }
        switch (kind)
        {
            case "rocket":
            case "grenade":
                _hit = true;                    // explodes below
                break;
            case "flame":
                if (_npc.freeze <= 0)
                {
                    if (_npc.burn <= 0) kd_npc_hit(_npc, direction, 0, "", damage);
                    _npc.burn = max(_npc.burn, burn);
                }
                break;
            case "ice":
                if (_npc.ko > 0) break;
                kd_npc_damage(_npc, damage);
                kd_hit_fx(_npc, direction);
                _npc.freeze = max(_npc.freeze, freeze);
                _npc.burn   = 0;
                _npc.hit_flash = 4;
                if (_npc.bubble_timer <= 0)
                {
                    _npc.bubble_text  = choose("So... cold...", "Frozen like a stuck build!", "Can't... move...");
                    _npc.bubble_timer = 90;
                }
                kd_sfx_p(snd_hit, 1.6, 0.1, 0.5);
                _hit = true;
                break;
            default:
                kd_npc_hit(_npc, direction, knock, choose("Ouch!", "Hey! Watch it!", "Not cool!", "I'm on your team!"), damage);
                if (pierce > 0)
                {
                    pierce -= 1;                // Deploy Rifle: keep flying through
                    kd_vfx_impact(x, y, direction, false, -1, 0, _npc.y, 0.9);
                }
                else _hit = true;
        }
        global.kd_hit_pt = undefined;
    }
}

// ---------- end of life ----------
var _out = (x < -16 || y < -16 || x > room_width + 16 || y > room_height + 16);
if (_hit || _wall || life <= 0 || _out)
{
    if (split > 0 && !_out)
    {
        // Fork Bomb: burst into small bullets (they skip whoever the shell hit)
        var _sx = (_wall) ? xprevious : x, _sy = (_wall) ? yprevious : y;
        for (var _si = 0; _si < split; _si++)
        {
            var _sb = instance_create_depth(_sx, _sy, depth, obj_bullet);
            _sb.direction = _si * 360 / split + random_range(-8, 8);
            _sb.image_angle = _sb.direction;
            _sb.speed = random_range(3.6, 4.6);
            _sb.life = 26; _sb.life_max = 26;
            _sb.damage = split_damage;
            _sb.image_blend = image_blend;
            _sb.hit_list = array_create(array_length(hit_list));
            array_copy(_sb.hit_list, 0, hit_list, 0, array_length(hit_list));
        }
        kd_sfx_p(snd_shoot, 0.6, 0.1, 0.6);
    }
    if (blast > 0 && !_out)
    {
        kd_explode(x, y, blast, blast_knock, blast_damage);   // rockets + grenades
    }
    else if (_hit || _wall)
    {
        // impact.ts: on a person, or on the wall (which way the wall faces = where the chips fly)
        var _isz = clamp(0.35 + damage / 40, 0.35, 1.3);
        if (_wall)
        {
            var _nrm2 = (hspeed > 0) ? 180 : 0;
            if (kd_hard_meeting(xprevious, y)) _nrm2 = (vspeed > 0) ? 90 : 270;
            kd_vfx_impact(xprevious, yprevious, direction, false, kd_pal().wall, _nrm2, (_nrm2 == 90) ? y : 100000, _isz);
            if (kind == "bullet") kd_sprfx(spr_fx_bullet_impact, xprevious, yprevious, direction, clamp(0.55 + damage / 60, 0.55, 0.9));   // (Bullet impact pack)
            if (kind != "ice") kd_sfx(snd_ricochet, 0.15, 0.5);
        }
        else
        {
            var _gy = 100000;
            if (_npc != noone) _gy = _npc.y;
            kd_vfx_impact(x, y, direction, false, -1, 0, _gy, _isz);
        }
    }
    instance_destroy();
}
// normal bullets fade out over their last few steps (shotgun pellets have a short range)
if (kind == "bullet") image_alpha = min(1, life / 8);
