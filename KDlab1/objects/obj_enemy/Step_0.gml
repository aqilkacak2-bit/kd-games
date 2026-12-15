/// obj_enemy - Step
if (instance_exists(obj_game) && obj_game.select_open) exit;      // frozen while you make your builder
if (variable_instance_exists(id, "puppet")) { kd_tower_puppet_step(); exit; }   // a copy of the duel partner's robot (scr_kd_net)
if (hit_flash > 0) hit_flash -= 1;
if (ko > 0 || hp <= 0) { kd_enemy_die(); exit; }
if (kd_tumbling(id)) { kd_tumble_step(); anim_t += 1; if (burn > 0) burn -= 1; exit; }      // thrown by an explosion
kd_npc_status_step();      // burning / frozen / shocked
anim_t += 1;
kd_enemy_ai();
kd_enemy_rescue();         // stuck in a wall / out of reach for ages: free it so you can kill it (scr_kd_run)
