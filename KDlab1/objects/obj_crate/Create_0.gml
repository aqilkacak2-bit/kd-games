/// obj_crate - Create
// A wooden crate from box.aseprite (spr_crate: 0 = whole, 1 = cracked, 2 = nearly broken).
// Child of obj_item_box, so it is SOLID (stand on it, stack it) and every attack already hurts it:
// bullets, the laser, sword swings and explosions all call kd_box_damage (scr_kd_kl).
// When it breaks, the item inside pops out (kd_box_break). Crates fall when nothing holds them up,
// so stacks collapse when you break a crate underneath.
// Placing in a room: (x, y) is 4px right / 5px below the crate's top-left corner. On a floor at height F,
// use y = F - 21; each crate stacked on top is 26px higher; side by side they are 25px apart.
event_inherited();          // hp, hit_flash, broken, item (the loot inside)
hp_max = 30;
hp     = hp_max;
vsp    = 0;
stage  = 0;                 // which damage picture it shows

// the KD Lobby (Multiplayer) has no crates
if (room == rm_lobby) instance_destroy();
