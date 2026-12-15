/// KD camera: zoomed-in smooth follow, screen shake + camera kick, and the KD Lobby intro.
/// obj_game: Room Start -> kd_camera_room_start()   Step -> kd_intro_step()   End Step -> kd_camera_step(false)
///           Draw -> kd_intro_draw_world()          Draw GUI -> kd_intro_draw_gui()
/// Anything can shake the screen with kd_shake(amount) and push the camera with kd_cam_kick(direction, pixels).

#macro KD_SCREEN_W      1920   // the game's viewport (room views use the same size); the GUI stays 1280 x 720
#macro KD_SCREEN_H      1080
#macro KD_CAM_SCALE     4      // screen pixels per world pixel: 4 = a wide 480 x 270 view (6 = the old close 320 x 180)
#macro KD_CAM_LERP      0.07   // how fast the camera catches up (1 = locked to the player; lower = more delay)
#macro KD_CAM_LOOK      22     // look ahead in the direction you face (world pixels)
#macro KD_CAM_HUD_ROOM  0      // GUI px the camera may show below the room (0 = none: the view stops at the floor)
#macro KD_SHAKE_POWER   1      // 0 = no screen shake, 1 = normal, 2 = strong
#macro KD_INTRO_LENGTH  250    // KD Lobby intro length in steps (about 4 s)
#macro KD_INTRO_BAR     84     // letterbox bar height (GUI pixels)

global.kd_cam_cx        = 0;
global.kd_cam_cy        = 0;
global.kd_cam_w         = 256;
global.kd_cam_h         = 144;
global.kd_cam_full_w    = 320;
global.kd_cam_full_h    = 180;
global.kd_kick_x        = 0;
global.kd_kick_y        = 0;
global.kd_shake_t       = 0;
global.kd_intro_t       = -1;      // -1 = no intro playing
global.kd_intro_pending = false;   // set by the title screen: play the intro when the KD Lobby starts
global.kd_intro_hide    = false;   // the player is hidden until the beam drops them in
global.kd_intro_landed  = false;
global.kd_intro_y       = 0;       // where the player lands
global.kd_intro_wait    = false;   // the character creator is open: the intro waits

/// how close the camera is in each room (bigger = closer). Whole numbers keep the pixel art crisp.
function kd_cam_scale()
{
    switch (room)
    {
        case rm_dungeon:   return 4;     // see the whole arena
        case rm_lobby:     return 4;
        case rm_pond:      return 4;
        case rm_busstop:   return 4;
        case rm_showcase:  return 4;
    }
    return KD_CAM_SCALE;
}

function kd_ease(_v) { return _v * _v * (3 - 2 * _v); }

/// shake the screen (bigger = stronger; it fades by itself)
function kd_shake(_amount)
{
    global.kd_shake = max(global.kd_shake, _amount * KD_SHAKE_POWER);
}

/// push the camera a few pixels in a direction (it springs back)
function kd_cam_kick(_dir, _amount)
{
    global.kd_kick_x += lengthdir_x(_amount * KD_SHAKE_POWER, _dir);
    global.kd_kick_y += lengthdir_y(_amount * KD_SHAKE_POWER, _dir);
}

/// Room Start: the closer camera size, and the intro when you come from the title screen
function kd_camera_room_start()
{
    global.kd_intro_t    = -1;
    global.kd_intro_hide = false;
    if (room == rm_title) return;
    global.kd_casings = [];                       // bullet casings belong to the room they fell in
    global.kd_robot_spawned = false;              // the lobby test robot drops in again on the next visit
    global.kd_rbe_lobby_done = false;             // ...and so do the flying robot minions (scr_kd_robot_enemy)
    // floor glow + glowing motes (obj_ambience) removed from the KD Lobby
    // a whole pixel scale on the KD_SCREEN_W x KD_SCREEN_H viewport so pixel art stays crisp; never a view bigger than the room
    var _s = max(kd_cam_scale(), ceil(KD_SCREEN_W / room_width - 0.000001), ceil(KD_SCREEN_H / room_height - 0.000001));
    global.kd_cam_full_w = round(KD_SCREEN_W / _s);
    global.kd_cam_full_h = round(KD_SCREEN_H / _s);
    global.kd_cam_w = round(KD_SCREEN_W / _s);
    global.kd_cam_h = round(KD_SCREEN_H / _s);
    var _cam = view_camera[0];
    camera_set_view_target(_cam, noone);          // kd_camera_step moves the camera itself
    camera_set_view_size(_cam, global.kd_cam_w, global.kd_cam_h);
    view_set_xport(0, 0);
    view_set_yport(0, 0);
    if (room == rm_lobby && global.kd_intro_pending && instance_exists(obj_player))
    {
        global.kd_intro_pending = false;
        global.kd_intro_t       = 0;
        global.kd_intro_hide    = true;
        global.kd_intro_landed  = false;
        global.kd_intro_wait    = true;
        with (obj_game) kd_cz_open("start");     // make your builder first (scr_kd_ui)
        with (obj_player)
        {
            global.kd_intro_y = y;
            y  -= 70;
            vsp = 0;
        }
    }
    kd_camera_step(true);
}

/// End Step: follow the player smoothly, add shake + kick, and the intro push-in
function kd_camera_step(_snap)
{
    if (room == rm_title) return;
    var _cam = view_camera[0];
    var _w = global.kd_cam_w;
    var _h = global.kd_cam_h;
    var _p = instance_find(obj_player, 0);
    if (_p != noone)
    {
        var _tx = _p.x + _p.facing * KD_CAM_LOOK;
        var _ty = _p.y - 20;
        if (global.kd_intro_hide) _ty = global.kd_intro_y - 20;
        if (_snap) { global.kd_cam_cx = _tx; global.kd_cam_cy = _ty; }
        else
        {
            global.kd_cam_cx = lerp(global.kd_cam_cx, _tx, KD_CAM_LERP);
            global.kd_cam_cy = lerp(global.kd_cam_cy, _ty, KD_CAM_LERP * 0.7);
        }
    }
    else if (_snap) { global.kd_cam_cx = room_width / 2; global.kd_cam_cy = room_height / 2; }
    // the camera may go a little past the bottom of the room (KD_CAM_HUD_ROOM, in GUI px) so the player stays
    // near the middle of the screen instead of sinking behind the weapon hotbar at the bottom
    var _hud = KD_CAM_HUD_ROOM / 720 * _h;
    global.kd_cam_cx = clamp(global.kd_cam_cx, _w / 2, max(_w / 2, room_width - _w / 2));
    global.kd_cam_cy = clamp(global.kd_cam_cy, _h / 2, max(_h / 2, room_height - _h / 2 + _hud));

    // shake + kick (world pixels)
    global.kd_shake_t += 1;
    var _ox = 0;
    var _oy = 0;
    if (_snap) { global.kd_kick_x = 0; global.kd_kick_y = 0; global.kd_shake = 0; }
    else
    {
        var _amp = global.kd_shake * _w / 1280 * 2.5;
        _ox = global.kd_kick_x + _amp * (0.6 * sin(global.kd_shake_t * 1.7) + random_range(-0.4, 0.4));
        _oy = global.kd_kick_y + _amp * (0.6 * cos(global.kd_shake_t * 2.3) + random_range(-0.4, 0.4));
    }
    global.kd_shake  = max(0, global.kd_shake * 0.88 - 0.12);
    global.kd_kick_x *= 0.78;
    global.kd_kick_y *= 0.78;
    var _x = clamp(global.kd_cam_cx - _w / 2 + _ox, 0, max(0, room_width - _w));
    var _y = clamp(global.kd_cam_cy - _h / 2 + _oy, 0, max(0, room_height - _h) + _hud);

    // KD Lobby intro: start wide on the whole room, then push in to the player.
    // While the letterbox bars are up the camera may dip below the floor (the bottom bar covers it).
    if (global.kd_intro_t >= 0)
    {
        var _k  = kd_ease(clamp((global.kd_intro_t - 10) / 150, 0, 1));
        var _vw = lerp(global.kd_cam_full_w, _w, _k);
        var _vh = _vw * _h / _w;
        var _below = KD_INTRO_BAR / 720 * _vh * kd_intro_bar_k();
        var _py = global.kd_intro_y - 20;
        if (_p != noone && !global.kd_intro_hide) _py = _p.y - 20;
        _x = clamp(lerp(room_width / 2, _x + _w / 2, _k) - _vw / 2, 0, max(0, room_width - _vw));
        _y = clamp(lerp(room_height / 2, _py, _k) - _vh / 2, 0, max(0, room_height - _vh) + _below);
        _w = _vw;
        _h = _vh;
    }
    var _s = KD_SCREEN_W / _w;                 // land on whole screen pixels
    camera_set_view_size(_cam, _w, _h);
    camera_set_view_pos(_cam, round(_x * _s) / _s, round(_y * _s) / _s);
}

// ---------------- KD Lobby intro ----------------
function kd_intro_active() { return global.kd_intro_t >= 0; }
/// the player can't move until the bars start to slide out
function kd_intro_blocks() { return global.kd_intro_t >= 0 && global.kd_intro_t < KD_INTRO_LENGTH - 40; }
/// 0..1: how far the letterbox bars are in
function kd_intro_bar_k()
{
    var _t = global.kd_intro_t;
    return min(kd_ease(clamp(_t / 30, 0, 1)), kd_ease(clamp((KD_INTRO_LENGTH - _t) / 40, 0, 1)));
}

/// obj_game Step (first thing): timing, sounds, the drop and the landing; any key or click skips
function kd_intro_step()
{
    if (global.kd_intro_t < 0 || global.kd_intro_wait) return;
    global.kd_intro_t += 1;
    var _t = global.kd_intro_t;
    if (_t > 15 && _t < KD_INTRO_LENGTH - 40 && (kd_key_pressed(vk_anykey) || mouse_check_button_pressed(mb_left)))
    {
        global.kd_intro_t = KD_INTRO_LENGTH - 40;
        if (global.kd_intro_hide)
        {
            global.kd_intro_hide = false;
            with (obj_player) { y = global.kd_intro_y; vsp = 0; }
        }
        global.kd_intro_landed = true;
        io_clear();                              // the skip press does nothing else
        return;
    }
    if (_t == 40) kd_sfx_p(snd_dash, 0.5, 0.05, 0.8);               // the beam powers up
    if (_t == 80 && global.kd_intro_hide)                             // drop in
    {
        global.kd_intro_hide = false;
        with (obj_player) vsp = 1;
    }
    if (!global.kd_intro_hide && !global.kd_intro_landed)
    {
        with (obj_player)
        {
            if (on_ground && y >= global.kd_intro_y - 1)
            {
                global.kd_intro_landed = true;
                kd_shake(10);
                global.kd_flash = max(global.kd_flash, 0.25);
                kd_vfx_impact(x, y, 90, false, kd_pal().wall, 90, y, 1.2);
                kd_trail_puff(x - 5, y, 1, 1.3, depth + 1);
                kd_trail_puff(x + 5, y, -1, 1.3, depth + 1);
                kd_sfx_p(snd_land, 0.6, 0.05, 1);
            }
        }
    }
    if (_t == 110) kd_sfx(snd_confirm);
    if (_t >= KD_INTRO_LENGTH) global.kd_intro_t = -1;
}

/// obj_game Draw: the green beam the player drops in through
function kd_intro_draw_world()
{
    var _t = global.kd_intro_t;
    if (_t < 30 || _t > 120 || !instance_exists(obj_player)) return;
    var _k = (_t < 80) ? (_t - 30) / 50 : 1 - (_t - 80) / 40;
    var _x = obj_player.x;
    var _y = global.kd_intro_y;
    var _w = 3 + 9 * _k;
    var _green = make_colour_rgb(64, 226, 110);
    gpu_set_blendmode(bm_add);
    draw_set_alpha(0.55 * _k);
    draw_set_colour(_green);
    draw_rectangle(_x - _w, 0, _x + _w, _y, false);
    draw_set_alpha(0.9 * _k);
    draw_set_colour(c_white);
    draw_rectangle(_x - _w * 0.3, 0, _x + _w * 0.3, _y, false);
    gpu_set_blendmode(bm_normal);
    draw_set_alpha(1);
    draw_set_colour(c_white);
}

/// obj_game Draw GUI: fade from black, letterbox bars, title card, skip hint
function kd_intro_draw_gui()
{
    var _t = global.kd_intro_t;
    var _L = KD_INTRO_LENGTH;
    var _bar = KD_INTRO_BAR * kd_intro_bar_k();
    var _green = make_colour_rgb(64, 226, 110);
    if (_t < 40)
    {
        draw_set_alpha(1 - _t / 40);
        draw_set_colour(c_black);
        draw_rectangle(0, 0, 1280, 720, false);
    }
    draw_set_alpha(1);
    draw_set_colour(c_black);
    draw_rectangle(0, 0, 1280, _bar, false);
    draw_rectangle(0, 720 - _bar, 1280, 720, false);
    if (_t >= 110 && _t < _L - 30)
    {
        // top of the screen under the bar (the player lands at the bottom), typed in letter by letter
        var _k = clamp((_t - 110) / 30, 0, 1);
        var _a = min(_k, clamp((_L - 30 - _t) / 20, 0, 1));
        var _title = "KD LOBBY";
        var _shown = string_copy(_title, 1, ceil(string_length(_title) * _k));
        draw_set_alpha(_a * 0.6);
        draw_set_colour(c_black);
        draw_roundrect_ext(340, 108, 940, 222, 14, 14, false);
        draw_set_alpha(_a);
        draw_set_halign(fa_center);
        draw_set_valign(fa_top);
        draw_set_colour(c_black);
        kd_title_text(643, 123, _shown, 2.6, 2.6, 0);
        draw_set_colour(_green);
        kd_title_text(640, 120, _shown, 2.6, 2.6, 0);
        var _lw = 230 * kd_ease(_k);
        draw_line_width(640 - _lw, 182, 640 + _lw, 182, 3);
        draw_set_colour(c_black);
        draw_text_transformed(642, 194, "KRACKEDDEVS HQ  |  LEVEL 3", 1, 1, 0);
        draw_set_colour(c_white);
        draw_text_transformed(640, 192, "KRACKEDDEVS HQ  |  LEVEL 3", 1, 1, 0);
        draw_set_halign(fa_left);
    }
    if (_t > 15 && _t < _L - 40 && _bar > 60)
    {
        draw_set_alpha(0.65);
        draw_set_colour(make_colour_rgb(160, 168, 180));
        draw_set_halign(fa_right);
        draw_set_valign(fa_middle);
        draw_text_transformed(1256, 720 - _bar / 2, "any key to skip", 0.8, 0.8, 0);
        draw_set_halign(fa_left);
        draw_set_valign(fa_top);
    }
    draw_set_alpha(1);
    draw_set_colour(c_white);
}
