/// obj_title - Step
kd_window_step();          // resizable window: keep the game + GUI letterboxed together, F11 = fullscreen (scr_kd_window)
t += 1;
if (os_browser != browser_not_a_browser && kd_audio_ok() && (current_time mod 1000) < 20) { kd_music_update(); }   // web: (re)start the music once the browser lets the game play sound
var _mx = kd_gui_mx(0);
var _my = kd_gui_my(0);
var _click = mouse_check_button_pressed(mb_left);
// TOUCH (phones / tablets / a phone browser): read every finger, and also count a finger LIFTING as a tap - on many
// phones the touch position isn't updated yet on the frame the finger lands, so a press alone can miss the button
var _taps = [];                                                  // [gui x, gui y] of this step's taps
for (var _d = 0; _d < 5; _d++)
{
    if (device_mouse_check_button_released(_d, mb_left))
        array_push(_taps, [kd_gui_mx(_d), kd_gui_my(_d)]);
}
// one finger can show up as two devices on some phones / browsers: after a tap has done something, ignore taps for a moment
if (!variable_instance_exists(id, "tap_cool")) tap_cool = 0;
if (tap_cool > 0) { tap_cool -= 1; _taps = []; }
if (!kd_touch_on() && !kd_window_fill()) _taps = [];             // (PC with a mouse: the normal click is enough)
// web / phones: a tap counts ONCE, when the finger lifts (counting the press as well made one tap act twice:
// the TOUCH button flicked on and straight back off, CONTROLS opened and closed again)
if (kd_touch_on() || kd_window_fill()) _click = array_length(_taps) > 0;

// menu pop: every line springs toward its size (selected = bigger), overshooting a little = a bouncy pop
for (var _i = 0; _i < array_length(menu); _i++)
{
    var _want = (_i == sel) ? 2.5 : 2;
    menu_v[_i]  = (menu_v[_i] + (_want - menu_sc[_i]) * 0.32) * 0.62;
    menu_sc[_i] += menu_v[_i];
}

// fire embers: rise, drift, flicker, burn out -> a new one starts at the bottom
for (var _i = 0; _i < array_length(embers); _i++)
{
    var _e = embers[_i];
    _e.x += _e.vx + sin((t + _e.ph) * 0.07) * 0.4;
    _e.y += _e.vy;
    _e.vy *= 0.995;
    _e.life -= 1;
    if (_e.life <= 0 || _e.y < -10) embers[_i] = kd_title_ember(false);
}

if (starting != "")
{
    fade = min(1, fade + 0.05);
    if (fade >= 1)
    {
        if (starting == "single")
        {
            global.kd_online = false;                // Singleplayer: offline
            global.kd_gen_rooms = 1;                 // room 1 of the generated rooms
            global.kd_found_pets = [];               // no robot pets found yet
            global.kd_single_cz = true;              // make your builder first (obj_room_gen opens the creator)
            kd_gen_next(false);                      // a random-shaped generated room (scr_kd_gen)
        }
        else { global.kd_online = true; global.kd_intro_pending = true; room_goto(rm_lobby); }   // Multiplayer: the online lobby + rooms (scr_kd_net)
    }
    exit;
}

// the TOUCH CONTROLS on / off button, top right (a phone / tablet browser may not say it's one)
kd_touch_detect();
{
    var _tr = kd_touch_toggle_rect(), _hit = false;
    if (mouse_check_button_pressed(mb_left) && !kd_touch_on() && !kd_window_fill() && point_in_rectangle(_mx, _my, _tr[0], _tr[1], _tr[2], _tr[3])) _hit = true;
    for (var _k = 0; _k < array_length(_taps); _k++) if (point_in_rectangle(_taps[_k][0], _taps[_k][1], _tr[0] - 10, _tr[1] - 10, _tr[2] + 10, _tr[3] + 10)) _hit = true;
    if (_hit)
    {
        var _was = kd_touch_on();
        global.kd_touch_force = !_was;
        if (_was) global.kd_touch_seen = false;
        kd_sfx(snd_ui_click);
        tap_cool = 12;
        exit;
    }
}

if (show_controls)
{
    if (_click || kd_key_pressed(vk_escape) || kd_key_pressed(vk_enter) || kd_key_pressed(vk_space))
    {
        show_controls = false;
        tap_cool = 12;
        kd_sfx(snd_ui_close);
    }
    exit;
}

// keyboard
var _n = array_length(menu);
if (kd_key_pressed(vk_up) || kd_key_pressed(ord("W")))   { sel = (sel - 1 + _n) mod _n; kd_sfx(snd_ui_click); }
if (kd_key_pressed(vk_down) || kd_key_pressed(ord("S"))) { sel = (sel + 1) mod _n; kd_sfx(snd_ui_click); }
var _go = kd_key_pressed(vk_enter) || kd_key_pressed(vk_space) || kd_key_pressed(ord("E"));

// mouse: hover selects, click activates
for (var _i = 0; _i < _n; _i++)
{
    var _r = kd_title_btn_rect(_i);
    if (point_in_rectangle(_mx, _my, _r[0], _r[1], _r[2], _r[3]))
    {
        if (sel != _i && (_mx != mx_prev || _my != my_prev)) { sel = _i; kd_sfx(snd_ui_click, 0.1, 0.5); }
        if (_click && array_length(_taps) == 0) { sel = _i; _go = true; }
    }
    // a finger tap: a slightly bigger area (fingers are less exact than a mouse)
    for (var _k = 0; _k < array_length(_taps); _k++)
        if (!_go && point_in_rectangle(_taps[_k][0], _taps[_k][1], _r[0] - 30, _r[1] - 5, _r[2] + 90, _r[3] + 5)) { sel = _i; _go = true; }
}
mx_prev = _mx;
my_prev = _my;
// touch screens: a tap that didn't land on any menu button starts the selected one (SINGLEPLAYER at first) -
// so the game always starts, even if the browser lines taps up a little off
// (only for SINGLEPLAYER / MULTIPLAYER: a stray tap must never quit the game or open CONTROLS)
// (removed: phones must press a menu button to start - a tap anywhere else does nothing)

if (_go)
{
    tap_cool = 12;
    switch (menu[sel])
    {
        case "SINGLEPLAYER": kd_sfx(snd_confirm); starting = "single"; break;
        case "MULTIPLAYER":  kd_sfx(snd_confirm); starting = "multi";  break;
        case "CONTROLS":     kd_sfx(snd_ui_open); show_controls = true; break;
        case "QUIT":         if (os_browser == browser_not_a_browser) game_end(); break;   // (a web page can't close itself)
    }
}
