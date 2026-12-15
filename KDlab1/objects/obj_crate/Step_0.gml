/// obj_crate - Step (replaces obj_item_box's Step: no E-to-open, it has to be smashed)
if (hit_flash > 0) hit_flash -= 1;

// damage picture: whole -> cracked -> nearly broken. A puff of splinters each time it gets worse.
var _st = (hp > hp_max * 0.66) ? 0 : ((hp > hp_max * 0.33) ? 1 : 2);
if (_st != stage)
{
    stage = _st;
    kd_vfx_impact(x + 8, y + 8, 90, false, make_colour_rgb(176, 124, 70), 90, y + 21, 0.7);
    kd_sfx_p(choose(snd_wood_crack_1, snd_wood_crack_2), 1.1, 0.08, 0.7);   // the wood cracks
}

// stacking: fall when nothing holds it up (break a crate underneath and the ones on top drop)
if (!place_meeting(x, y + 1, obj_solid))
{
    vsp = min(vsp + 0.3, 7);
    repeat (ceil(vsp))
    {
        if (place_meeting(x, y + 1, obj_solid)) break;
        y += 1;
    }
    if (place_meeting(x, y + 1, obj_solid))
    {
        if (vsp > 2)
        {
            kd_land_fx(x + 8, y + 21, 0.8);                       // dust where it lands
            kd_sfx_p(snd_land, 0.8, 0.05, 0.6);
        }
        vsp = 0;
    }
}
else vsp = 0;
