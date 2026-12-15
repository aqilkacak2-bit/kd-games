/// obj_acc_pickup - Step: fall onto the ground, then wait; E next to it = wear it (the old one in that slot drops)
t += 1;
if (no_pick > 0) no_pick -= 1;
if (!position_meeting(x, y + 1, obj_solid) || vsp < 0)        // (point checks: the sprite's own box sits at head height)
{
    vsp = min(vsp + 0.2, 4);
    repeat (ceil(abs(vsp)))
    {
        if (vsp > 0 && position_meeting(x, y + 1, obj_solid)) { vsp = 0; break; }
        y += sign(vsp);
    }
}
near = false;
if (instance_exists(obj_player))
{
    var _p = instance_find(obj_player, 0);
    if (y > room_height + 64) { instance_destroy(); exit; }
    // only the closest gear on the ground answers E (two in a pile = you get one at a time)
    var _closest = instance_nearest(_p.x, _p.y, obj_acc_pickup);
    near = (no_pick <= 0 && _closest == id && abs(_p.x - x) < 16 && abs(_p.y - y) < 24);
    if (near && !global.ui_block && kd_use_pressed())
    {
        var _rc  = kd_gear_rarity()[item.rarity].col;
        var _old = kd_gear_equip(item);
        kd_toast("Wearing " + kd_gear_name(item) + ":  " + kd_gear_text(item), _rc);
        kd_sfx(snd_confirm);
        kd_vfx_impact(x, y - 10, 90, false, _rc, 0, y, 0.8);
        if (is_struct(_old) && kd_bag_add(_old) >= 0)
        {
            // what you wore in that slot goes in your bag (I = inventory)
            kd_toast(kd_gear_name(_old) + " went to your bag  (I)", c_white);
            instance_destroy();
        }
        else if (is_struct(_old))
        {
            // bag full: what you wore in that slot is left here
            item    = _old;
            no_pick = 45;
            vsp     = -2;
            kd_toast("Bag full - left " + kd_gear_name(_old) + " on the ground", c_white);
        }
        else instance_destroy();
    }
}
