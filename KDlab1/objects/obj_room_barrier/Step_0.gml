/// obj_room_barrier - Step: once obj_room_gen.goal_done, slide up (metal door sound) and stop blocking
t += 1;
if (instance_exists(obj_room_gen) && obj_room_gen.goal_done)
{
    if (open_k == 0) kd_sfx(snd_door_metal, 0.02, 0.7);
    open_k += 1 / 40;
    if (open_k >= 1) instance_destroy();
}
