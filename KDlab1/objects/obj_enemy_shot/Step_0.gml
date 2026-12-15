/// obj_enemy_shot - Step
if (!variable_instance_exists(id, "net_sent")) { net_sent = true; kd_tower_shot_relay(); }   // duel tower: the partner sees it too
t += 1;
life -= 1;
if (puddle > 0)
{
    // a POISON PUDDLE on the floor: standing in it poisons you (no hit damage)
    puddle -= 1;
    if (puddle <= 0) { instance_destroy(); exit; }
    if (instance_exists(obj_player))
    {
        var _q = instance_find(obj_player, 0);
        if (abs(_q.x - x) < 14 && abs(_q.y - y) < 6) kd_buff_add(KD_BUFF_POISON, KD_POISON_SECS);
    }
    exit;
}
if (lob && !reflected)
{
    vv += KD_POISON_GRAV;
    x += hv;
    y += vv;
    dir = point_direction(0, 0, hv, vv);
}
else
{
    x += lengthdir_x(spd, dir);
    y += lengthdir_y(spd, dir);
}
if (life <= 0 || x < -10 || x > room_width + 10 || y < -10 || y > room_height + 10) { instance_destroy(); exit; }
if (position_meeting(x, y, obj_solid))
{
    if (lob && !reflected)
    {
        // SPLAT: the poison bubbles where it landed (spr_fx_poison) and leaves a puddle if it hit a floor
        kd_sfx_p(snd_hit, 0.6, 0.05, 0.3);
        if (vv > 0)
        {
            while (position_meeting(x, y, obj_solid) && y > 0) y -= 1;    // sit on top of the floor
            y += 1;
            kd_sprfx(spr_fx_poison, x, y, 0, 1);
            puddle = KD_POISON_PUDDLE;
            exit;
        }
        kd_sprfx(spr_fx_poison, x, y, 0, 0.6);
        instance_destroy();
        exit;
    }
    kd_vfx_impact(x, y, dir, false, -1, 0, 100000, 0.4);
    instance_destroy();
    exit;
}
if (reflected)
{
    // flung back by the magnet gun: hits the first enemy / NPC it touches
    var _n = collision_circle(x, y, 6, obj_kd_npc, false, true);
    if (_n != noone && _n.hp > 0)
    {
        kd_npc_damage(_n, dmg);
        _n.hit_flash = 6;
        kd_vfx_impact(x, y, dir, false, -1, 0, 100000, 0.5);
        instance_destroy();
    }
    exit;
}
if (instance_exists(obj_player))
{
    var _p = instance_find(obj_player, 0);
    if (point_distance(x, y, _p.x, _p.y - 13) < 9)
    {
        var _hp = _p.hp;
        kd_player_damage(dmg, x, y);      // the shield (F) blocks it
        if (lob && _p.hp < _hp) kd_buff_add(KD_BUFF_POISON, KD_POISON_SECS);   // got hit by a poison glob: POISONED
        if (lob) kd_sprfx(spr_fx_poison, x, y + 10, 0, 0.6);
        instance_destroy();
    }
}
