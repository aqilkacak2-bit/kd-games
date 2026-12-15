/// scr_kd_emote - facial expression EMOTES for the player
///
///   hold Z      an emote wheel opens round your character; point the mouse at an emote
///   let go of Z it plays: your face changes (eyes / mouth / blush / tears / red face) and a speech
///               bubble with the expression pops up over your head for a few seconds
///
/// Emotes: happy, love, laugh, sad, angry, surprised.
///
/// THE ART IS IN SPRITES - edit them in GameMaker's sprite editor (one frame per emote, in kd_emote_list order:
/// frame 0 happy, 1 love, 2 laugh, 3 sad, 4 angry, 5 surprised):
///   spr_emote_icon       20 x 20   the big face in the bubble and on the wheel
///   spr_emote_face       32 x 32   eye / mouth pixels drawn ON the character's face. Same grid as spr_cz_face_0..5
///                                  (the face looks RIGHT; the eye is at 16, 11, the mouth near 19, 15)
///   spr_emote_face_skin  32 x 32   the BLANK FACE: its WHITE pixels are painted in the character's skin tone first,
///                                  wiping the normal eyes / mouth / glasses / beard (inside the head outline, for
///                                  all 6 face styles), so the emote is drawn on a clean face. Any skin tone works.
/// To add an emote: add a frame to all 3 sprites and a line to kd_emote_list().
/// obj_player: Create -> emote vars   Step -> kd_emote_step()   Draw -> kd_emote_face_draw() + kd_emote_bubble_draw()
/// obj_game Draw GUI -> kd_emote_wheel_draw()   obj_gun: no shooting while the wheel is open.

#macro KD_EMOTE_TIME   150     // steps an emote lasts (2.5 s)
#macro KD_EMOTE_KEY    ord("Z")
#macro KD_EMOTE_WHEEL_R 74     // wheel radius (GUI pixels)

function kd_emote_list()
{
    static l = [
        { key : "happy",     name : "Happy",     col : make_colour_rgb(255, 214, 70)  },
        { key : "love",      name : "Love",      col : make_colour_rgb(255, 110, 170) },
        { key : "laugh",     name : "Laugh",     col : make_colour_rgb(255, 170, 60)  },
        { key : "sad",       name : "Sad",       col : make_colour_rgb(110, 170, 255) },
        { key : "angry",     name : "Angry",     col : make_colour_rgb(255, 80, 70)   },
        { key : "surprised", name : "Surprised", col : make_colour_rgb(170, 240, 255) }
    ];
    return l;
}

/// is the player's emote wheel open? (the gun does not fire then)
function kd_emote_wheel_open()
{
    if (!instance_exists(obj_player)) return false;
    var _p = instance_find(obj_player, 0);
    return variable_instance_exists(_p, "emote_wheel") && _p.emote_wheel;
}

/// play emote _key on instance _i
function kd_emote_play(_i, _key)
{
    with (_i)
    {
        emote   = _key;
        emote_t = KD_EMOTE_TIME;
    }
    switch (_key)
    {
        case "happy":     kd_sfx_p(snd_confirm, 1.3, 0.05, 0.6); break;
        case "love":      kd_sfx_p(snd_pickup, 1.4, 0.05, 0.6);  break;
        case "laugh":     kd_sfx_p(snd_confirm, 1.6, 0.05, 0.6); break;
        case "sad":       kd_sfx_p(snd_ui_close, 0.7, 0.05, 0.6); break;
        case "angry":     kd_sfx_p(snd_hit, 0.6, 0.05, 0.6);     break;
        case "surprised": kd_sfx_p(snd_ui_open, 1.5, 0.05, 0.6); break;
    }
}

/// where the player is on the GUI (1280 x 720)
function kd_emote_gui_pos(_p)
{
    var _cam = view_camera[0];
    var _sx = 1280 / camera_get_view_width(_cam), _sy = 720 / camera_get_view_height(_cam);
    return [(_p.x - camera_get_view_x(_cam)) * _sx, (_p.y - 16 - camera_get_view_y(_cam)) * _sy];
}

/// (obj_player Step) hold Z = wheel, let go = play the emote under the mouse
function kd_emote_step(_blocked)
{
    if (emote_t > 0) { emote_t -= 1; if (emote_t == 0) emote = ""; }
    if (_blocked) { emote_wheel = false; return; }
    if (kd_key_held(KD_EMOTE_KEY))
    {
        if (!emote_wheel) kd_sfx(snd_ui_click, 0.05);
        emote_wheel = true;
        var _c  = kd_emote_gui_pos(id);
        var _mx = device_mouse_x_to_gui(0), _my = device_mouse_y_to_gui(0);
        emote_sel = -1;
        if (point_distance(_c[0], _c[1], _mx, _my) > 22)
        {
            // slots are drawn at angle 90 - i * (360 / n): slot 0 at the top, going clockwise
            var _n    = array_length(kd_emote_list());
            var _step = 360 / _n;
            var _a    = 90 - point_direction(_c[0], _c[1], _mx, _my) + _step / 2;
            _a = ((_a mod 360) + 360) mod 360;
            emote_sel = floor(_a / _step) mod _n;
        }
    }
    else if (emote_wheel)
    {
        emote_wheel = false;
        if (emote_sel >= 0) kd_emote_play(id, kd_emote_list()[emote_sel].key);
    }
}

// ---------------------------------------------------------------- the face (spr_emote_face_skin + spr_emote_face)
/// frame number of emote _key (its place in kd_emote_list), -1 = none
function kd_emote_index(_key)
{
    var _l = kd_emote_list();
    for (var _i = 0; _i < array_length(_l); _i++) if (_l[_i].key == _key) return _i;
    return -1;
}

/// (obj_player Draw, right after kd_draw and BEFORE the hurt flash) the expression on the face itself.
/// _by = the body's y (with its bob). _blend / _alpha = the same tint + see-through as the body, so the
/// blank-face patch always matches the skin around it.
function kd_emote_face_draw(_x, _by, _f, _look, _emote, _t, _blend, _alpha)
{
    var _i = kd_emote_index(_emote);
    if (_i < 0) return;
    if (variable_struct_exists(_look, "acc") && _look.acc > 0 && kd_custom_data().acc_hides_face[_look.acc]) return;   // a mask hides the face (the bubble still shows)
    if (is_undefined(_blend)) _blend = c_white;
    if (is_undefined(_alpha)) _alpha = 1;
    var _d = kd_custom_data();
    // the skin tone, tinted exactly like draw_sprite tints the body (colour multiply)
    var _sk = _d.skin_cols[_look.skin];
    var _skin = make_colour_rgb(colour_get_red(_sk) * colour_get_red(_blend) / 255,
                                colour_get_green(_sk) * colour_get_green(_blend) / 255,
                                colour_get_blue(_sk) * colour_get_blue(_blend) / 255);
    var _shake = (_emote == "laugh") ? ((_t div 4) mod 2) : 0;          // laughing: the face shakes
    // 1) the blank face: skin over the normal eyes / mouth (white pixels of spr_emote_face_skin, in the tinted skin tone)
    draw_sprite_ext(spr_emote_face_skin, _i, _x, _by, _f, 1, 0, _skin, _alpha);
    // angry: the whole face flushes red - AFTER the blank patch, so the patch is reddened too (no square)
    if (_emote == "angry")
    {
        gpu_set_fog(true, make_colour_rgb(255, 40, 40), 0, 1);
        var _ra = (0.28 + 0.08 * sin(_t / 4)) * _alpha;
        draw_sprite_ext(_d.face_spr[_look.face], _look.skin, _x, _by, _f, 1, 0, c_white, _ra);
        gpu_set_fog(false, c_white, 0, 0);
    }
    // 2) the new eyes / mouth / blush / tears (tinted like the body too)
    draw_sprite_ext(spr_emote_face, _i, _x, _by + _shake, _f, 1, 0, _blend, _alpha);
}

// ---------------------------------------------------------------- the big expression icon (spr_emote_icon)
/// the emote's icon centred at (_cx, _cy), _r = the radius it should have (the art's face is ~9px across the middle)
function kd_emote_icon(_key, _cx, _cy, _r, _t)
{
    var _i = kd_emote_index(_key);
    if (_i < 0) return;
    var _s = _r / 9;
    if (_s >= 1) _s = max(1, round(_s));                                // whole pixels when it is big (crisp)
    var _pulse = (_key == "love" || _key == "angry") ? 1 + 0.06 * sin(_t / 5) : 1;   // a little heartbeat / rage pulse
    draw_sprite_ext(spr_emote_icon, _i, _cx, _cy, _s * _pulse, _s * _pulse, 0, c_white, 1);
}
/// (obj_player Draw) the speech bubble over the head: pops in, floats, pops out
function kd_emote_bubble_draw(_i)
{
    if (_i.emote == "" || _i.emote_t <= 0) return;
    var _age = KD_EMOTE_TIME - _i.emote_t;
    var _k   = (_age < 8) ? (1 + 0.35 * sin(_age / 8 * pi)) * min(1, _age / 4 + 0.3) : 1;   // pop in with a bounce
    if (_i.emote_t < 10) _k *= _i.emote_t / 10;                                             // shrink away
    var _bx = round(_i.x);
    var _by = round(_i.y - 46 - sin(_age / 14) * 1.5);
    var _w  = 13 * _k, _h = 11 * _k;
    // bubble + tail
    draw_set_colour(make_colour_rgb(30, 34, 44));
    draw_roundrect_ext(_bx - _w - 1, _by - _h - 1, _bx + _w + 1, _by + _h + 1, 8 * _k, 8 * _k, false);
    draw_triangle(_bx - 4 * _k, _by + _h, _bx + 4 * _k, _by + _h, _bx, _by + _h + 6 * _k, false);
    draw_set_colour(c_white);
    draw_roundrect_ext(_bx - _w, _by - _h, _bx + _w, _by + _h, 7 * _k, 7 * _k, false);
    draw_triangle(_bx - 3 * _k, _by + _h - 1, _bx + 3 * _k, _by + _h - 1, _bx, _by + _h + 4 * _k, false);
    if (_k > 0.3) kd_emote_icon(_i.emote, _bx, _by, 8 * _k, _age);
}

// ---------------------------------------------------------------- the wheel (obj_game Draw GUI)
function kd_emote_wheel_draw()
{
    if (!kd_emote_wheel_open()) return;
    var _p = instance_find(obj_player, 0);
    var _c = kd_emote_gui_pos(_p);
    var _l = kd_emote_list();
    var _n = array_length(_l);
    var _cx = clamp(_c[0], KD_EMOTE_WHEEL_R + 40, 1280 - KD_EMOTE_WHEEL_R - 40);
    var _cy = clamp(_c[1], KD_EMOTE_WHEEL_R + 40, 720 - KD_EMOTE_WHEEL_R - 40);
    draw_set_alpha(0.55);
    draw_set_colour(make_colour_rgb(14, 16, 22));
    draw_circle(_cx, _cy, KD_EMOTE_WHEEL_R + 34, false);
    draw_set_alpha(1);
    draw_set_colour(make_colour_rgb(92, 100, 118));
    draw_circle(_cx, _cy, KD_EMOTE_WHEEL_R + 34, true);
    draw_circle(_cx, _cy, 20, true);
    draw_set_font(KD_FONT_TEXT);
    draw_set_halign(fa_center);
    draw_set_valign(fa_middle);
    for (var _i = 0; _i < _n; _i++)
    {
        var _a  = 90 - _i * (360 / _n);                                 // slot 0 at the top, clockwise
        var _sx = _cx + lengthdir_x(KD_EMOTE_WHEEL_R, _a), _sy = _cy + lengthdir_y(KD_EMOTE_WHEEL_R, _a);
        var _on = (_p.emote_sel == _i);
        if (_on)
        {
            draw_set_alpha(0.35);
            draw_set_colour(_l[_i].col);
            draw_circle(_sx, _sy, 30, false);
            draw_set_alpha(1);
        }
        kd_emote_icon(_l[_i].key, _sx, _sy, _on ? 27 : 18, current_time div 16);    // 3x when highlighted, 2x otherwise
    }
    var _name = (_p.emote_sel >= 0) ? _l[_p.emote_sel].name : "Emotes";
    draw_set_colour((_p.emote_sel >= 0) ? _l[_p.emote_sel].col : make_colour_rgb(200, 206, 216));
    draw_text_transformed(_cx, _cy - 1, _name, kd_ts(0.6), kd_ts(0.6), 0);
    draw_set_colour(make_colour_rgb(150, 158, 172));
    draw_text_transformed(_cx, _cy + KD_EMOTE_WHEEL_R + 48, "point + let go of Z", kd_ts(0.6), kd_ts(0.6), 0);
    draw_set_halign(fa_left);
    draw_set_valign(fa_top);
    draw_set_colour(c_white);
}
