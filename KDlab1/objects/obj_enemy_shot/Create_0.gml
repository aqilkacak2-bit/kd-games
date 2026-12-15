/// obj_enemy_shot - Create  (kd_enemy_shoot sets dir / spd / dmg / col)
dir  = 0;
spd  = 2.5;
dmg  = 8;
col  = make_colour_rgb(255, 60, 140);
life = 300;
reflected = false;   // flung back by the magnet gun: now it hits enemies, not you (scr_kd_magnet)
t    = 0;
lob  = false;        // a POISON glob (kd_enemy_lob_poison): flies in an arc (hv / vv), poisons you, splashes into a puddle
hv   = 0;
vv   = 0;
puddle = 0;          // > 0 = it landed: a poison puddle that lasts this many steps
