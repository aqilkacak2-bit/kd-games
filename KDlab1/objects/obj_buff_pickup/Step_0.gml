/// obj_buff_pickup - Step: fall onto the ground, bob, squash on landing; touch it = the buff
t += 1;
sv = (sv + (1 - sq) * 0.25) * 0.7;
sq += sv;
if (!position_meeting(x, y + 1, obj_solid) || vsp < 0)          // (point checks: falls onto whatever is below)
{
    vsp = min(vsp + 0.2, 4);
    repeat (ceil(abs(vsp)))
    {
        if (vsp > 0 && position_meeting(x, y + 1, obj_solid)) { if (vsp > 1.5) sq = 0.6; vsp = 0; break; }   // squash on landing
        y += sign(vsp);
    }
    if (y > room_height + 64) { instance_destroy(); exit; }
}
if (instance_exists(obj_player))
{
    var _p = instance_find(obj_player, 0);
    if (abs(_p.x - x) < 14 && _p.y > y - 30 && _p.y < y + 16)
    {
        kd_buff_add(bid, KD_BUFF_TIME);
        kd_vfx_impact(x, y - 12, 90, false, make_colour_rgb(150, 255, 150), 0, y, 0.8);
        instance_destroy();
    }
}