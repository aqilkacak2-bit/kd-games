/// obj_jump_pad - Create
// A trampoline. Stand, walk or land on it and you get launched high into the air.
// Green sparkles (spr_jump_pad_particle) rise off it all the time; when it launches someone they
// play faster and glow brighter for a moment, then calm down again.
// Place it ON the floor (its origin is the bottom of the pad). It is not solid: the floor holds you up.
bounce_power = 6.2;    // launch speed. A normal jump is 3.6 (~26px high); 6.2 goes about 77px high

part_frame = 0;        // the looping particle animation
part_speed = 1;        // 1 = normal (the sprite's 10 fps); a bounce sets it higher, then it eases back
glow       = 0;        // 0..1 extra glow right after a bounce
t          = irandom(100);
fall_v     = 0;        // it sits ON the ground: drops onto whatever is under it (and falls if that breaks)
settled    = false;
hover      = 0;        // how high it floats above the ground right now (End Step: a slow bob)
#macro KD_PAD_HOVER      7        // the pad floats this many px above the ground ...
#macro KD_PAD_HOVER_BOB  2        // ... bobbing up and down this much
#macro KD_PAD_BOOST_SPEED  3.5    // how much faster the sparkles play right after a bounce
#macro KD_PAD_BOOST_TIME   45     // about how many steps the boost takes to calm down
