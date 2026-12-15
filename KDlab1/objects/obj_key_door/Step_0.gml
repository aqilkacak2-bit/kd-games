/// obj_key_door - Step: the SEALED tag near you; E = use a key; opening = slides up, then it's gone
t += 1;
if (!started) { started = true; full_h = image_yscale; }
if (shake_t > 0) shake_t -= 1;
if (opening)
{
    open_t += 1;
    var _k = clamp(open_t / 45, 0, 1);
    image_yscale = max(1, round(full_h * (1 - _k * _k)));         // the bottom opens first (the door rises into the roof)
    if (open_t mod 6 == 0) kd_shake(1);
    if (open_t >= 45) instance_destroy();
    tag_a = lerp(tag_a, 0, 0.2);
    exit;
}
near = false;
if (instance_exists(obj_player))
{
    var _p = instance_find(obj_player, 0);
    near = (abs(_p.x - (x + image_xscale / 2)) < 44 && _p.y > y - 8 && _p.y < y + full_h + 8);
    if (near && !global.ui_block && !kd_dlg_active() && kd_use_pressed())
    {
        if (global.kd_keys > 0)
        {
            global.kd_keys -= 1;
            opening = true;
            kd_sfx(snd_confirm);
            kd_sfx(snd_door_metal, 0.02, 1);   // the heavy metal door grinding open
            kd_shake(4);
            global.kd_flash = max(global.kd_flash, 0.25);
            kd_toast("UNSEALED - the vault is open!", KD_DLG_YELLOW);
        }
        else
        {
            shake_t = 16;
            kd_sfx(snd_ui_close);
            kd_toast("SEALED - you need a KEY  (crates, or ask around)", make_colour_rgb(255, 120, 110));
        }
    }
}
tag_a = lerp(tag_a, near ? 1 : 0, 0.14);                           // fades in quickly (growing) when you're close, out when you leave
