/// scr_kd_window - an adjustable game window for PC
///
///   * the window can be dragged to any size (Windows option "allow window resize")
///   * Settings -> "Window size" cycles 1280x720 / 1600x900 / 1920x1080 / 2560x1440 / Fullscreen
///   * F11 (or Alt+Enter) toggles fullscreen
/// The game picture is 16:9 (KD_SCREEN_W x KD_SCREEN_H). Whatever shape the window is, the picture and the
/// 1280 x 720 GUI are scaled by the same amount and centred (black bars on the sides / top), so the HUD
/// and the mouse always line up with the game.
/// kd_window_step() runs every step (obj_game and obj_title).

// a crash in the web build (HTML5) shows its error in a pop-up box (a phone has no console to read it from).
// Only the FIRST error is shown: once the game stops, GameMaker shuts its sound down and a sound that was still
// loading then throws a second, misleading error ("AudioBufferSourceNode ... BaseAudioContext").
global.kd_crash_shown = false;
if (os_browser != browser_not_a_browser)
{
    exception_unhandled_handler(function(_ex)
    {
        if (global.kd_crash_shown) return 0;
        global.kd_crash_shown = true;
        var _msg = "";
        if (is_struct(_ex))
        {
            if (variable_struct_exists(_ex, "longMessage") && !is_undefined(_ex.longMessage)) _msg = string(_ex.longMessage);
            else if (variable_struct_exists(_ex, "message")) _msg = string(_ex.message);
            if (variable_struct_exists(_ex, "stacktrace") && is_array(_ex.stacktrace))
                for (var _i = 0; _i < min(6, array_length(_ex.stacktrace)); _i++) _msg += "\n" + string(_ex.stacktrace[_i]);
        }
        else _msg = string(_ex);
        if (_msg == "" || _msg == "undefined") _msg = string(_ex);     // (web builds store the text under other names: show it all)
        _msg += "\n\nroom: " + room_get_name(room);
        show_debug_message(_msg);
        show_message("The game crashed - please send this to the developer:\n\n" + _msg);
        return 0;
    });
}

global.kd_win_sizes = [[1280, 720], [1600, 900], [1920, 1080], [2560, 1440]];
global.kd_win_mode  = 0;          // index into kd_win_sizes, or array_length(kd_win_sizes) = fullscreen
global.kd_win_last_w = -1;
global.kd_win_last_h = -1;

/// the name shown in Settings
function kd_window_mode_name()
{
    if (window_get_fullscreen()) return "Fullscreen";
    var _w = window_get_width(), _h = window_get_height();
    for (var i = 0; i < array_length(global.kd_win_sizes); i++)
        if (global.kd_win_sizes[i][0] == _w && global.kd_win_sizes[i][1] == _h) return string(_w) + " x " + string(_h);
    return string(_w) + " x " + string(_h) + " *";        // * = dragged to a custom size
}

/// Settings button: next window size (the last step is fullscreen, then back to the smallest)
function kd_window_next()
{
    var _n = array_length(global.kd_win_sizes);
    global.kd_win_mode = (global.kd_win_mode + 1) mod (_n + 1);
    kd_window_apply();
}

/// F11: fullscreen on / off (back to the last window size)
function kd_window_toggle_fullscreen()
{
    var _n = array_length(global.kd_win_sizes);
    if (window_get_fullscreen()) { if (global.kd_win_mode >= _n) global.kd_win_mode = 0; }
    else global.kd_win_mode = _n;
    kd_window_apply();
}

function kd_window_apply()
{
    var _n = array_length(global.kd_win_sizes);
    if (global.kd_win_mode >= _n) { window_set_fullscreen(true); return; }
    window_set_fullscreen(false);
    var _s = global.kd_win_sizes[global.kd_win_mode];
    // never bigger than the monitor
    var _w = min(_s[0], display_get_width()), _h = min(_s[1], display_get_height() - 60);
    var _k = min(_w / 16, _h / 9);
    _w = floor(_k * 16); _h = floor(_k * 9);
    window_set_size(_w, _h);
    window_center();
}

/// every step: when the window changes size, scale + centre the game picture and the GUI the same way
/// phones / tablets / the HTML5 build: as big as the screen allows, kept 16:9 (thin bars on a wider screen)
function kd_window_fill()
{
    return os_browser != browser_not_a_browser || os_type == os_android || os_type == os_ios;
}

function kd_window_step()
{
    kd_vkey_step();          // touch buttons pressing keys (scr_kd_touch): last step's presses count now
    if (kd_key_pressed(vk_f11)) kd_window_toggle_fullscreen();
    // HTML5: GameMaker puts the 1920x1080 canvas on the page at full size (cut off on phones / small windows),
    // so resize it to the browser window - only when the browser size changes (e.g. the phone is turned)
    if (os_browser != browser_not_a_browser)
    {
        if (!variable_global_exists("kd_brw_w")) { global.kd_brw_w = -1; global.kd_brw_h = -1; }
        if (browser_width > 0 && browser_height > 0 && (browser_width != global.kd_brw_w || browser_height != global.kd_brw_h))
        {
            global.kd_brw_w = browser_width;
            global.kd_brw_h = browser_height;
            window_set_size(browser_width, browser_height);
            global.kd_win_last_w = -1;                          // (the GUI below is worked out again)
        }
    }
    var _ww = window_get_width(), _wh = window_get_height();
    if (kd_window_fill())
    {
        if (_ww <= 0 || _wh <= 0) return;
        if (_ww == global.kd_win_last_w && _wh == global.kd_win_last_h) return;
        global.kd_win_last_w = _ww;
        global.kd_win_last_h = _wh;
        // the GUI fits the same 16:9 box as the picture (obj_game Post Draw) - never stretched
        var _kf = min(_ww / 1280, _wh / 720);
        display_set_gui_maximise(_kf, _kf, (_ww - 1280 * _kf) / 2, (_wh - 720 * _kf) / 2);
        return;
    }
    if (_ww <= 0 || _wh <= 0) return;                       // minimised
    if (_ww == global.kd_win_last_w && _wh == global.kd_win_last_h) return;
    global.kd_win_last_w = _ww;
    global.kd_win_last_h = _wh;
    // the GUI: 1280 x 720, scaled to fit, centred (the same box the game picture is drawn in)
    var _k = min(_ww / 1280, _wh / 720);
    var _ox = (_ww - 1280 * _k) / 2, _oy = (_wh - 720 * _k) / 2;
    display_set_gui_maximise(_k, _k, _ox, _oy);
}

/// (Draw GUI, last) phone held upright: cover the screen and ask to turn it sideways (the game is landscape)
function kd_rotate_hint_draw()
{
    if (!kd_window_fill()) return;
    var _tall = (os_browser != browser_not_a_browser) ? (browser_height > browser_width) : (window_get_height() > window_get_width());
    if (!_tall) return;
    draw_set_alpha(0.92);
    draw_set_colour(make_colour_rgb(12, 10, 20));
    draw_rectangle(0, 0, 1280, 720, false);
    draw_set_alpha(1);
    // a little phone turning sideways
    var _a = 90 * clamp((sin(current_time / 400) + 1) * 0.6, 0, 1);
    var _cx = 640, _cy = 300;
    draw_set_colour(c_white);
    var _p = [[-40, -70], [40, -70], [40, 70], [-40, 70]];
    for (var _k = 0; _k < 4; _k++)
    {
        var _q1 = _p[_k], _q2 = _p[(_k + 1) mod 4];
        var _x1 = _cx + lengthdir_x(_q1[0], -_a) + lengthdir_x(_q1[1], -_a - 90), _y1 = _cy + lengthdir_y(_q1[0], -_a) + lengthdir_y(_q1[1], -_a - 90);
        var _x2 = _cx + lengthdir_x(_q2[0], -_a) + lengthdir_x(_q2[1], -_a - 90), _y2 = _cy + lengthdir_y(_q2[0], -_a) + lengthdir_y(_q2[1], -_a - 90);
        draw_line_width(_x1, _y1, _x2, _y2, 6);
    }
    draw_set_font(KD_FONT_TEXT);
    draw_set_halign(fa_center);
    draw_set_valign(fa_top);
    draw_text_transformed(640, 430, "Turn your phone sideways", 2, 2, 0);
    draw_set_halign(fa_left);
}