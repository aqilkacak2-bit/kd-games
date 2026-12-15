/// obj_portal - Step: walk in = next room
t += 1;
// safety net: never stuck inside blocks - pop up out of any solid, then settle onto the floor below
if (t == 1 || (t mod 30 == 0 && !used))
{
    var _guard = 0;
    while ((position_meeting(x, y - 4, obj_solid) || position_meeting(x, y - 30, obj_solid)) && _guard < 40) { y -= 8; _guard += 1; }
    _guard = 0;
    while (!position_meeting(x, y + 1, obj_solid) && y < room_height && _guard < 800) { y += 1; _guard += 1; }
}
if (used)
{
    // pulled in: the player shrinks into the portal, then the next room is built
    warp_t += 1;
    with (obj_player) { x = lerp(x, other.x, 0.25); hsp = 0; vsp = 0; }
    if (warp_t >= 24)
    {
        kd_gen_next(true);                   // the next FLOOR (scr_kd_gen)
    }
    exit;
}
// locked until the room's robots are destroyed (obj_room_gen.goal_done)
open = kd_floor_all_cleared();     // on a floor: every room cleared (scr_kd_gen)
if (instance_exists(obj_room_gen) && obj_room_gen.layout == "arena") open = obj_room_gen.goal_done;   // the boss arena: open once the boss is down
// stand next to it and press E to go in (a tag shows over it; while locked it says how many robots are left)
near = false;
if (instance_exists(obj_player))
{
    var _p = instance_find(obj_player, 0);
    near = (abs(_p.x - x) < 26 && _p.y <= y + 4 && _p.y > y - 44);
}
tag_a = lerp(tag_a, (near && !global.ui_block) ? 1 : 0, 0.14);
if (open && near && !global.ui_block && !kd_dlg_active() && kd_use_pressed())
{
    used = true;
    kd_sfx(snd_portal_teleport, 0.02, 1);   // the teleport whoosh as you are pulled in
    kd_shake(4);
    global.kd_flash = max(global.kd_flash, 0.4);
}