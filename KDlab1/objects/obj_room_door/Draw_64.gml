/// obj_room_door - Draw GUI: the tag beside the door when you're close
// (a new floor replaces global.kd_floor at once, while this room's doors still draw during the fade-out:
//  the new floor can have fewer rooms than `target`, so check the index - it crashed "index out of range")
var _nd = (is_struct(global.kd_floor) && target >= 0 && target < array_length(global.kd_floor.nodes)) ? global.kd_floor.nodes[target] : undefined;
var _where = string_upper(dir);
var _ty = y - sprite_get_height(spr) * 0.55;
if (locked) kd_tag_draw(x + 18, _ty, "LOCKED", tag_a, "destroy the robots first", true);
else if (needs_key && is_struct(global.kd_floor) && !kd_floor_link_open(global.kd_floor.cur, target))
    kd_tag_draw(x + 18, _ty, "SEALED", tag_a, (global.kd_keys > 0) ? "E - use a key (" + string(global.kd_keys) + ")" : "needs a KEY", true);
else        kd_tag_draw(x + 18, _ty, _where, tag_a, "E - " + ((is_struct(_nd) && _nd.visited) ? (_nd.cleared ? "cleared room" : "back in") : "new room"), true);
