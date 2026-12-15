/// obj_robot_boss - Create  (TITAN STEEL - see scr_kd_robot)
event_inherited();
npc_name     = "TITAN STEEL";
hp_max       = KD_ROBOT_HP;
hp           = hp_max;
sprite_index = spr_robot_mask;      // hit box only - the robot is drawn part by part
mask_index   = spr_robot_mask;
image_xscale = KD_ROBOT_SCALE;
image_yscale = KD_ROBOT_SCALE;
walking      = false;
parts        = kd_robot_parts();
state        = "descend";           // arrives flying down on its hand thrusters
st_t         = 0;
t            = 0;
entered      = false;               // the roar after the first landing
hovering     = true;
on_ground    = false;
vsp          = 0;
hsp          = 0;
facing       = 1;                   // 1 = right, -1 = left (towards the player)
face_draw    = 1;                   // the drawn facing: flips through 0.5 steps (a quick retro turn)
target_x     = x;
walk_ph      = 0;
last_step    = 0;
enraged      = false;
hand         = KD_RB_HAND_R;        // the blaster that fires next
aim          = 270;
shots_left   = 0;
lift_next    = "fly";               // after taking off: "fly" or "slam_wind"
fly_next     = "descend";           // after flying over: "laser" or "descend"
recover_len  = 32;
intense_cd   = 2;                   // moves until the next INTENSE move may come
bolts        = [];                  // laser balls
waves        = [];                  // dive slam shock waves
floor_y      = 0;
fist         = -1;                  // the rocket fist while it is off the arm (a struct), -1 = attached
kd_robot_pose();
