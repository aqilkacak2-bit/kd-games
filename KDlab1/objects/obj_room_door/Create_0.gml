/// obj_room_door - Create: a door to the room next to this one on the floor (scr_kd_gen: kd_floor_*).
/// obj_room_gen sets dir ("west" / "east" / "north" / "south") and target (the floor room it leads to).
/// LOCKED until this room's robots are destroyed (obj_room_gen.goal_done). Stand at it + E = go through.
/// (x, y) = the bottom centre (it stands on the floor, drawn with spr_door).
dir    = "east";
target = -1;
t      = irandom(100);
near   = false;
tag_a  = 0;
locked = true;
shake_t = 0;
wh_f   = irandom(23);   // the portal swirl's frame (Draw)
spr    = spr_door;   // the door art (obj_room_gen: spr_door_boss for the boss arena)
gate_k = -1;         // the boss GATE: 0 shut .. 1 split open (-1 = not set yet: an open gate starts open)
needs_key = false;   // the treasure-room door: sealed until you use a KEY on it once (kd_floor_link_unlock)
