/// obj_key_pickup - Create: a KEY floating in the room (walk into it). It opens one SEALED door (obj_key_door).
t      = irandom(100);
base_y = y;
vsp    = 0;
falls  = false;          // true = dropped from a crate: it pops up and lands, then floats
