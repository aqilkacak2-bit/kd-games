/// obj_grapple - Create: the hook on the end of the rope (scr_kd_grapple)
owner  = noone;
dir    = 0;
state  = "fly";      // "fly" -> "hold" (stuck in a wall) / "yank" (dragging something back) / "back"
dist   = 0;
rope   = 0;          // rope length while holding on
target = noone;      // what it is dragging back
ring   = noone;      // the obj_grapple_point it holds on to (noone = stuck in a wall)
t      = 0;
