/// obj_room_barrier - Create: a DOOR (spr_door) closing a side tunnel to the next room (obj_room_gen, 8a).
/// Solid (a child of obj_solid) while the room still has robots; when the room is cleared it slides up into
/// the roof and the way is open - just walk through.
/// Size = image_xscale x image_yscale pixels (spr_zone_solid is 1x1). dir = the side of the room it closes.
dir    = "east";
t      = irandom(100);
spr    = spr_door;   // the door art (obj_room_gen: spr_door_boss for the boss arena)
open_k = 0;      // 0 = shut, 1 = fully up (then it's destroyed)
