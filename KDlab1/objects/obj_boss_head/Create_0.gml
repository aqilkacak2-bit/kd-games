/// obj_boss_head - Create: the robot boss's head, a trophy you can carry (scr_kd_boss_head)
image_xscale = KD_HEAD_SCALE;     // the collision box (spr_robot_head, pivot at the neck = the bottom)
image_yscale = KD_HEAD_SCALE;
vx     = 0;
vy     = 0;
ang    = 0;        // drawn angle (the collision box stays upright)
va     = 0;
hx     = 1;        // which way it faces (1 / -1)
rest   = false;
held   = false;
holder = noone;
near   = false;
thrown = false;    // flying from a throw: bonks the first enemy it hits
t      = irandom(100);
