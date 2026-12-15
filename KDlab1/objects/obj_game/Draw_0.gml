/// obj_game - Draw
if (set_paused) exit;          // (settings open: the game is paused)
kd_net_draw();                 // the other players in the online KD Lobby (scr_kd_net)
// the KD Lobby intro beam (scr_kd_camera)
kd_intro_draw_world();
// bullet casings on the ground (scr_kd_weapons)
kd_casings_draw();

// spawn warnings for the KD Lobby robots (scr_kd_spawnwarn)
if (room == rm_lobby && variable_global_exists("kd_lobby_warn")) kd_spawn_warn_draw(global.kd_lobby_warn);
