/// obj_room_npc - Step: stand on the floor, look at you when you're close, E = talk
t += 1;
var _guard = 0;
while (!position_meeting(x, y + 1, obj_solid) && y < room_height && _guard < 6) { y += 1; _guard += 1; }   // settle onto the floor
near = false;
if (instance_exists(obj_player))
{
    var _p = instance_find(obj_player, 0);
    if (abs(_p.x - x) < 90 && abs(_p.y - y) < 40 && abs(_p.x - x) > 2) facing = sign(_p.x - x);   // turns to face you
    near = (abs(_p.x - x) < 26 && abs(_p.y - y) < 24);
    if (near && !global.ui_block && !kd_dlg_active() && kd_use_pressed())
    {
        var _give = has_key && !key_given;
        var _lines;
        if (_give || !talked) _lines = kd_room_npc_lines(npc_name, _give);
        else _lines = [choose("Go on, builder. The robots won't smash themselves.", "Still here? Stay safe out there.", "Watch the flying ones. They bite.", "Selamat maju jaya, builder!")];
        talked = true;
        if (_give)
        {
            key_given = true;
            kd_dlg_open(npc_name, _lines, function() { kd_key_add(1); });     // the key, when you finish talking
        }
        else kd_dlg_open(npc_name, _lines);
    }
}
tag_a = lerp(tag_a, (near && !kd_dlg_active()) ? 1 : 0, 0.14);   // quick fade (the tag grows as it fades in)
