/// obj_portal - Draw GUI: the tag over the portal when you're close (scr_kd_dialog kd_tag_draw)
if (used) exit;
var _left = instance_exists(obj_room_gen) ? max(0, obj_room_gen.kill_goal - global.kd_gen_kills) : 0;
var _ty = bbox_top + (bbox_bottom - bbox_top) * 0.45;          // beside the portal, a bit above its middle (not over it)
if (open) kd_tag_draw(bbox_right + 6, _ty, "ENTER", tag_a, "E - next floor", true);
else if (is_struct(global.kd_floor) && kd_floor_left() > (instance_exists(obj_room_gen) && !obj_room_gen.goal_done ? 1 : 0))
          kd_tag_draw(bbox_right + 6, _ty, "LOCKED", tag_a, "clear " + string(kd_floor_left()) + " more room" + ((kd_floor_left() == 1) ? "" : "s"), true);
else      kd_tag_draw(bbox_right + 6, _ty, "LOCKED", tag_a, "destroy " + string(_left) + " more robot" + ((_left == 1) ? "" : "s"), true);
