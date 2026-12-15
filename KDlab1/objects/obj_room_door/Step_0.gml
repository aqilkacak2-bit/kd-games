/// obj_room_door - Step: locked while the room still has robots to destroy; E = through to the next room
t += 1;
if (shake_t > 0) shake_t -= 1;
locked = instance_exists(obj_room_gen) && !obj_room_gen.goal_done;
near = false;
if (instance_exists(obj_player))
{
    var _p = instance_find(obj_player, 0);
    near = (abs(_p.x - x) < 22 && _p.y <= y + 4 && _p.y > y - 44);
    if (near && !global.ui_block && !kd_dlg_active() && kd_use_pressed())
    {
        if (locked)
        {
            shake_t = 14;
            kd_sfx(snd_ui_close);
            kd_toast("LOCKED - destroy the robots in this room first", make_colour_rgb(240, 96, 124));
        }
        else if (needs_key && !kd_floor_link_open(global.kd_floor.cur, target))
        {
            if (global.kd_keys > 0)
            {
                global.kd_keys -= 1;                              // a key opens it for good
                kd_floor_link_unlock(global.kd_floor.cur, target);
                needs_key = false;
                kd_sfx(snd_door_metal, 0.02, 0.7);
                kd_floor_travel(target, kd_dir_back(dir));
            }
            else
            {
                shake_t = 14;
                kd_sfx(snd_ui_close);
                kd_toast("SEALED - this door needs a KEY (find it in another room)", make_colour_rgb(240, 96, 124));
            }
        }
        else
        {
            kd_sfx(snd_door_metal, 0.02, 0.7);
            kd_floor_travel(target, kd_dir_back(dir));          // you come in through the matching door over there
        }
    }
}
tag_a = lerp(tag_a, (near && !global.ui_block) ? 1 : 0, 0.14);
