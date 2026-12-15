/// obj_portal - Create: the swirling portal (spr_portal) to the NEXT generated room (rm_gen_test).
// Stand next to it and press E: a flash, and obj_room_gen builds a brand new room. Placed on the floor (origin = bottom centre).
image_xscale = 1.5;
image_yscale = 1.5;
image_speed  = 1;
t       = irandom(100);
used    = false;
warp_t  = 0;
wh_f    = 0;          // the wormhole's frame (spr_fx_wormhole, "Wormhole" pack) - drawn instead of spr_portal          // > 0 while you are being pulled in
open    = false;      // opens when the room's robots are all destroyednear    = false;      // the player is close enough to press E
tag_a   = 0;          // the ENTER / LOCKED tag's fade
