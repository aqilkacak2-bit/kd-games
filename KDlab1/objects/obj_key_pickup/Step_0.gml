/// obj_key_pickup - Step: (dropped ones fall first) bob gently; touch it = +1 key
t += 1;
if (falls)
{
    vsp = min(vsp + 0.2, 4);
    repeat (ceil(abs(vsp)))
    {
        if (vsp > 0 && position_meeting(x, y + 10, obj_solid)) { vsp = 0; falls = false; base_y = y; break; }
        y += sign(vsp);
    }
    if (y > room_height + 64) instance_destroy();
}
else y = base_y + round(sin(t / 16) * 2);
if (instance_exists(obj_player))
{
    var _p = instance_find(obj_player, 0);
    if (abs(_p.x - x) < 12 && _p.y > y - 6 && _p.y - 30 < y + 6)
    {
        kd_key_add(1);
        kd_vfx_impact(x, y, 90, false, KD_DLG_YELLOW, 0, y + 10, 0.6);
        instance_destroy();
    }
}
