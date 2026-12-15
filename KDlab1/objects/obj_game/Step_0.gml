/// obj_game - Step
kd_net_step();
try { kd_img_step(); } catch (_e) { }   // HEAD IMAGE (scr_kd_img)
             // online KD Lobby (scr_kd_net) - runs even while paused
kd_window_step();          // resizable window: keep the game + GUI letterboxed together, F11 = fullscreen (scr_kd_window)

// ---- SETTINGS PAUSES THE GAME (scr_kd_inv): every other instance is frozen (deactivated) and the last frame is
// drawn instead of the room, so while it is open only the settings panel (and typing your name) runs here
if (settings_open && !set_paused) kd_set_pause(true);
if (set_paused)
{
    var _pmx = kd_gui_mx(0), _pmy = kd_gui_my(0);
    var _pclick = mouse_check_button_pressed(mb_left);
    if (kd_touch_on()) { _pclick = tap_pend; if (_pclick) { var _tp = kd_tap_pos(); _pmx = _tp[0]; _pmy = _tp[1]; } tap_pend = kd_tap_released(); }   // (a tap: one step late, see below)
    blink += 1;
    set_pause_t += 1;
    if (set_pause_t < 8) _pclick = false;                    // (the finger that opened it lifting is not a tap on the panel)
    if (!settings_open) kd_set_pause(false);                 // (closed from somewhere else)
    else if (name_editing) kd_name_edit_step(_pmx, _pmy, _pclick);
    else if (kd_key_pressed(vk_escape)) { settings_open = false; kd_sfx(snd_ui_close); }
    else if (_pclick && point_in_rectangle(_pmx, _pmy, gear_btn[0], gear_btn[1], gear_btn[2], gear_btn[3])) settings_open = false;
    else kd_set_step(_pmx, _pmy, _pclick);
    if (!settings_open) kd_set_pause(false);                 // closed: everything comes back as it was
    global.ui_block = true;
    exit;
}
global.kd_frame += 1;      // step counter for the cloth springs (scr_kd_character)
kd_buff_step();            // timed buffs / debuffs (scr_kd_buffs)
kd_dlg_step();             // NPC dialogue box: typing, E / SPACE = next (scr_kd_dialog)
kd_tip_scan();             // first time next to a pickup: BYTE flies in with a tip (scr_kd_tutorial)
kd_touch_step();           // mobile / HTML5 touch controls, F8 to test on PC (scr_kd_touch)
if (os_browser != browser_not_a_browser && kd_audio_ok() && (current_time mod 1000) < 20) { kd_music_update(); kd_ambience_update(); }   // web: (re)start the music once the browser lets the game play sound
if (instance_exists(obj_light) && !instance_exists(obj_light_layer)) instance_create_depth(0, 0, -9000, obj_light_layer);   // lights in this room (scr_kd_light)
var _mx = kd_gui_mx(0);
var _my = kd_gui_my(0);
var _click = mouse_check_button_pressed(mb_left);
// touch screens: a menu tap counts when the finger LIFTS - on many phones the finger's position isn't updated yet
// on the frame it lands, so the press would hit wherever the last finger was (the creator's LET'S GO missed)
// ...and it is used ONE step later: a quick tap can land and lift in the same step, before the phone has moved the
// finger's position there - read straight away it hit the LAST tap's spot (menus needed two taps)
// (any finger slot: phone browsers don't always give a new touch slot 0 - a tap on slot 1+ used to be ignored)
if (kd_touch_on()) { _click = tap_pend; if (_click) { var _tp = kd_tap_pos(); _mx = _tp[0]; _my = _tp[1]; } tap_pend = kd_tap_released() && !global.kd_tap_eaten && !global.kd_actmenu; }
if (global.kd_tap_eaten || global.kd_actmenu) _click = false;      // the tap went to a touch button / the MENU panel (scr_kd_touch)
if (!set_paused && kd_vc_gui_step(_mx, _my, _click)) _click = false;    // photo / mic / sound buttons (scr_kd_img)
if (!set_paused && kd_net_gui_step(_mx, _my, _click)) _click = false;   // online duel buttons (scr_kd_net)
var _was_blocked = global.ui_block;
blink += 1;
select_t += 1;

// KD Lobby intro (scr_kd_camera): any key / click skips it
kd_intro_step();

// is the mouse over a HUD button? (then the gun does not fire)
global.mouse_over_ui = point_in_rectangle(_mx, _my, discord_btn[0], discord_btn[1], gear_btn[2], gear_btn[3])
                    || (kd_showcase_hovered() != noone);     // showcase links are clickable

// CHARACTER menu (scr_kd_inv): I = Bag tab, K = Skills tab (the skill tree). "skills_open" = the menu is open.
if (global.kd_chip_flash > 0) global.kd_chip_flash -= 1;
var _ik = kd_key_pressed(ord("I")), _kk = kd_key_pressed(ord("K"));
if ((_ik || _kk) && instance_exists(obj_player) && !kd_intro_active() && !wp_open && !chat_typing && !name_editing && !settings_open && !panel_open && !select_open && !pets_open && !shop_open)
{
    kd_inv_key(_kk ? 1 : 0);
}
else if (skills_open) kd_inv_step(_mx, _my, _click);

// TAB (or click the weapon slot) = weapon locker (scr_kd_ui)
var _wp_stepped = false;
if (wp_open) { kd_wp_step(_mx, _my, _click); _wp_stepped = true; }
else if (instance_exists(obj_player) && !kd_intro_active() && !chat_typing && !name_editing && !settings_open && !panel_open
         && !select_open && !pets_open && !shop_open && !skills_open
         && (kd_key_pressed(vk_tab) || (_click && is_array(wslot) && point_in_rectangle(_mx, _my, wslot[0], wslot[1], wslot[2], wslot[3]))))
{
    kd_wp_open();
    _wp_stepped = true;
}
if (is_array(wslot) && point_in_rectangle(_mx, _my, wslot[0], wslot[1], wslot[2], wslot[3])) global.mouse_over_ui = true;

// GEAR (scr_kd_gear): regen, and the DROP buttons on the gear cards in the HUD
kd_gear_step();
for (var _gb = 0; _gb < array_length(global.kd_gear_btns); _gb++)
{
    var _b = global.kd_gear_btns[_gb];
    if (!point_in_rectangle(_mx, _my, _b[0], _b[1], _b[2], _b[3])) continue;
    global.mouse_over_ui = true;                                  // the gun does not fire
    if (_click && !global.ui_block) { kd_gear_drop(_b[4]); global.kd_gear_btns = []; }
    break;
}

// Stats / Inventory / Equipment side panel (scr_kd_sidebar): I or its button = minimise, click a weapon = equip
kd_sidebar_step(_mx, _my, _click);

// shader flash fades out
if (global.kd_flash > 0) global.kd_flash = max(0, global.kd_flash - 0.04);

// F9 = the room generation test room (rm_gen_test, F5 there = a new room) and back to the KD Lobby
if (kd_key_pressed(vk_f9) && !chat_typing && !name_editing && room != rm_title)
{
    if (kd_gen_room()) room_goto(rm_lobby); else kd_gen_next(false);     // (scr_kd_gen: a random-shaped room)
    exit;
}

// F2 = next shader look (any time you are not typing)
if (kd_key_pressed(vk_f2) && !chat_typing && !name_editing)
{
    global.kd_shader = (global.kd_shader + 1) mod 4;
    kd_toast("Shader: " + shader_names[global.kd_shader] + "   (F2)", c_white);
    kd_sfx(snd_ui_click);
}

// M = lab map: corner -> big -> minimised
if (kd_key_pressed(ord("M")) && !chat_typing && !name_editing)
{
    global.kd_minimap = (global.kd_minimap + 1) mod 3;
    kd_sfx(snd_ui_click);
}

// screen shake: kd_shake() / kd_cam_kick(), applied by the camera in End Step (scr_kd_camera)

// daily login bonus shortly after start
if (alarm_daily > 0)
{
    alarm_daily -= 1;
    if (alarm_daily == 0) kd_add_exp(10, "Daily login");
}

// ---------- timers ----------
for (var _i = array_length(global.kd_toasts) - 1; _i >= 0; _i--)
{
    global.kd_toasts[_i].t -= 1;
    if (global.kd_toasts[_i].t <= 0) array_delete(global.kd_toasts, _i, 1);
}
if (global.kd_chat_log_timer > 0) global.kd_chat_log_timer -= 1;
with (obj_player) if (bubble_timer > 0) bubble_timer -= 1;
with (obj_kd_npc) if (bubble_timer > 0) bubble_timer -= 1;
kd_boss_intro_step();      // the cinematic boss intro banner (scr_kd_boss_intro)
kd_robot_test_step();      // TEST: the robot boss in the KD Lobby (scr_kd_robot)
kd_robot_e_lobby_step();   // flying robot minions in the KD Lobby (scr_kd_robot_enemy)

// NPC replies (small delay so it feels like they are typing)
for (var _i = array_length(pending) - 1; _i >= 0; _i--)
{
    var _p = pending[_i];
    _p.delay -= 1;
    if (_p.delay <= 0)
    {
        if (instance_exists(_p.npc))
        {
            _p.npc.bubble_text  = _p.text;
            _p.npc.bubble_timer = global.kd_bubble_time * 60;
            kd_chat_add(_p.npc.npc_name, _p.text, make_colour_rgb(150, 200, 255));
            kd_sfx(snd_chat_reply, 0.08);
        }
        array_delete(pending, _i, 1);
    }
}

// ================= INPUT =================
// phones (web): the game's typing bar answered (scr_kd_img kd_txt_ask) - the same as the Async Dialog event
if (txt_req == KD_TXT_REQ)
{
    var _ks = kd_txt_state();
    if (_ks == 2 || _ks == 3) { txt_val = kd_txt_get(); txt_done = (_ks == 2) ? 1 : 2; txt_req = -1; }
    else if (!name_editing && !chat_typing) { kd_txt_close(); txt_req = -1; }
}
if (!name_editing && !chat_typing) txt_done = 0;        // (an answer from the phone's text box that nothing waits for any more)
if (name_editing) kd_name_edit_step(_mx, _my, _click);
else if (chat_typing)
{
    // phones: the phone's own text box (get_string_async, Async Dialog event)
    if (kd_touch_on() && txt_req == -1 && txt_done == 0) txt_req = (global.kd_photo_pend != "") ? kd_txt_ask("Photo caption", "", 40, false) : kd_txt_ask("Say something", "", 60, true);
    if (txt_done == 1) keyboard_string = string(txt_val);
    chat_text = string_copy(keyboard_string, 1, 60);
    keyboard_string = chat_text;
    var _tdone = txt_done;
    txt_done = 0;
    var _tw = (txt_req != -1);                          // phones: the text box is up - only its OK / Cancel ends this

    if ((!_tw && kd_key_pressed(vk_enter)) || _tdone == 1)
    {
        chat_typing = false;
        keyboard_string = "";
        if (global.kd_photo_pend != "") { global.kd_photo_cap = string_copy(chat_text, 1, 40); chat_text = ""; }   // it was the caption for a photo (scr_kd_img)
        if (string_replace_all(chat_text, " ", "") != "")
        {
            var _msg = chat_text;
            with (obj_player)
            {
                bubble_text  = _msg;
                bubble_timer = global.kd_bubble_time * 60;
            }
            kd_chat_add(global.kd_name, _msg, c_white);
            kd_net_chat(_msg);                  // online KD Lobby: the others see it too
            kd_sfx(snd_chat_send, 0.03);
            if (kd_discord_bridge_on()) discord_req = kd_discord_post(global.kd_name, _msg);

            if (first_chat)
            {
                first_chat = false;
                kd_add_exp(10, "Said hi to the community");
            }

            // nearest NPC answers
            if (global.kd_npc_replies && instance_exists(obj_player))
            {
                var _npc = instance_nearest(obj_player.x, obj_player.y, obj_kd_npc);
                if (_npc != noone && point_distance(_npc.x, _npc.y, obj_player.x, obj_player.y) < 110)
                {
                    array_push(pending, { npc : _npc, text : kd_npc_reply(_msg, _npc.npc_name), delay : 45 });
                }
            }
        }
        chat_text = "";
    }
    else if (_tdone == 2 || (!_tw && (kd_key_pressed(vk_escape) || (_click && !point_in_rectangle(_mx, _my, 16, 720 - 64, 660, 720 - 16)))))
    {
        chat_typing = false;
        chat_text = "";
        keyboard_string = "";
    }
}
else if (settings_open)
{
    // (scr_kd_inv: sliders, switches, CLOSE) - Esc or the gear button closes it too
    if (kd_key_pressed(vk_escape)) { settings_open = false; kd_sfx(snd_ui_close); }
    else if (_click && point_in_rectangle(_mx, _my, gear_btn[0], gear_btn[1], gear_btn[2], gear_btn[3])) settings_open = false;
    else kd_set_step(_mx, _my, _click);
}
else if (skills_open || wp_open || _wp_stepped || kd_dlg_active())     // (a dialogue: E advances it, it doesn't pick things up)
{
    // the skill tree / weapon locker handle their own input
}
else if (select_open)
{
    // ---------- Character Creator (scr_kd_ui) ----------
    kd_cz_step(_mx, _my, _click);
}
else if (pets_open)
{
    kd_pets_panel_step(_mx, _my, _click);
}
else if (shop_open)
{
    kd_shop_panel_step(_mx, _my, _click);
}
else if (panel_open)
{
    if (panel.discord)
    {
        if (kd_key_pressed(vk_enter) || _click)
        {
            kd_sfx(snd_confirm);
            kd_discord_open();
            panel_open = false;
        }
        else if (kd_key_pressed(ord("E")) || kd_key_pressed(vk_escape))
        {
            panel_open = false;
            kd_sfx(snd_ui_close);
        }
    }
    else if (panel.feed)
    {
        // browse the feed
        var _n = array_length(feed_events);
        if (kd_key_pressed(vk_left) || kd_key_pressed(ord("A"))
            || (_click && point_in_rectangle(_mx, _my, feed_prev_btn[0], feed_prev_btn[1], feed_prev_btn[2], feed_prev_btn[3])))
        {
            feed_index = (feed_index - 1 + _n) mod _n;
            kd_sfx(snd_ui_click);
        }
        if (kd_key_pressed(vk_right) || kd_key_pressed(ord("D"))
            || (_click && point_in_rectangle(_mx, _my, feed_next_btn[0], feed_next_btn[1], feed_next_btn[2], feed_next_btn[3])))
        {
            feed_index = (feed_index + 1) mod _n;
            kd_sfx(snd_ui_click);
        }
        if (kd_key_pressed(ord("E")) || kd_key_pressed(vk_escape) || kd_key_pressed(vk_enter))
        {
            panel_open = false;
            kd_sfx(snd_ui_close);
        }
    }
    else if (kd_key_pressed(ord("E")) || kd_key_pressed(vk_escape) || kd_key_pressed(vk_enter) || _click)
    {
        panel_open = false;
        kd_sfx(snd_ui_close);
    }
}
else
{
    // open chat: T / Enter / click the chat button
    if (kd_key_pressed(ord("T")) || kd_key_pressed(vk_enter)
        || (_click && point_in_rectangle(_mx, _my, chat_btn[0], chat_btn[1], chat_btn[2], chat_btn[3])))
    {
        chat_typing = true;
        chat_text = "";
        keyboard_string = "";
        kd_sfx(snd_ui_click);
    }
    else if (_click && point_in_rectangle(_mx, _my, gear_btn[0], gear_btn[1], gear_btn[2], gear_btn[3]))
    {
        settings_open = true;
        kd_sfx(snd_ui_open);
    }
    else if (_click && point_in_rectangle(_mx, _my, discord_btn[0], discord_btn[1], discord_btn[2], discord_btn[3]))
    {
        kd_sfx(snd_confirm);
        kd_toast("Opening the KD Discord channel...", make_colour_rgb(150, 160, 255));
        kd_discord_open();
    }

    // stations
    near_station = noone;
    if (instance_exists(obj_player))
    {
        var _px = obj_player.x;
        var _py = obj_player.y;
        with (obj_station)
        {
            if (abs(_px - x) < 18 && abs(_py - y) < 10) other.near_station = id;
        }
    }
    // weapon lying in the room
    near_gun = noone;
    if (instance_exists(obj_player) && near_station == noone)
    {
        var _px2 = obj_player.x;
        var _py2 = obj_player.y;
        with (obj_gun)
        {
            if (!equipped && abs(_px2 - x) < 16 && abs(_py2 - y) < 24) other.near_gun = id;
        }
    }
    if (!chat_typing && near_gun != noone && instance_exists(near_gun) && kd_use_pressed())
    {
        var _wk = near_gun.weapon_key;
        kd_equip(instance_find(obj_player, 0), _wk);
        kd_sfx(snd_pickup, 0.02);
        instance_destroy(near_gun);
        near_gun = noone;
        var _wp = kd_weapon_get(_wk);
        if (_wp.type == "grapple") kd_toast("Equipped: " + _wp.name + "   (HOLD LEFT CLICK to hook + swing: A / D swing, W / S rope, SPACE jump off)", c_white);
        else if (_wp.type == "magnet") kd_toast("Equipped: " + _wp.name + "   (HOLD LEFT CLICK to pull things in, let go to fling them)", c_white);
        else if (_wp.type == "melee") kd_toast("Equipped: " + _wp.name + "   (LEFT CLICK to slash, number keys / mouse wheel to switch, Q to holster)", c_white);
        else kd_toast("Equipped: " + _wp.name + "   (aim with the mouse, LEFT CLICK to shoot, number keys / mouse wheel to switch)", c_white);
        kd_toast(_wp.desc, make_colour_rgb(255, 214, 90));
    }
    else if (!chat_typing && near_station != noone
        && (near_station.station == "select" || near_station.station == "pets" || near_station.station == "shop" || kd_is_door(near_station.station))
        && kd_use_pressed())                                    // (asked last: a touch USE tap is used up when read)
    {
        // special stations: character select + doors between rooms
        var _s = near_station.station;
        near_station.visited = true;
        if (_s == "select")
        {
            kd_cz_open("lab");      // Character Creator (scr_kd_ui)
        }
        else if (_s == "pets") kd_pets_open();      // Robot Pet Bay
        else if (_s == "shop") kd_shop_open();      // KD Item Shop
        else kd_use_door(_s);     // door_lab, door_select, door_range, door_roof, door_back (scr_kd_world)
    }
    else if (!chat_typing && near_station != noone && kd_use_pressed())
    {
        panel = kd_station_info(near_station.station);
        panel_open = true;
        kd_sfx(snd_ui_open);
        if (panel.feed)
        {
            feed_events = kd_events();
            feed_index  = 0;
        }
        if (!near_station.visited)
        {
            near_station.visited = true;
            kd_add_exp(panel.xp, panel.reason);
        }
    }
}

kd_fade_step();   // room transitions: fade out / in + the room title (scr_kd_gen)
global.ui_block = global.kd_actmenu || kd_fade_busy() || chat_typing || name_editing || settings_open || panel_open || select_open || skills_open || pets_open || shop_open || wp_open || kd_intro_blocks() || kd_boss_intro_blocks() || kd_dlg_active();
// a click that closed a menu should not also fire the gun: stay blocked until the button is released
if (_was_blocked && mouse_check_button(mb_left)) global.ui_block = true;

// hide the OS cursor during gameplay - the aiming circle replaces it
var _want_hidden = true;                 // obj_game Draw GUI draws the crosshair or the arrow (spr_cursor)
if (_want_hidden != cursor_hidden)
{
    cursor_hidden = _want_hidden;
    if (cursor_hidden) window_set_cursor(cr_none);
    else window_set_cursor(cr_default);
}

kd_pond_init();
kd_pond_step();                // the way between the lobby and the pond (scr_kd_pond)
kd_stop_step();                // ...and the bus stop (scr_kd_busstop)
kd_fish_step();                // fishing at the pond (scr_kd_fish)
