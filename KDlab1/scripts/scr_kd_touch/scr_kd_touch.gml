/// scr_kd_touch - MOBILE / HTML5 touch controls (landscape). Multi-touch, up to 5 fingers.
///
///   LEFT THUMB  a floating joystick: put a finger anywhere on the left half, slide to walk; push UP to jump
///   RIGHT THUMB the big crosshair button (spr_touch_fire): hold = fire, slide away from it = aim that way
///   DASH        spr_touch_dash         SWAP  spr_touch_swap (next weapon)       EMOTE spr_touch_emote (random emote)
///   USE         the round "E" button: the E key (go through a portal / door, open crates, talk, pick up) - kd_use_pressed()
///   GRENADE     the round "G" button: the G key - throws a grenade the way the gun is aiming - kd_nade_pressed()
///
/// On by itself on phones / tablets (also in a phone browser = the HTML5 build). On PC press F8 to try it
/// with the mouse. obj_game: Step -> kd_touch_step(), Draw GUI -> kd_touch_draw().
/// The player (obj_player Step) and the gun (obj_gun End Step) read global.kd_tc.

#macro KD_TOUCH_STICK_R   95      // joystick radius (GUI px)
#macro KD_TOUCH_DEAD      0.25    // joystick dead zone (0..1)

global.kd_touch_force = false;    // F8 on PC / the TOUCH button on the title screen
global.kd_touch_seen  = false;    // a second finger was seen (multi-touch = a touch screen): turn them on by themselves
global.kd_tc = { left : false, right : false, up : false, down : false, jump : false, dash : false,
                 aim_on : false, aim_dir : 0, fire : false,
                 mv_id : -1, mv_x : 0, mv_y : 0, mv_kx : 0, mv_ky : 0, aim_id : -1, aim_kx : 0, aim_ky : 0,
                 prev_up : false, press_t : [0, 0, 0], use_t : 0, use_press : 0, nade_t : 0, nade_press : 0, dev_ctrl : [false, false, false, false, false], dev_t : [0, 0, 0, 0, 0] };   // dev_ctrl: that finger went down on a touch control   // press_t: little press animations (dash, swap, emote)

// ================================================================ VIRTUAL KEYS
// Every keyboard shortcut in the game is read through kd_key_pressed() / kd_key_held() instead of keyboard_check_*:
// the real key OR the same key "pressed" by a touch button (the MENU panel, BACK, the round buttons ...).
// So PC (keys) and phones (buttons) run exactly the same code.
// A touch button calls kd_vkey_press(key); from the next step it counts as pressed for one whole step, so every
// object sees it exactly once, whether its Step runs before or after obj_game's.
global.kd_vk_pending = [];
global.kd_vk_active  = [];
global.kd_vk_hold    = [];          // keys held down by a touch button (kd_vkey_hold) - read by kd_key_held()
global.kd_tap_eaten  = false;       // this step's finger tap was used by a touch button: menus underneath ignore it
global.kd_actmenu    = false;       // the touch MENU panel (all the keyboard-only actions) is open

/// a touch button "presses" a key (counts from the next step, for one step)
function kd_vkey_press(_key) { array_push(global.kd_vk_pending, _key); }
/// (kd_window_step, at the very start of obj_game / obj_title Step) last step's touch presses become this step's
function kd_vkey_step()
{
    global.kd_vk_active  = global.kd_vk_pending;
    global.kd_vk_pending = [];
    global.kd_vk_hold    = [];
}
/// keyboard_check_pressed, but a touch button can press the key too
function kd_key_pressed(_key)
{
    if (keyboard_check_pressed(_key)) return true;
    var _a = global.kd_vk_active;
    for (var i = 0; i < array_length(_a); i++) if (_a[i] == _key) return true;
    return false;
}
/// keyboard_check, but a touch button can hold the key too
function kd_key_held(_key)
{
    if (keyboard_check(_key)) return true;
    var _a = global.kd_vk_hold;
    for (var i = 0; i < array_length(_a); i++) if (_a[i] == _key) return true;
    return false;
}

function kd_touch_on()
{
    if (global.kd_touch_force || global.kd_touch_seen) return true;
    if (os_type == os_android || os_type == os_ios) return true;
    // the HTML5 build in a browser: on for anything that isn't a desktop computer (a phone / tablet browser).
    // (an iPad browser says it's a Mac: there the TOUCH button on the title screen, or two fingers, turns them on)
    if (os_browser != browser_not_a_browser && os_type != os_windows && os_type != os_macosx && os_type != os_linux) return true;
    return false;
}
/// (every step, title + game) a second finger on the screen = it's a touch screen: show the touch controls
function kd_touch_detect()
{
    if (!global.kd_touch_seen && (device_mouse_check_button(1, mb_left) || device_mouse_check_button(2, mb_left))) global.kd_touch_seen = true;
}
/// the TOUCH CONTROLS on / off button on the title screen (top right): [x1, y1, x2, y2]
function kd_touch_toggle_rect() { return [1040, 20, 1256, 60]; }

/// button centres + their size on the 1280 x 720 GUI: [x, y, radius, sprite, scale]
function kd_touch_buttons()
{
    return {
        // (the art: controller.png cut into one sprite per button, 4x pixels; the scale makes each fill its tap circle)
        // (smaller: 78% of the first size, pulled in toward the bottom-right corner so the group stays together)
        fire  : [1155, 599,  78, spr_touch_fire,  0.72],
        dash  : [1011, 658,  45, spr_touch_dash,  0.72],
        emote : [1011, 544,  41, spr_touch_emote, 0.75],
        swap  : [1183, 430,  48, spr_touch_swap,  0.7],
        use   : [1066, 432,  39, spr_touch_e,     0.67],  // the "E" key
        nade  : [1132, 352,  34, spr_touch_g,     0.66],  // the "G" key - grenade
        shld  : [1040, 352,  34, spr_touch_f,     0.66]   // the "F" key - shield dome
    };
}

/// (obj_game Step) read every finger
function kd_touch_step()
{
    if (kd_key_pressed(vk_f8)) { global.kd_touch_force = !global.kd_touch_force; kd_toast("Touch controls " + (global.kd_touch_force ? "ON (mouse = finger)" : "OFF") + "   (F8)", c_white); }
    kd_touch_detect();
    kd_touch_ui_step();                                  // MENU / BACK buttons + the MENU panel
    var _t = global.kd_tc;
    _t.jump = false; _t.dash = false;
    for (var k = 0; k < 3; k++) _t.press_t[k] = max(0, _t.press_t[k] - 1);
    _t.use_t = max(0, _t.use_t - 1);                    // (a USE tap stays live for 2 steps, whoever reads it first takes it)
    _t.use_press = max(0, _t.use_press - 1);
    _t.nade_t = max(0, _t.nade_t - 1);
    _t.nade_press = max(0, _t.nade_press - 1);
    _t.shld_press = max(0, (_t[$ "shld_press"] ?? 0) - 1);
    if (!kd_touch_on() || room == rm_title || !instance_exists(obj_player) || global.ui_block)
    {
        _t.left = false; _t.right = false; _t.up = false; _t.down = false; _t.fire = false; _t.aim_on = false;
        _t.mv_id = -1; _t.aim_id = -1;
        return;
    }
    var _b = kd_touch_buttons();
    // new fingers: which control did they land on?
    for (var i = 0; i < 5; i++)
    {
        if (!device_mouse_check_button_pressed(i, mb_left)) continue;
        var _gx = kd_gui_mx(i), _gy = kd_gui_my(i);
        _t.dev_ctrl[i] = true;                          // (cleared below if it didn't land on a control)
        _t.dev_t[i] = global.kd_frame;                  // (when it landed: a quick tap is still a tap - kd_touch_ui_step)
        var _mr = kd_menu_btn_rect();
        if (point_in_rectangle(_gx, _gy, _mr[0] - 8, _mr[1] - 8, _mr[2] + 8, _mr[3] + 8)) { _t.dev_ctrl[i] = false; continue; }   // the MENU button (on lift)
        if (point_distance(_gx, _gy, _b.fire[0], _b.fire[1]) < _b.fire[2]) { _t.aim_id = i; continue; }
        if (point_distance(_gx, _gy, _b.dash[0], _b.dash[1]) < _b.dash[2]) { _t.dash = true; _t.press_t[0] = 10; continue; }
        if (point_distance(_gx, _gy, _b.use[0], _b.use[1]) < _b.use[2]) { _t.use_t = 2; _t.use_press = 10; continue; }
        if (point_distance(_gx, _gy, _b.nade[0], _b.nade[1]) < _b.nade[2]) { _t.nade_t = 2; _t.nade_press = 10; continue; }
        if (point_distance(_gx, _gy, _b.shld[0], _b.shld[1]) < _b.shld[2]) { kd_vkey_press(ord("F")); _t.shld_press = 10; continue; }
        if (point_distance(_gx, _gy, _b.swap[0], _b.swap[1]) < _b.swap[2])
        {
            _t.press_t[1] = 10;
            with (obj_player) if (array_length(global.kd_owned) > 1) kd_weapon_cycle(id, 1);
            continue;
        }
        if (point_distance(_gx, _gy, _b.emote[0], _b.emote[1]) < _b.emote[2])
        {
            _t.press_t[2] = 10;
            var _list = kd_emote_list();
            with (obj_player) kd_emote_play(id, _list[irandom(array_length(_list) - 1)].key);
            continue;
        }
        if (_gx < 640 && _gy > 150 && _t.mv_id < 0) { _t.mv_id = i; _t.mv_x = _gx; _t.mv_y = _gy; continue; }   // joystick starts where you touch
        _t.dev_ctrl[i] = false;                         // landed on nothing: lifting it is a normal tap
    }
    // the joystick
    _t.left = false; _t.right = false; _t.up = false; _t.down = false;
    if (_t.mv_id >= 0 && device_mouse_check_button(_t.mv_id, mb_left))
    {
        var _dx = kd_gui_mx(_t.mv_id) - _t.mv_x, _dy = kd_gui_my(_t.mv_id) - _t.mv_y;
        var _l = point_distance(0, 0, _dx, _dy);
        if (_l > KD_TOUCH_STICK_R) { _dx *= KD_TOUCH_STICK_R / _l; _dy *= KD_TOUCH_STICK_R / _l; }
        _t.mv_kx = _dx / KD_TOUCH_STICK_R; _t.mv_ky = _dy / KD_TOUCH_STICK_R;
        _t.right = _t.mv_kx > KD_TOUCH_DEAD;  _t.left = _t.mv_kx < -KD_TOUCH_DEAD;
        _t.down  = _t.mv_ky > 0.6;            _t.up   = _t.mv_ky < -0.55;
    }
    else { _t.mv_id = -1; _t.mv_kx = 0; _t.mv_ky = 0; }
    _t.jump = _t.up && !_t.prev_up;                     // pushing the stick up = jump (once per push)
    _t.prev_up = _t.up;
    // the aim / fire button
    _t.fire = false;
    if (_t.aim_id >= 0 && device_mouse_check_button(_t.aim_id, mb_left))
    {
        // FIRE only shoots: the gun aims by itself (the nearest enemy, else the left stick's way - kd_aim_dir)
        var _p = instance_find(obj_player, 0);
        _t.aim_on = false;
        _t.aim_dir = kd_aim_dir(_p, _p.x, _p.y - 12);
        _t.aim_kx = 0; _t.aim_ky = 0;
        _t.fire = true;
    }
    else { _t.aim_id = -1; _t.aim_kx = 0; _t.aim_ky = 0; }
}

/// (Draw GUI) the joystick + the four buttons
function kd_touch_draw()
{
    if (!kd_touch_on() || room == rm_title || !instance_exists(obj_player)) return;
    var _t = global.kd_tc, _b = kd_touch_buttons();
    // joystick: a soft ring + knob (where your thumb went down, or resting bottom-left)
    var _jx = (_t.mv_id >= 0) ? _t.mv_x : 175, _jy = (_t.mv_id >= 0) ? _t.mv_y : 560;
    draw_set_alpha((_t.mv_id >= 0) ? 0.5 : 0.28);
    draw_set_colour(c_black);
    draw_circle(_jx, _jy, KD_TOUCH_STICK_R, false);
    draw_set_alpha((_t.mv_id >= 0) ? 0.9 : 0.5);
    draw_set_colour(make_colour_rgb(220, 224, 232));
    draw_circle(_jx, _jy, KD_TOUCH_STICK_R, true);
    draw_circle(_jx, _jy, KD_TOUCH_STICK_R - 1, true);
    var _kx = _jx + _t.mv_kx * KD_TOUCH_STICK_R, _ky = _jy + _t.mv_ky * KD_TOUCH_STICK_R;
    draw_set_colour(make_colour_rgb(40, 40, 52));
    draw_circle(_kx, _ky + 3, 38, false);
    draw_set_colour(make_colour_rgb(236, 238, 244));
    draw_circle(_kx, _ky, 38, false);
    draw_set_colour(make_colour_rgb(190, 194, 206));
    draw_circle(_kx, _ky, 38, true);
    draw_set_alpha(1);
    // buttons (pressed = squashed a little and darker)
    var _keys = ["dash", "swap", "emote"];
    for (var k = 0; k < 3; k++)
    {
        var _bb = variable_struct_get(_b, _keys[k]);
        var _p = _t.press_t[k] / 10;
        draw_sprite_ext(_bb[3], 0, _bb[0], _bb[1] + 3 * _p, _bb[4] * (1 + 0.08 * _p), _bb[4] * (1 - 0.1 * _p), 0, merge_colour(c_white, c_gray, _p), 0.92);
    }
    // the SWAP button shows the weapon in your hand on its face (faded while holstered), pressed down with the button
    if (variable_global_exists("kd_weapon") && global.kd_weapon != "")
    {
        var _sw = _b.swap, _sp = _t.press_t[1] / 10;
        kd_nx_weapon_icon(global.kd_weapon, _sw[0] + 3, _sw[1] - 3 + 3 * _sp, 48, 3, make_colour_rgb(30, 24, 44), true, global.kd_weapon_out ? 1 : 0.5);
    }
    // a name under each picture button (DASH already has its name on it)
    kd_touch_label(_b.swap[0],  _b.swap[1] + _b.swap[2] + 14,   "SWAP",  fa_center);
    kd_touch_label(_b.emote[0], _b.emote[1] + _b.emote[2] + 10, "EMOTE", fa_center);
    kd_touch_label(_b.fire[0],  _b.fire[1] + _b.fire[2] + 16,   "FIRE",  fa_center);
    // USE (the E key) and GRENADE (the G key): the E / G buttons from the art (greyed out with no grenades left)
    var _nn = variable_global_exists("kd_grenades") ? global.kd_grenades : 0;
    kd_touch_sprite_btn(_b.use,  _t.use_press / 10,  c_white);
    kd_touch_sprite_btn(_b.nade, _t.nade_press / 10, (_nn > 0) ? c_white : c_gray);
    kd_touch_label(_b.use[0], _b.use[1] + _b.use[2] + 14, "USE", fa_center);
    var _shp = instance_find(obj_player, 0);
    kd_touch_sprite_btn(_b.shld, (_t[$ "shld_press"] ?? 0) / 10, (_shp != noone && _shp.shield_cd > 0) ? c_gray : c_white);
    kd_touch_label(_b.shld[0] - _b.shld[2] - 8, _b.shld[1], "SHIELD", fa_right);     // (left of F: GRENADE sits above G)
    kd_touch_label(_b.nade[0], _b.nade[1] - _b.nade[2] - 22, "GRENADE x" + string(_nn), fa_center);
    // the fire button: the crosshair face slides toward where you aim while you hold it
    var _fb = _b.fire;
    draw_sprite_ext(_fb[3], 0, _fb[0], _fb[1], _fb[4], _fb[4], 0, _t.fire ? make_colour_rgb(255, 210, 210) : c_white, 0.92);
    if (_t.fire)
    {
        draw_set_alpha(0.85);
        draw_set_colour(make_colour_rgb(230, 50, 80));
        draw_circle(_fb[0] + _t.aim_kx, _fb[1] + _t.aim_ky, 16, false);
        draw_set_alpha(1);
    }
    draw_set_colour(c_white);
}

/// a touch button drawn from its sprite: _bb = [x, y, radius, sprite, scale], _p = 0..1 pressed (squashed + darker)
function kd_touch_sprite_btn(_bb, _p, _col)
{
    draw_sprite_ext(_bb[3], 0, _bb[0], _bb[1] + 3 * _p, _bb[4] * (1 + 0.08 * _p), _bb[4] * (1 - 0.1 * _p), 0, merge_colour(_col, c_gray, _p), 0.95);
}

/// a round touch button: _bb = [x, y, radius, ...], _p = 0..1 pressed, a big letter in it and a small label under it
function kd_touch_round_btn(_bb, _p, _letter, _label, _col)
{
    var _r = _bb[2] * (1 - 0.08 * _p), _y = _bb[1] + 3 * _p;
    draw_set_alpha(0.5);
    draw_set_colour(c_black);
    draw_circle(_bb[0], _y, _r, false);
    draw_set_alpha(0.92);
    draw_set_colour(merge_colour(_col, c_gray, _p));
    draw_circle(_bb[0], _y, _r, true);
    draw_circle(_bb[0], _y, _r - 1, true);
    draw_circle(_bb[0], _y, _r - 2, true);
    draw_set_font(KD_FONT_TEXT);
    draw_set_halign(fa_center);
    draw_set_valign(fa_middle);
    draw_set_colour(c_white);
    draw_text_transformed(_bb[0], _y, _letter, 2, 2, 0);
    draw_set_halign(fa_left);
    draw_set_valign(fa_top);
    draw_set_alpha(1);
    // its name: under it, or (GRENADE - the SWAP button is under it) to its left
    if (_letter == "G") kd_touch_label(_bb[0] - _bb[2] - 10, _bb[1], _label, fa_right);
    else kd_touch_label(_bb[0], _bb[1] + _bb[2] + 14, _label, fa_center);
}

/// a touch button's name: small white text on a dark pill so it reads over the game. _y = the text's middle,
/// _ha = fa_center (centred on _x) or fa_right (ends at _x)
function kd_touch_label(_x, _y, _txt, _ha)
{
    draw_set_font(KD_FONT_TEXT);
    var _sc = 1;                     // (full size: at 0.7 it was too small to read on a phone)
    var _w = string_width(_txt) * _sc, _h = string_height("M") * _sc;
    var _x1 = (_ha == fa_right) ? _x - _w : _x - _w / 2;
    draw_set_alpha(0.6);
    draw_set_colour(c_black);
    draw_roundrect_ext(_x1 - 8, _y - _h / 2 - 2, _x1 + _w + 8, _y + _h / 2 + 2, 10, 10, false);
    draw_set_alpha(1);
    draw_set_colour(c_white);
    draw_set_halign(fa_left);
    draw_set_valign(fa_middle);
    draw_text_transformed(_x1, _y, _txt, _sc, _sc, 0);
    draw_set_valign(fa_top);
}

/// the GRENADE action: the G key, or the touch G button (one tap = one throw)
function kd_nade_pressed()
{
    if (kd_key_pressed(ord("G"))) return true;
    var _t = global.kd_tc;
    if (_t.nade_t > 0) { _t.nade_t = 0; return true; }
    return false;
}

/// where the player is aiming, as a direction: touch controls = the way the gun points (the aim / fire button),
/// or straight ahead if you haven't aimed yet; mouse = toward the mouse from (_x, _y)
function kd_aim_dir(_p, _x, _y)
{
    if (kd_touch_on())
    {
        var _t = global.kd_tc;
        // AUTO-AIM only while FIRE is held: then the gun snaps to the nearest enemy
        if (_t.aim_id >= 0) { var _ad = kd_auto_aim_dir(_p); if (!is_undefined(_ad)) return _ad; }
        // otherwise you aim freely: the way the LEFT stick points (kept when you let go)
        if (_t.mv_id >= 0 && point_distance(0, 0, _t.mv_kx, _t.mv_ky) > 0.3) _t.stick_dir = point_direction(0, 0, _t.mv_kx, _t.mv_ky);
        if (variable_struct_exists(_t, "stick_dir")) return _t.stick_dir;
        return (_p.facing >= 0) ? 0 : 180;
    }
    return point_direction(_x, _y, kd_mouse_wx(), kd_mouse_wy());
}

/// the USE action: the E key, or the touch USE button (taken by the first thing that asks, so one tap = one use)
function kd_use_pressed()
{
    if (kd_key_pressed(ord("E"))) return true;
    var _t = global.kd_tc;
    if (_t.use_t > 0) { _t.use_t = 0; return true; }
    return false;
}

/// (Draw GUI, last) a ring under every finger touching the screen, where the GAME thinks it is.
/// Shows up only with touch controls on: if the rings sit under your fingers, touch reaches the game; if they're
/// off to one side the screen scaling is off; no rings at all = the browser isn't passing touches on.
function kd_touch_marks_draw()
{
    return;                     // (debug rings under each finger: off - they looked like a trackpad / cursor on phones)
    if (!kd_touch_on()) return;
    for (var i = 0; i < 5; i++)
    {
        if (!device_mouse_check_button(i, mb_left)) continue;
        // teal ring: where the game now thinks the finger is (kd_gui_mx/my)
        var _x = kd_gui_mx(i), _y = kd_gui_my(i);
        draw_set_alpha(0.55);
        draw_set_colour(make_colour_rgb(78, 214, 200));
        draw_circle(_x, _y, 26, true);
        draw_circle(_x, _y, 25, true);
        draw_circle(_x, _y, 4, false);
        // pink ring: GameMaker's own answer (device_mouse_x_to_gui) - the one that was off on phones
        var _px = device_mouse_x_to_gui(i), _py = device_mouse_y_to_gui(i);
        draw_set_colour(make_colour_rgb(255, 110, 180));
        draw_circle(_px, _py, 18, true);
        draw_circle(_px, _py, 17, true);
        draw_set_alpha(1);
    }
    draw_set_colour(c_white);
}

/// finger / mouse position on the 1280 x 720 GUI.
/// HTML5: worked out from the raw position on the canvas. kd_web_shrink() is 1 while the canvas is the browser's
/// size (scr_kd_window resizes it); if the page ever shows the canvas smaller than it is, it undoes that shrink.
function kd_web_shrink()
{
    var _ww = max(1, window_get_width()), _wh = max(1, window_get_height());
    if (browser_width <= 0 || browser_height <= 0) return 1;
    return max(0.05, min(browser_width / _ww, browser_height / _wh));
}
/// the same, for one axis (0 = x, 1 = y): the page can stretch the canvas unevenly (fullscreen, a phone's address
/// bar showing / hiding), and one shared factor then puts every touch off - more so toward the edges
function kd_web_shrink_axis(_a)
{
    if (browser_width <= 0 || browser_height <= 0) return 1;
    return (_a == 0) ? max(0.05, browser_width / max(1, window_get_width())) : max(0.05, browser_height / max(1, window_get_height()));
}
/// (obj_game) a finger lifted this step, on ANY slot: true, and obj_game.tap_devs = every slot that lifted
function kd_tap_released()
{
    tap_devs = [];
    for (var _d = 0; _d < 5; _d++) if (device_mouse_check_button_released(_d, mb_left)) array_push(tap_devs, _d);
    return array_length(tap_devs) > 0;
}
/// (obj_game, the step after) where that tap really was: on some phones ONE finger lifts as TWO slots, one of them
/// still at the PREVIOUS tap's spot - taking that one made every tap land where the last one was (tap twice to
/// pick anything). So: of the slots that lifted, the one farthest from the last tap's spot is the real finger.
function kd_tap_pos()
{
    var _bx = kd_gui_mx(0), _by = kd_gui_my(0), _bd = -1;
    for (var _i = 0; _i < array_length(tap_devs); _i++)
    {
        var _x = kd_gui_mx(tap_devs[_i]), _y = kd_gui_my(tap_devs[_i]), _dd = point_distance(_x, _y, tap_lx, tap_ly);
        if (_dd > _bd) { _bd = _dd; _bx = _x; _by = _y; }
    }
    tap_lx = _bx; tap_ly = _by;
    return [_bx, _by];
}
function kd_gui_mx(_dev)
{
    if (os_browser == browser_not_a_browser) return device_mouse_x_to_gui(_dev);
    // the GUI sits in a centred 16:9 box (scr_kd_window: thin bars on a wider screen) - undo that box's offset + scale
    var _ww = max(1, window_get_width()), _wh = max(1, window_get_height());
    var _k = min(_ww / 1280, _wh / 720);
    return (device_mouse_raw_x(_dev) / kd_web_shrink_axis(0) - (_ww - 1280 * _k) / 2) / _k;
}
function kd_gui_my(_dev)
{
    if (os_browser == browser_not_a_browser) return device_mouse_y_to_gui(_dev);
    var _ww = max(1, window_get_width()), _wh = max(1, window_get_height());
    var _k = min(_ww / 1280, _wh / 720);
    return (device_mouse_raw_y(_dev) / kd_web_shrink_axis(1) - (_wh - 720 * _k) / 2) / _k;
}

// ================================================================ TOUCH MENU / BACK (phones: everything a key does on PC)
/// the MENU button (top right, under the HUD icons) and the BACK button (bottom left, while a panel is open)
function kd_menu_btn_rect() { return [1120, 66, 1264, 104]; }
function kd_back_btn_rect() { return [16, 662, 176, 706]; }

/// the MENU panel's buttons: [label, key it presses, "test" = a testing / debug key]
function kd_actmenu_items()
{
    return [
        ["BAG", ord("I"), "I", false],         ["SKILLS", ord("K"), "K", false],
        ["WEAPONS", vk_tab, "TAB", false],     ["MAP", ord("M"), "M", false],
        ["HOLSTER", ord("Q"), "Q", false],     ["SHIELD", ord("F"), "F", false],
        ["HEAL", ord("H"), "H", false],        ["CHAT", ord("T"), "T", false],
        ["TUTORIAL", vk_f1, "F1", false],      ["SHADER", vk_f2, "F2", false],
        ["SETTINGS", -2, "", false],           ["TITLE", -3, "", false],
        ["NEW FLOOR", vk_f5, "F5", true],      ["TEST ROOM", vk_f9, "F9", true],
        ["ROBOTS AGAIN", ord("B"), "B", true], ["TOUCH ON/OFF", vk_f8, "F8", true]
    ];
}
/// the panel and the rectangle of button _i: [x1, y1, x2, y2]
function kd_actmenu_rect() { return [300, 112, 980, 640]; }
function kd_actmenu_btn(_i)
{
    var _col = _i mod 4, _row = _i div 4;
    var _x = 324 + _col * 162, _y = 178 + _row * 86 + ((_row >= 3) ? 40 : 0);   // (the TEST row sits a bit lower)
    return [_x, _y, _x + 148, _y + 70];
}

/// is one of obj_game's panels / menus open (then BACK is shown, and it sends ESC)
function kd_touch_panel_open()
{
    if (!instance_exists(obj_game)) return false;
    var _o = false;
    with (obj_game)
    {
        _o = settings_open || skills_open || pets_open || shop_open || wp_open || panel_open || chat_typing || name_editing
             || (select_open && cz_mode != "start" && cz_mode != "single");
    }
    return _o;
}

/// (kd_touch_step, every step) the MENU / BACK buttons and the MENU panel. A tap they use is "eaten" this step
/// (global.kd_tap_eaten) so the HUD / menus underneath don't also react to it.
function kd_touch_ui_step()
{
    global.kd_tap_eaten = false;
    if (!kd_touch_on() || room == rm_title) { global.kd_actmenu = false; return; }
    // this step's finger lifts (a tap counts when the finger LIFTS - see obj_title)
    var _taps = [];
    for (var i = 0; i < 5; i++) if (device_mouse_check_button_released(i, mb_left)) array_push(_taps, [kd_gui_mx(i), kd_gui_my(i), i]);
    // a finger that went down on a touch control (stick / fire / dash ...) lifting is not a tap on the HUD
    for (var k = 0; k < array_length(_taps); k++)
    {
        // only a REAL control use eats the tap: it lifts on a round button, or the finger was held / dragged
        // (> 1/4 s, the stick). A quick tap elsewhere is a normal tap - phones often report the spot a finger
        // LANDS on late (the last finger's spot), and the stick covers the left half: HUD taps there needed two goes
        var _d = _taps[k][2];
        if (global.kd_tc.dev_ctrl[_d] && (global.kd_frame - global.kd_tc.dev_t[_d] > 15 || kd_touch_on_button(_taps[k][0], _taps[k][1]))) global.kd_tap_eaten = true;
        global.kd_tc.dev_ctrl[_taps[k][2]] = false;
    }
    if (array_length(_taps) == 0) return;
    var _tx = _taps[0][0], _ty = _taps[0][1];
    if (global.kd_actmenu)
    {
        global.kd_tap_eaten = true;
        var _items = kd_actmenu_items();
        for (var i = 0; i < array_length(_items); i++)
        {
            var _r = kd_actmenu_btn(i);
            if (!point_in_rectangle(_tx, _ty, _r[0], _r[1], _r[2], _r[3])) continue;
            var _key = _items[i][1];
            global.kd_actmenu = false;
            kd_sfx(snd_ui_click);
            if (_key == -2) { with (obj_game) { settings_open = true; } kd_sfx(snd_ui_open); }
            else if (_key == -3) { kd_touch_to_title(); }
            else kd_vkey_press(_key);
            return;
        }
        var _p = kd_actmenu_rect();
        if (!point_in_rectangle(_tx, _ty, _p[0], _p[1], _p[2], _p[3])) { global.kd_actmenu = false; kd_sfx(snd_ui_close); }   // tap outside = close
        return;
    }
    if (kd_touch_panel_open())
    {
        var _b = kd_back_btn_rect();
        if (point_in_rectangle(_tx, _ty, _b[0] - 8, _b[1] - 8, _b[2] + 8, _b[3] + 8)) { kd_vkey_press(vk_escape); global.kd_tap_eaten = true; }
        return;
    }
    if (global.ui_block) return;
    var _m = kd_menu_btn_rect();
    if (point_in_rectangle(_tx, _ty, _m[0] - 8, _m[1] - 8, _m[2] + 8, _m[3] + 8))
    {
        global.kd_actmenu = true;
        global.kd_tap_eaten = true;
        kd_sfx(snd_ui_open);
    }
}

/// MENU -> TITLE: back to the title screen
function kd_touch_to_title()
{
    global.kd_actmenu = false;
    room_goto(rm_title);
}

/// a pill button with a label (and an optional small key hint on the right)
function kd_touch_pill(_r, _label, _hint, _col, _alpha)
{
    draw_set_alpha(0.78 * _alpha);
    draw_set_colour(make_colour_rgb(14, 12, 24));
    draw_roundrect_ext(_r[0], _r[1], _r[2], _r[3], 14, 14, false);
    draw_set_alpha(_alpha);
    draw_set_colour(_col);
    draw_roundrect_ext(_r[0], _r[1], _r[2], _r[3], 14, 14, true);
    draw_roundrect_ext(_r[0] + 1, _r[1] + 1, _r[2] - 1, _r[3] - 1, 13, 13, true);
    draw_set_font(KD_FONT_TEXT);
    draw_set_valign(fa_middle);
    draw_set_colour(c_white);
    var _cy = (_r[1] + _r[3]) / 2 + 1;
    if (_hint != "")
    {
        draw_set_halign(fa_center);
        var _ls = kd_fit_scale(_label, 0.85, _r[2] - _r[0] - 16);
        draw_text_transformed((_r[0] + _r[2]) / 2, _cy - 9, _label, _ls, _ls, 0);
        draw_set_colour(_col);
        draw_text_transformed((_r[0] + _r[2]) / 2, _cy + 13, "[" + _hint + "]", 0.65, 0.65, 0);
    }
    else
    {
        draw_set_halign(fa_center);
        var _ls = kd_fit_scale(_label, 0.85, _r[2] - _r[0] - 16);
        draw_text_transformed((_r[0] + _r[2]) / 2, _cy, _label, _ls, _ls, 0);
    }
    draw_set_halign(fa_left);
    draw_set_valign(fa_top);
    draw_set_alpha(1);
}

/// (obj_game Draw GUI) MENU / BACK buttons and the MENU panel - touch controls only
function kd_touch_ui_draw()
{
    if (!kd_touch_on() || room == rm_title) return;
    var _teal = make_colour_rgb(78, 214, 200);
    if (global.kd_actmenu)
    {
        draw_set_alpha(0.55);
        draw_set_colour(c_black);
        draw_rectangle(0, 0, 1280, 720, false);
        draw_set_alpha(1);
        var _p = kd_actmenu_rect();
        draw_set_alpha(0.94);
        draw_set_colour(make_colour_rgb(20, 18, 34));
        draw_roundrect_ext(_p[0], _p[1], _p[2], _p[3], 18, 18, false);
        draw_set_alpha(1);
        draw_set_colour(_teal);
        draw_roundrect_ext(_p[0], _p[1], _p[2], _p[3], 18, 18, true);
        draw_set_font(KD_FONT_TEXT);
        draw_set_halign(fa_center);
        draw_set_colour(c_white);
        var _hs = kd_fit_scale("MENU  -  tap an action   (tap outside to close)", 1, _p[2] - _p[0] - 32);
        draw_text_transformed((_p[0] + _p[2]) / 2, _p[1] + 22, "MENU  -  tap an action   (tap outside to close)", _hs, _hs, 0);
        var _items = kd_actmenu_items();
        var _ty = kd_actmenu_btn(12)[1] - 30;
        draw_set_colour(make_colour_rgb(255, 170, 60));
        draw_text_transformed((_p[0] + _p[2]) / 2, _ty, "TEST  (the PC test keys)", 0.85, 0.85, 0);
        draw_set_halign(fa_left);
        for (var i = 0; i < array_length(_items); i++)
        {
            var _it = _items[i];
            kd_touch_pill(kd_actmenu_btn(i), _it[0], _it[2], _it[3] ? make_colour_rgb(255, 170, 60) : _teal, 1);
        }
        return;
    }
    if (kd_touch_panel_open()) { kd_touch_pill(kd_back_btn_rect(), "< BACK", "", make_colour_rgb(255, 120, 140), 1); return; }
    if (!global.ui_block) kd_touch_pill(kd_menu_btn_rect(), "MENU", "", _teal, 0.95);
}

/// hints that name a PC key ("Press F1 ...") say where that key is on a phone instead (touch controls on)
function kd_keys_txt(_s)
{
    if (!kd_touch_on()) return _s;
    static _map = [
        ["Press F1", "Tap MENU > TUTORIAL"], ["Press T to chat", "Tap MENU > CHAT"], ["Press M", "Tap MENU > MAP"],
        ["Press I", "Tap MENU > BAG"], ["press F", "tap MENU > SHIELD"], ["Press F", "Tap MENU > SHIELD"],
        ["press G", "tap G"], ["Press G", "Tap G"], ["Press E", "Tap E"], ["E to interact", "E to interact"],
        ["Press C, aim at one", "Pick the hook gun (MENU > WEAPONS), aim at one"], ["Press K", "Tap MENU > SKILLS"],
        ["Press H", "Tap MENU > HEAL"], ["Press Q", "Tap MENU > HOLSTER"], ["Press TAB", "Tap MENU > WEAPONS"]
    ];
    for (var _i = 0; _i < array_length(_map); _i++) _s = string_replace_all(_s, _map[_i][0], _map[_i][1]);
    return _s;
}


/// is GUI point (_x, _y) on one of the round touch buttons (fire, dash, use, grenade, swap, emote)?
function kd_touch_on_button(_x, _y)
{
    var _b = kd_touch_buttons(), _k = variable_struct_get_names(_b);
    for (var i = 0; i < array_length(_k); i++)
    {
        var _c = variable_struct_get(_b, _k[i]);
        if (is_array(_c) && point_distance(_x, _y, _c[0], _c[1]) < _c[2]) return true;
    }
    return false;
}

#macro KD_AUTO_AIM_RANGE 460        // how far (px) touch auto-aim looks for enemies

/// touch controls: the direction from player _p's gun to the nearest live enemy it can see (enemies behind a wall
/// only count when nothing is in sight), or undefined when there is none in range. Worked out once per step.
function kd_auto_aim_dir(_p)
{
    static _cache_t = -1, _cache_d = undefined;
    static _wl = ds_list_create();
    if (!instance_exists(_p)) return undefined;
    var _now = get_timer() div 8000;               // (several things ask every step: gun, grenade, hook - work it out once)
    if (_now == _cache_t) return _cache_d;
    _cache_t = _now;
    var _sx = _p.x, _sy = _p.y - 12;
    var _best = noone, _bd = 1000000000;
    var _cands = [];
    with (obj_enemy)      if (hp > 0) array_push(_cands, id);
    with (obj_robot_boss) if (hp > 0) array_push(_cands, id);
    with (obj_boss_head)  if (!held) array_push(_cands, id);
    for (var _i = 0; _i < array_length(_cands); _i++)
    {
        var _e = _cands[_i];
        var _ey = (_e.bbox_top + _e.bbox_bottom) / 2;
        var _d = point_distance(_sx, _sy, _e.x, _ey);
        if (_d > KD_AUTO_AIM_RANGE) continue;
        // out of sight (a wall in the way - one-way platforms don't count, bullets pass them): no auto-aim at it
        ds_list_clear(_wl);
        var _nw = collision_line_list(_sx, _sy, _e.x, _ey, obj_solid, false, true, _wl, false), _blocked = false;
        for (var _w = 0; _w < _nw; _w++) if (_wl[| _w].object_index != obj_oneway) { _blocked = true; break; }
        if (_blocked) continue;
        if (_d < _bd) { _bd = _d; _best = _e; }
    }
    _cache_d = (_best == noone) ? undefined : point_direction(_sx, _sy, _best.x, (_best.bbox_top + _best.bbox_bottom) / 2);
    return _cache_d;
}

/// the mouse in the WORLD. Web build: from the GUI position (kd_gui_mx: the 16:9 box with bars) through the
/// camera - GameMaker's own mouse_x doesn't know about the bars. Elsewhere: mouse_x / mouse_y.
function kd_mouse_wx()
{
    if (os_browser == browser_not_a_browser) return mouse_x;
    var _c = view_camera[0];
    return camera_get_view_x(_c) + kd_gui_mx(0) / 1280 * camera_get_view_width(_c);
}
function kd_mouse_wy()
{
    if (os_browser == browser_not_a_browser) return mouse_y;
    var _c = view_camera[0];
    return camera_get_view_y(_c) + kd_gui_my(0) / 720 * camera_get_view_height(_c);
}
