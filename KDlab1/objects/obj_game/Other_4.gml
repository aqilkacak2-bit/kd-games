/// obj_game - Room Start
// obj_game is persistent: forget things that belonged to the previous room
near_station = noone;
near_gun     = noone;
panel_open   = false;
select_open  = false;
pending      = [];
kd_ambience_update();

// arriving through a door: stand at the matching door in this room
// the Neon Dungeon portal stands at the end of the Training Range
if (room == rm_range && !instance_exists(obj_station_door_dungeon)) instance_create_depth(456, 150, 50, obj_station_door_dungeon);
// Robot Pet Bay (Character Lab) and KD Item Shop (Training Range)
if (room == rm_lobby && !instance_exists(obj_station_pets)) instance_create_depth(KD_LOBBY_PETS_X, 308, 50, obj_station_pets);
if (room == rm_select && !instance_exists(obj_station_pets)) instance_create_depth(120, 150, 50, obj_station_pets);
if (room == rm_range && !instance_exists(obj_station_shop)) instance_create_depth(128, 150, 50, obj_station_shop);
kd_pond_init();
kd_pond_build();           // TAMAN NEON: the pond outside the lobby (scr_kd_pond)
kd_stop_build();           // HENTIAN BAS: the rainy bus stop off the lobby's right edge (scr_kd_busstop)
kd_lobby_build();          // KD Lobby: floors / stairs / ladders over the painted lobby (scr_kd_world)
if (room == rm_lobby && !instance_exists(obj_kd_ball)) instance_create_depth(KD_BALL_X, KD_BALL_Y, 0, obj_kd_ball);   // the football (scr_kd_ball)
kd_place_player_at_door();

// ambient effects for this room (fog banks)
kd_room_fx_setup();

// item boxes
kd_spawn_boxes();

// your companion pet (Robot Pet Bay) follows you into every room
kd_pets_sync();

// the closer camera, and the KD Lobby intro when you come from the title screen (scr_kd_camera)
kd_camera_room_start();

// the KD Lobby (Multiplayer) has no NPC people - just the online players (scr_kd_net)
if (room == rm_lobby) { with (obj_kd_npc) instance_destroy(); with (obj_kd_girl_npc) instance_destroy(); }
