/// HEAD IMAGE: the player picks a picture (character creator -> HEAD IMAGE, web only). It's shrunk to a small
/// PNG (kd_img.js), saved, shown above your head, and sent to the other players online ({t:"im"}, scr_kd_net).
global.kd_img_url    = "";      // my picture (a data URL, "" = none)
global.kd_img_loaded = false;   // read from the save yet?
global.kd_img_send_t = 0;       // steps until I send my picture again (online)
global.kd_img_cache  = -1;      // ds_map: data URL -> sprite

function kd_img_web() { return os_browser != browser_not_a_browser; }

/// the sprite for a picture (made once, then reused); -1 if none
function kd_img_sprite(_url)
{
    if (_url == "" || string_copy(_url, 1, 11) != "data:image/") return -1;
    if (global.kd_img_cache == -1) global.kd_img_cache = ds_map_create();
    if (ds_map_exists(global.kd_img_cache, _url)) return global.kd_img_cache[? _url];
    if (ds_map_size(global.kd_img_cache) > 24)                 // (lots of players came and went: start over)
    {
        var _k = ds_map_find_first(global.kd_img_cache);
        while (!is_undefined(_k)) { var _s0 = global.kd_img_cache[? _k]; if (_s0 >= 0 && sprite_exists(_s0)) sprite_delete(_s0); _k = ds_map_find_next(global.kd_img_cache, _k); }
        ds_map_clear(global.kd_img_cache);
    }
    var _s = sprite_add(_url, 1, false, false, 0, 0);
    global.kd_img_cache[? _url] = _s;
    return _s;
}

function kd_img_save()
{
    ini_open(KD_GEAR_FILE);
    ini_write_string("player", "img", global.kd_img_url);
    ini_close();
    global.kd_img_send_t = 0;                                   // tell the others straight away
}

/// CREATOR button: open the phone's / browser's picture picker
function kd_img_choose() { if (kd_img_web()) kd_img_pick(); }
function kd_img_clear() { global.kd_img_url = ""; kd_img_save(); }

/// obj_game Step: load the saved picture, pick up a newly chosen one, send mine to the others now and then
function kd_img_step()
{
    if (!global.kd_img_loaded)
    {
        global.kd_img_loaded = true;
        ini_open(KD_GEAR_FILE);
        global.kd_img_url = ini_read_string("player", "img", "");
        ini_close();
    }
    global.kd_img_url = "";                                     // (the HEAD IMAGE feature was removed: only photos in chat show over heads)
    kd_vc_step();                                               // photo in chat + voice chat (below)
}

/// (Draw GUI) a picture floating above a head at room position _wx, _wy (the feet)
function kd_img_head(_wx, _wy, _url) { kd_img_draw(_wx, _wy, _url, 56, 1); }
/// a picture _size GUI px big in a dark bubble above a head
function kd_img_draw(_wx, _wy, _url, _size, _alpha, _cap = "", _acc = make_colour_rgb(90, 236, 160))
{
    var _spr = kd_img_sprite(_url);
    if (_spr < 0 || !sprite_exists(_spr)) return;
    var _w = sprite_get_width(_spr), _h = sprite_get_height(_spr);
    if (max(_w, _h) < 2) return;                                // (still loading)
    var _cam = view_camera[0];
    var _s   = 1280 / camera_get_view_width(_cam);
    var _gx  = (_wx - camera_get_view_x(_cam)) * _s;
    var _gy  = (_wy - 46 - camera_get_view_y(_cam)) * _s + sin(current_time / 320) * 2;
    if (_gx < -200 || _gx > 1480 || _gy < -20 || _gy > 900) return;
    var _sc = _size / max(_w, _h), _dw = round(_w * _sc), _dh = round(_h * _sc);
    var _x1 = round(_gx - _dw / 2), _y1 = round(_gy - _dh - 12), _x2 = _x1 + _dw, _y2 = _y1 + _dh;
    var _p = 5;                                                 // frame padding
    var _dark = make_colour_rgb(12, 16, 24);
    // soft glow in the accent colour, a drop shadow, then the dark card
    gpu_set_blendmode(bm_add);
    draw_set_colour(_acc);
    draw_set_alpha(0.10 * _alpha); draw_roundrect_ext(_x1 - _p - 6, _y1 - _p - 6, _x2 + _p + 6, _y2 + _p + 6, 16, 16, false);
    draw_set_alpha(0.12 * _alpha); draw_roundrect_ext(_x1 - _p - 3, _y1 - _p - 3, _x2 + _p + 3, _y2 + _p + 3, 12, 12, false);
    gpu_set_blendmode(bm_normal);
    draw_set_colour(c_black);
    draw_set_alpha(0.45 * _alpha); draw_roundrect_ext(_x1 - _p + 3, _y1 - _p + 4, _x2 + _p + 3, _y2 + _p + 4, 10, 10, false);
    draw_set_alpha(0.96 * _alpha);
    draw_set_colour(_dark);
    draw_roundrect_ext(_x1 - _p, _y1 - _p, _x2 + _p, _y2 + _p, 10, 10, false);
    // the speech tail pointing down at the character
    draw_triangle(_gx - 7, _y2 + _p - 1, _gx + 7, _y2 + _p - 1, _gx, _y2 + _p + 8, false);
    draw_set_alpha(_alpha);
    draw_set_colour(_acc);
    draw_line_width(_gx - 7, _y2 + _p, _gx, _y2 + _p + 8, 2); draw_line_width(_gx + 7, _y2 + _p, _gx, _y2 + _p + 8, 2);
    // 2 px accent frame (with a gap where the tail is) + a lighter inner line round the picture
    draw_roundrect_ext(_x1 - _p, _y1 - _p, _x2 + _p, _y2 + _p, 10, 10, true);
    draw_roundrect_ext(_x1 - _p + 1, _y1 - _p + 1, _x2 + _p - 1, _y2 + _p - 1, 9, 9, true);
    draw_set_colour(_dark); draw_rectangle(_gx - 6, _y2 + _p - 1, _gx + 6, _y2 + _p, false);
    // the picture, smooth (not blocky)
    var _tf = gpu_get_texfilter();
    gpu_set_texfilter(true);
    draw_sprite_ext(_spr, 0, _x1, _y1, _sc, _sc, 0, c_white, _alpha);
    gpu_set_texfilter(_tf);
    draw_set_colour(merge_colour(_acc, c_black, 0.55));
    draw_rectangle(_x1 - 1, _y1 - 1, _x2, _y2, true);
    // white corner brackets
    draw_set_colour(c_white);
    var _b = 6, _cx1 = _x1 - _p - 2, _cy1 = _y1 - _p - 2, _cx2 = _x2 + _p + 1, _cy2 = _y2 + _p + 1;
    draw_rectangle(_cx1, _cy1, _cx1 + _b, _cy1 + 1, false); draw_rectangle(_cx1, _cy1, _cx1 + 1, _cy1 + _b, false);
    draw_rectangle(_cx2 - _b, _cy1, _cx2, _cy1 + 1, false); draw_rectangle(_cx2 - 1, _cy1, _cx2, _cy1 + _b, false);
    draw_rectangle(_cx1, _cy2 - 1, _cx1 + _b, _cy2, false); draw_rectangle(_cx1, _cy2 - _b, _cx1 + 1, _cy2, false);
    draw_rectangle(_cx2 - _b, _cy2 - 1, _cx2, _cy2, false); draw_rectangle(_cx2 - 1, _cy2 - _b, _cx2, _cy2, false);
    // the caption the player typed, on a pill above the picture
    if (_cap != "")
    {
        draw_set_font(KD_FONT_TEXT);
        var _ts = kd_fit_scale(_cap, kd_ts(0.62), 260);
        var _tw = string_width(_cap) * _ts, _th = string_height("A") * _ts;
        var _ty2 = _y1 - _p - 6, _ty1 = _ty2 - _th - 8;
        draw_set_alpha(0.92 * _alpha); draw_set_colour(_dark);
        draw_roundrect_ext(_gx - _tw / 2 - 8, _ty1, _gx + _tw / 2 + 8, _ty2, 8, 8, false);
        draw_set_alpha(_alpha); draw_set_colour(_acc);
        draw_roundrect_ext(_gx - _tw / 2 - 8, _ty1, _gx + _tw / 2 + 8, _ty2, 8, 8, true);
        draw_set_halign(fa_center); draw_set_valign(fa_middle);
        draw_set_colour(c_black); draw_text_transformed(_gx + 1, (_ty1 + _ty2) / 2 + 1, _cap, _ts, _ts, 0);
        draw_set_colour(c_white); draw_text_transformed(_gx, (_ty1 + _ty2) / 2, _cap, _ts, _ts, 0);
        draw_set_halign(fa_left); draw_set_valign(fa_top);
    }
    draw_set_alpha(1);
    draw_set_colour(c_white);
}



// =====================================================================================================
// PHOTO IN CHAT + VOICE CHAT (online, web). Three small buttons next to the chat box:
//   PHOTO  - pick a picture: it's posted in the chat and floats above your character for 8 s (everyone sees it)
//   MIC    - voice chat on / off (the browser asks for the microphone the first time). Only sends while you talk.
//   SOUND  - hear the others' voices or mute them
// Messages: {t:"ph", u} (the photo), {t:"vc", d} (~200 ms of voice). Players in the same room hear each other.
// =====================================================================================================
#macro KD_PHOTO_TIME 480
global.kd_photo_url = "";
global.kd_photo_t   = 0;
global.kd_photo_pend = "";  // a photo picked, waiting for its caption (the chat box is open for it)
global.kd_photo_cap  = "";  // the caption typed for it
global.kd_photo_capt = "";  // the caption over my head now
global.kd_vc_on     = false;   // my mic
global.kd_vc_mute   = false;   // the others' voices muted
global.kd_vc_talk_t = 0;       // I'm talking (the icon over my head)
global.kd_vc_was    = 0;       // mic state last step (to say when it's blocked)

/// the three buttons (GUI): [photo, mic, sound]
function kd_vc_btns()
{
    // [photo, mic, sound, head image]
    if (kd_touch_on()) return [[412, 16, 468, 72], [476, 16, 532, 72], [540, 16, 596, 72], [604, 16, 660, 72]];   // phones: big, top centre-left (right of the player card, clear of the touch buttons + gear)
    return [[464, 672, 496, 704], [500, 672, 532, 704], [536, 672, 568, 704], [428, 672, 460, 704]];
}
/// the little "remove" x on the HEAD button's corner (only while you have a head image)
function kd_vc_head_x()
{
    var _r = kd_vc_btns()[3], _s = kd_touch_on() ? 22 : 13;
    return [_r[2] - _s + 4, _r[1] - 4, _r[2] + 4, _r[1] + _s - 4];
}
function kd_vc_shown() { return kd_img_web() && variable_global_exists("kd_net") && global.kd_net.on && kd_net_wanted(); }

/// obj_game Step (through kd_img_step): photos picked, my voice sent
function kd_vc_step()
{
    if (global.kd_photo_t > 0) global.kd_photo_t -= 1;
    if (global.kd_vc_talk_t > 0) global.kd_vc_talk_t -= 1;
    if (!kd_img_web()) return;
    if (kd_photo_ready())
    {
        var _u = kd_photo_get();
        if (string_copy(_u, 1, 11) == "data:image/" && string_length(_u) < 60000)
        {
            // first ask for a caption: the chat box opens, ENTER sends (empty / ESC = no caption)
            global.kd_photo_pend = _u;
            global.kd_photo_cap  = "";
            with (obj_game) { chat_typing = true; chat_text = ""; keyboard_string = ""; }
            kd_chat_add("", "Type a caption for your photo, then ENTER (leave it empty for none)", make_colour_rgb(90, 236, 160));
        }
    }
    if (global.kd_photo_pend != "" && !(instance_exists(obj_game) && obj_game.chat_typing))
    {
        var _pu = global.kd_photo_pend, _pc = global.kd_photo_cap;
        global.kd_photo_pend = "";
        global.kd_photo_url  = _pu;
        global.kd_photo_capt = _pc;
        global.kd_photo_t    = KD_PHOTO_TIME;
        kd_chat_add(global.kd_name, "[photo] " + _pc, c_white);
        if (kd_net_wanted()) kd_net_send_big("ph", _pu, _pc);
        kd_sfx(snd_chat_send, 0.03);
    }
    var _st = kd_voice_state();
    if (global.kd_vc_on)
    {
        if (_st == -1 && global.kd_vc_was != -1)
        {
            global.kd_vc_on = false;
            kd_chat_add("", "Microphone blocked - allow it in the browser to use voice chat", make_colour_rgb(255, 120, 110));
        }
        else if (!kd_vc_shown()) { global.kd_vc_on = false; kd_voice_stop(); }
        else
        {
            repeat (3)
            {
                var _d = kd_voice_take();
                if (_d == "") break;
                kd_net_send({ t : "vc", r : kd_net_room(), d : _d });
                global.kd_vc_talk_t = 20;
            }
            // live captions: what I said, as text (speech bubble over my head + chat, sent like a chat message)
            var _said = kd_stt_take();
            if (_said != "")
            {
                with (obj_player) { bubble_text = _said; bubble_timer = global.kd_bubble_time * 60; }
                kd_chat_add(global.kd_name, "(voice) " + _said, c_white);
                if (kd_net_wanted()) kd_net_send({ t : "ch", r : kd_net_room(), m : _said, n : global.kd_name, v : 1 });
            }
        }
    }
    global.kd_vc_was = _st;
}

/// obj_game Step: the buttons (true = the click was used)
function kd_vc_gui_step(_mx, _my, _click)
{
    if (!_click || !kd_vc_shown()) return false;
    var _b = kd_vc_btns();
    if (point_in_rectangle(_mx, _my, _b[0][0], _b[0][1], _b[0][2], _b[0][3])) { kd_photo_pick(); kd_sfx(snd_confirm); return true; }
    var _hx = kd_vc_head_x();
    if (global.kd_img_url != "" && point_in_rectangle(_mx, _my, _hx[0], _hx[1], _hx[2], _hx[3]))
    {
        kd_img_clear();
        if (kd_net_wanted()) kd_net_send({ t : "im", r : kd_net_room(), u : "" });
        kd_chat_add("", "Head image removed", make_colour_rgb(160, 160, 180));
        kd_sfx(snd_ui_close);
        return true;
    }

    if (point_in_rectangle(_mx, _my, _b[1][0], _b[1][1], _b[1][2], _b[1][3]))
    {
        global.kd_vc_on = !global.kd_vc_on;
        if (global.kd_vc_on) { kd_voice_start(); kd_chat_add("", "Voice chat ON - players in this room hear you", make_colour_rgb(90, 236, 160)); }
        else { kd_voice_stop(); kd_chat_add("", "Voice chat off", make_colour_rgb(160, 160, 180)); }
        kd_sfx(snd_confirm);
        return true;
    }
    if (point_in_rectangle(_mx, _my, _b[2][0], _b[2][1], _b[2][2], _b[2][3]))
    {
        global.kd_vc_mute = !global.kd_vc_mute;
        kd_chat_add("", global.kd_vc_mute ? "Other players' voices muted" : "You hear the other players again", make_colour_rgb(160, 160, 180));
        kd_sfx(snd_confirm);
        return true;
    }
    return false;
}

/// obj_game Draw GUI: the buttons (pixel icons) + a label when hovered
function kd_vc_gui_draw(_mx, _my)
{
    if (!kd_vc_shown()) { if (kd_img_web()) kd_photo_zone_set(0, 0, 0, 0); return; }
    var _b = kd_vc_btns();
    kd_photo_zone_set(_b[0][0], _b[0][1], _b[0][2], _b[0][3]);     // (phones: the browser opens the picker straight from the tap)
    var _tips = ["SEND PHOTO", global.kd_vc_on ? "MIC ON" : "MIC OFF", global.kd_vc_mute ? "VOICES MUTED" : "VOICES ON", (global.kd_img_url == "") ? "HEAD IMAGE" : "CHANGE HEAD IMAGE"];
    var _green = make_colour_rgb(90, 236, 160), _red = make_colour_rgb(255, 90, 90), _ic = make_colour_rgb(200, 230, 240);
    for (var i = 0; i < 3; i++)
    {
        var _r = _b[i], _hv = point_in_rectangle(_mx, _my, _r[0], _r[1], _r[2], _r[3]);
        var _on = (i == 1) ? global.kd_vc_on : ((i == 2) ? !global.kd_vc_mute : false);
        var _edge = _hv ? KD_INV_GREEN : ((i == 1 && _on) ? _green : KD_INV_LINE);
        kd_inv_cell(_r[0], _r[1], _r[2], _r[3], _edge, (i == 1 && _on) ? _green : _edge, _hv ? 1.1 : 0.6);
        var _cx = (_r[0] + _r[2]) / 2, _cy = (_r[1] + _r[3]) / 2;
        draw_set_colour(_ic);
        switch (i)
        {
            case 0:   // a photo: frame, sun, mountains
                draw_rectangle(_cx - 9, _cy - 7, _cx + 9, _cy + 7, true);
                draw_rectangle(_cx - 8, _cy - 6, _cx + 8, _cy + 6, true);
                draw_set_colour(make_colour_rgb(255, 210, 90)); draw_rectangle(_cx + 3, _cy - 4, _cx + 5, _cy - 2, false);
                draw_set_colour(_green); draw_triangle(_cx - 7, _cy + 5, _cx - 2, _cy - 2, _cx + 3, _cy + 5, false); draw_triangle(_cx, _cy + 5, _cx + 4, _cy + 1, _cx + 7, _cy + 5, false);
                break;
            case 1:   // a microphone (green + level bars when on, red slash when off)
                var _mc = global.kd_vc_on ? _green : _ic;
                draw_set_colour(_mc);
                draw_roundrect_ext(_cx - 3, _cy - 9, _cx + 3, _cy + 2, 6, 6, false);
                draw_line_width(_cx - 6, _cy - 2, _cx - 6, _cy + 2, 2); draw_line_width(_cx + 6, _cy - 2, _cx + 6, _cy + 2, 2);
                draw_line_width(_cx - 6, _cy + 2, _cx - 3, _cy + 5, 2); draw_line_width(_cx + 6, _cy + 2, _cx + 3, _cy + 5, 2); draw_line_width(_cx - 3, _cy + 5, _cx + 3, _cy + 5, 2);
                draw_line_width(_cx, _cy + 6, _cx, _cy + 9, 2); draw_line_width(_cx - 4, _cy + 9, _cx + 4, _cy + 9, 2);
                if (global.kd_vc_on)
                {
                    var _lv = clamp(kd_voice_level() * 4, 0, 1);
                    draw_rectangle(_r[2] - 6, _r[3] - 4 - 20 * _lv, _r[2] - 4, _r[3] - 4, false);
                    if (kd_voice_state() == 1) { draw_set_colour(make_colour_rgb(255, 210, 90)); draw_circle(_r[0] + 6, _r[1] + 6, 2, false); }
                }
                else { draw_set_colour(_red); draw_line_width(_cx - 9, _cy - 9, _cx + 9, _cy + 9, 2); }
                break;
            case 2:   // a speaker with waves (red slash when muted)
                draw_rectangle(_cx - 9, _cy - 3, _cx - 5, _cy + 3, false);
                draw_triangle(_cx - 5, _cy - 3, _cx + 1, _cy - 8, _cx + 1, _cy + 8, false);
                draw_triangle(_cx - 5, _cy - 3, _cx - 5, _cy + 3, _cx + 1, _cy + 8, false);
                if (!global.kd_vc_mute) { draw_set_colour(_green); draw_line_width(_cx + 4, _cy - 3, _cx + 4, _cy + 3, 2); draw_line_width(_cx + 7, _cy - 6, _cx + 7, _cy + 6, 2); }
                else { draw_set_colour(_red); draw_line_width(_cx - 9, _cy - 9, _cx + 9, _cy + 9, 2); }
                break;
            case 3:   // head image: your picture in the button (+ a red x to remove it), or a head with a +
                var _hs = (global.kd_img_url != "") ? kd_img_sprite(global.kd_img_url) : -1;
                if (_hs >= 0 && sprite_exists(_hs) && max(sprite_get_width(_hs), sprite_get_height(_hs)) >= 2)
                {
                    var _in = (_r[2] - _r[0]) - 8, _sc = _in / max(sprite_get_width(_hs), sprite_get_height(_hs));
                    var _tf = gpu_get_texfilter(); gpu_set_texfilter(true);
                    draw_sprite_ext(_hs, 0, _cx - sprite_get_width(_hs) * _sc / 2, _cy - sprite_get_height(_hs) * _sc / 2, _sc, _sc, 0, c_white, 1);
                    gpu_set_texfilter(_tf);
                    var _hx = kd_vc_head_x();
                    draw_set_colour(make_colour_rgb(40, 10, 16)); draw_rectangle(_hx[0], _hx[1], _hx[2], _hx[3], false);
                    draw_set_colour(_red); draw_rectangle(_hx[0], _hx[1], _hx[2], _hx[3], true);
                    var _m = (_hx[2] - _hx[0]) * 0.28;
                    draw_set_colour(c_white);
                    draw_line_width(_hx[0] + _m, _hx[1] + _m, _hx[2] - _m, _hx[3] - _m, 2); draw_line_width(_hx[2] - _m, _hx[1] + _m, _hx[0] + _m, _hx[3] - _m, 2);
                }
                else
                {
                    draw_circle(_cx - 2, _cy - 3, 5, false);                       // head
                    draw_roundrect_ext(_cx - 9, _cy + 3, _cx + 5, _cy + 9, 6, 6, false);   // shoulders
                    draw_set_colour(_green);
                    draw_rectangle(_cx + 5, _cy - 8, _cx + 7, _cy - 2, false); draw_rectangle(_cx + 3, _cy - 6, _cx + 9, _cy - 4, false);   // +
                }
                break;
        }
        if (kd_touch_on())                                              // phones: no hover, so a label under each button
        {
            var _lb = ["PHOTO", "MIC", "SOUND", "HEAD"];
            draw_set_font(KD_FONT_TEXT);
            draw_set_halign(fa_center); draw_set_valign(fa_top);
            var _ls = kd_ts(0.55);
            draw_set_colour(c_black); draw_text_transformed(_cx + 1, _r[3] + 3, _lb[i], _ls, _ls, 0);
            draw_set_colour((i == 1 && global.kd_vc_on) ? _green : c_white); draw_text_transformed(_cx, _r[3] + 2, _lb[i], _ls, _ls, 0);
            draw_set_halign(fa_left);
        }
        else if (_hv)
        {
            draw_set_font(KD_FONT_TEXT);
            draw_set_halign(fa_center); draw_set_valign(fa_bottom);
            var _ts = kd_ts(0.6), _tw = string_width(_tips[i]) * _ts + 12, _ty = _r[1] - 6;
            draw_set_alpha(0.85); draw_set_colour(make_colour_rgb(10, 12, 20));
            draw_rectangle(_cx - _tw / 2, _ty - string_height("A") * _ts - 4, _cx + _tw / 2, _ty + 2, false);
            draw_set_alpha(1); draw_set_colour(c_white);
            draw_text_transformed(_cx, _ty, _tips[i], _ts, _ts, 0);
            draw_set_halign(fa_left); draw_set_valign(fa_top);
        }
    }
    draw_set_colour(c_white);
}
/// above a character (Draw GUI): a sent photo (big, for a few seconds) instead of the head image, + a "talking" icon
function kd_img_avatar(_wx, _wy, _head, _photo, _pt, _talk, _cap = "")
{
    if (_pt > 0 && _photo != "") kd_img_draw(_wx, _wy, _photo, 110, min(1, _pt / 20, (KD_PHOTO_TIME - _pt) / 8 + 0.4), _cap, make_colour_rgb(255, 196, 80));
    if (_talk > 0)
    {
        var _cam = view_camera[0], _s = 1280 / camera_get_view_width(_cam);
        var _gx = (_wx - camera_get_view_x(_cam)) * _s + 26, _gy = (_wy - 30 - camera_get_view_y(_cam)) * _s;
        var _k = 0.5 + 0.5 * sin(current_time / 90);
        draw_set_alpha(0.8); draw_set_colour(make_colour_rgb(10, 12, 20)); draw_circle(_gx, _gy, 11, false);
        draw_set_alpha(1); draw_set_colour(make_colour_rgb(90, 236, 160));
        draw_rectangle(_gx - 6, _gy - 2, _gx - 3, _gy + 2, false);
        draw_triangle(_gx - 3, _gy - 2, _gx + 1, _gy - 6, _gx + 1, _gy + 6, false); draw_triangle(_gx - 3, _gy - 2, _gx - 3, _gy + 2, _gx + 1, _gy + 6, false);
        draw_line_width(_gx + 4, _gy - 2 - _k * 2, _gx + 4, _gy + 2 + _k * 2, 2);
        draw_set_colour(c_white);
    }
}

/// TYPING on phones: on the web, the game's own chat bar (kd_txt_open in kd_img.js: sits above the keyboard, SEND / X,
/// quick-message chips) instead of the browser's plain pop-up. Returns a request id like get_string_async does;
/// obj_game Step turns the bar's answer into txt_done / txt_val, the same as the Async Dialog event.
#macro KD_TXT_REQ 900001
function kd_txt_ask(_title, _text, _max, _chips)
{
    if (kd_img_web()) { kd_txt_open(_title, _text, _max, _chips); return KD_TXT_REQ; }
    return get_string_async(_title + ":", _text);
}
