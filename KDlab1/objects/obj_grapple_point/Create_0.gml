/// obj_grapple_point - Create: a floating ring the grappling hook can hold on to (scr_kd_grapple)
// Put it anywhere in the air. Right click near it and the hook flies to it (a little aim help),
// then you swing from it just like from a wall. It lights up when it is in reach.
t       = irandom(100);
lit     = 0;          // 0..1: glows when the hook can reach it
hooked  = false;      // the hook is holding it right now
