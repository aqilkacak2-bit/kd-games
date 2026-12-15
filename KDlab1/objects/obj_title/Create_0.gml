/// obj_title - Create  (room 1: title screen - the Kracked Games art, rising fire embers, the menu)
kd_globals_init();
display_set_gui_size(1280, 720);
global.kd_win_last_w = -1;          // kd_window_step re-fits the GUI to the window next step (scr_kd_window)
draw_set_font(KD_FONT_TEXT);
if (!variable_global_exists("kd_sfx_vol")) global.kd_sfx_vol = 1;
kd_music_update();          // main soundtrack: Nocturnal Drive (scr_kd_audio)

// SINGLEPLAYER = straight into the room generator (rm_gen_test: kill the robots, take the portal)
// MULTIPLAYER  = make your builder, then the KD Lobby with everyone
menu = ["SINGLEPLAYER", "MULTIPLAYER", "CONTROLS", "QUIT"];
sel  = 0;
// each menu line has a little spring for its size: the selected one pops up bigger with a bounce
menu_sc = array_create(array_length(menu), 2);
menu_v  = array_create(array_length(menu), 0);
menu_sc[0] = 2.5;
t    = 0;
show_controls = false;
fade = 0;                  // fades to black when you pick a mode
starting = "";             // "" / "single" / "multi"
mx_prev = 0;               // mouse only changes the selection when it actually moves
my_prev = 0;

// fire embers rising from the burning bottom of the picture
embers = [];
repeat (60) array_push(embers, kd_title_ember(true));
