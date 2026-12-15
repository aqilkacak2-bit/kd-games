/// obj_crate_shard - Step: gravity, bounce off obj_solid (point checks so it never sticks), fade out
if (!rest)
{
    vsp = min(vsp + 0.25, 7);
    // walls: bounce back
    if (position_meeting(x + hsp, y, obj_solid)) { hsp *= -0.5; spin *= -0.6; }
    else x += hsp;
    // floor / ceiling
    var _side = (vsp > 0) ? 2 : -2;
    if (position_meeting(x, y + vsp + _side, obj_solid))
    {
        if (vsp > 0)
        {
            if (vsp < 1.2) { rest = true; vsp = 0; hsp = 0; spin = 0; }
            else { vsp *= -0.35; hsp *= 0.65; spin *= 0.6; }
        }
        else vsp = 0;
    }
    else y += vsp;
    rot += spin;
}
else if (!position_meeting(x, y + 3, obj_solid)) rest = false;   // the floor under it broke: fall again
life -= 1;
if (life <= 0) instance_destroy();