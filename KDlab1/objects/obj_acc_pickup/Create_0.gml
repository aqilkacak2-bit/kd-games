/// obj_acc_pickup - Create: GEAR on the ground (a crate drop, or something you dropped). Press E next to it to
/// WEAR it: it goes in its slot (head / face), shows on your character and gives its attributes (scr_kd_gear).
/// Whatever you wore in that slot drops here instead.
item    = kd_gear_roll_item();     // { acc, tint, rarity, stats } - replaced right after creation for dropped gear
no_pick = 0;                       // > 0 = can't be picked up yet (just dropped)
t       = irandom(100);
vsp     = -2.4;                    // pops up out of the crate
near    = false;
