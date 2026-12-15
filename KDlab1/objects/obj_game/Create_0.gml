/// obj_game - Create
// Controls the HUD (EXP / level), chat, chat settings, info panels, the Character Select
// screen, room doors, weapon pick-up and the mouse aiming circle.
// PERSISTENT: it is placed in every room, but only the first one survives.
if (instance_number(obj_game) > 1)
{
    instance_destroy();
    exit;
}
kd_globals_init();
display_set_gui_size(1280, 720);
global.kd_win_last_w = -1;          // kd_window_step re-fits the GUI to the window next step (scr_kd_window)
draw_set_font(KD_FONT_TEXT);

// ---------- globals ----------
global.ui_block          = false;   // true = player can't move (typing / panel open)
global.kd_exp            = 0;
global.kd_toasts         = [];
global.kd_chat_log       = [];
global.kd_chat_log_timer = 0;

// chat settings
global.kd_name           = "KD";
global.kd_show_bubbles   = true;
global.kd_show_log       = true;
global.kd_bubble_time    = 5;       // seconds
global.kd_npc_replies    = true;

// ---------- state ----------
chat_typing   = false;
chat_text     = "";
name_editing  = false;
settings_open = false;
set_paused    = false;      // the settings panel pauses the game (scr_kd_inv: kd_set_pause)
set_snap      = -1;         // (the frozen frame, drawn instead of the room while paused)
set_tab       = 0;
set_drag      = "";
set_pause_t   = 0;
tap_pend      = false;      // touch: a tap is used one step after the finger lifts (Step)
tap_devs      = [];         // touch: the finger slots that lifted (one finger can show up as 2 slots on some phones)
tap_lx        = -9999;      // touch: where the last tap was used (a slot still showing that spot is stale)
tap_ly        = -9999;
panel_open    = false;
panel         = undefined;
near_station  = noone;
first_chat    = true;
pending       = [];                 // NPC replies waiting to be said
blink         = 0;

// ---------- GUI layout ----------
chat_btn = [1280 - 104, 16, 1280 - 64, 56];
discord_btn = [1280 - 152, 16, 1280 - 112, 56];
gear_btn = [1280 - 56,  16, 1280 - 16, 56];

set_w = 520; set_h = 614;
set_x1 = (1280 - set_w) / 2; set_y1 = (720 - set_h) / 2;
set_rows = ["name", "bubbles", "log", "time", "npc", "shader", "window", "sfx", "music", "hum", "close"];

pan_x1 = 200; pan_y1 = 100; pan_x2 = 1080; pan_y2 = 620;

// KD Feed (computer)
feed_events = [];
feed_index  = 0;
feed_prev_btn = [230, 562, 290, 602];
feed_next_btn = [450, 562, 510, 602];

// welcome
alarm_daily = 30;
kd_chat_add("KD", "Welcome to the KrackedDevs lab! Press T to chat, E to interact.", make_colour_rgb(80, 230, 120));


// ---------- Character Customiser ----------
select_open = false;          // customiser open
select_t    = 0;
cz_look     = undefined;      // the look being edited (copied from global.kd_look)
cz_row      = 0;              // highlighted row
cz_x1 = 70;  cz_y1 = 40;  cz_x2 = 1210; cz_y2 = 680;
cz_rows_x1 = 470; cz_rows_x2 = 1180; cz_rows_y = 108; cz_row_h = 50;
cz_btn_random = [100, 596, 290, 646];
cz_btn_reset  = [300, 596, 440, 646];
cz_btn_cancel = [860, 596, 1010, 646];
cz_btn_wear   = [1020, 596, 1180, 646];
// character creator (scr_kd_ui): tab, "start" (after START) or "lab" (Character Lab), preset picked
cz_tab    = 0;
cz_mode   = "lab";
cz_preset = -1;
// weapon locker (scr_kd_ui): TAB or click the weapon slot
wp_open   = false;
wp_sel    = "smg";
wp_filter = 0;
wp_t      = 0;
wslot     = undefined;     // weapon slot rectangle on the HUD (set in Draw GUI)
first_select = true;

// ---------- weapon pick-up + aiming ----------
near_gun    = noone;
cursor_hidden = false;


// ---------- shader (post-process on the whole game) ----------
// 0 = off, 1 = Clean, 2 = CRT, 3 = Neon   (F2 or Chat settings to change)
global.kd_shader = 0;          // 0 = Off (no shader) by default; F2 / Settings cycles Clean, CRT, Neon
global.kd_flash  = 0;
shader_names = ["Off", "Clean", "CRT", "Neon"];
// (a phone's graphics chip may fail to compile the shader: then the uniforms are never asked for - the
//  game just draws without the screen effect)
u_time = -1; u_texel = -1; u_uvmax = -1; u_mode = -1; u_pix = -1; u_flash = -1;
if (shaders_are_supported() && shader_is_compiled(sh_kd_post))
{
    try
    {
        u_time  = shader_get_uniform(sh_kd_post, "u_time");
        u_texel = shader_get_uniform(sh_kd_post, "u_texel");
        u_uvmax = shader_get_uniform(sh_kd_post, "u_uvmax");
        u_mode  = shader_get_uniform(sh_kd_post, "u_mode");
        u_pix   = shader_get_uniform(sh_kd_post, "u_pix");
        u_flash = shader_get_uniform(sh_kd_post, "u_flash");
    }
    catch (_e) { u_time = -1; }
}
application_surface_draw_enable(false);    // obj_game draws it (with the shader) in Post Draw

// ---------- sound ----------
global.kd_sfx_vol = 1;       // 0 .. 1
global.kd_hum_on  = true;    // looping lab hum
kd_ambience_update();
kd_music_update();            // main soundtrack (scr_kd_audio)

// ---------- Discord ----------
discord_req = -1;

// skill tree (K)
skills_open  = false;
st_page      = 0;      // 0 = skills, 1 = trails
st_hover     = "";
st_t         = 0;
st_pulse     = 0;
st_pulse_key = "";
// CHARACTER menu (scr_kd_inv): I = bag, K = skills
inv_tab     = 0;            // 0 = bag, 1 = skills
inv_sel     = undefined;    // { kind : "bag" / "slot", key : cell index / slot name }
inv_hov     = undefined;
inv_t       = 0;
inv_pop     = 0;            // the selected item pops for a moment
inv_click_t = -100;         // for double-clicks

// Robot Pet Bay + KD Item Shop panels
pets_open  = false;
pb_sel     = 0;
pb_t       = 0;
shop_open  = false;
sh_t       = 0;
sh_hover   = -1;
sh_pulse   = 0;
sh_pulse_i = -1;

// gear you wear (head + face) - saved between sessions (scr_kd_gear)
kd_gear_load();
kd_name_load();               // your username (typed in the character creator / settings)

// phones: typing goes through the phone's own text box (get_string_async -> Async Dialog event, Other_63)
txt_req  = -1;         // the open request, -1 = none
txt_done = 0;          // 1 = the text came back (txt_val), 2 = cancelled
txt_val  = "";
