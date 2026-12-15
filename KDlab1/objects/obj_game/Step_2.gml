/// obj_game - End Step
if (set_paused) exit;          // (settings open: the game is paused)
// the camera: smooth follow, screen shake, the KD Lobby intro push-in (scr_kd_camera)
kd_casings_step();
kd_dmg_numbers_step();        // damage numbers (scr_kd_hitfx)            // bullet casings (scr_kd_weapons)
kd_camera_step(false);
