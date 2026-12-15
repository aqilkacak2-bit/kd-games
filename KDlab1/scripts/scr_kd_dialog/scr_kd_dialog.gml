/// scr_kd_dialog - NPC DIALOGUE box, floating TAGS ("SEALED", "TALK"), and KEYS
///
///   Dialogue  a dark box along the bottom with a name tab on its top-left, the words typed out in the
///             Pixeled font (yellow, with a dark drop shadow) and a green frame. E / SPACE / click = next
///             (or show the whole line if it's still typing). The game waits while it's open; you take no damage.
///   Tags      a small label over something in the world that fades in when you come close, out when you leave
///   Keys      global.kd_keys = keys you carry (a key opens one SEALED door - obj_key_door)
///
/// Colours: KD green frame + name, warm yellow text.

#macro KD_DLG_GREEN  make_colour_rgb(64, 226, 110)
#macro KD_DLG_GREEN2 make_colour_rgb(30, 110, 62)
#macro KD_DLG_YELLOW make_colour_rgb(255, 206, 84)
#macro KD_DLG_SHADOW make_colour_rgb(36, 22, 8)
#macro KD_DLG_FILL   make_colour_rgb(10, 22, 14)
#macro KD_FONT_PIX   kd_font_get("pixeled.ttf", 7.5, fnt_name_2)      // Pixeled, 10 px (drawn at 2x)
#macro KD_DLG_CPS    0.9                                               // letters typed per step

if (!variable_global_exists("kd_keys")) global.kd_keys = 0;
global.kd_dlg = undefined;          // the open dialogue: { name, lines, i, shown, t, on_end }

// ---------------------------------------------------------------- dialogue
/// open a dialogue. _on_end (optional) runs when the last line is closed
function kd_dlg_open(_name, _lines, _on_end = undefined)
{
    if (is_array(_lines)) { _lines = array_map(_lines, function(_l) { return is_string(_l) ? kd_keys_txt(_l) : _l; }); }
    global.kd_dlg = { name : _name, lines : _lines, i : 0, shown : 0, t : 0, on_end : _on_end, closing : false, ct : 0 };
    kd_sfx(snd_ui_open, 0.05, 0.5);
}
/// true while a dialogue is open (not while its box is only sliding away)
function kd_dlg_active() { return variable_global_exists("kd_dlg") && is_struct(global.kd_dlg) && !global.kd_dlg.closing; }

#macro KD_DLG_IN  16              // steps the box takes to slide up + fade in
#macro KD_DLG_OUT 12              // ...and to slide down + fade out

/// (obj_game Step) type the line out; E / Space / Enter / click = finish the line, or go to the next
function kd_dlg_step()
{
    if (!variable_global_exists("kd_dlg") || !is_struct(global.kd_dlg)) return;
    var _d = global.kd_dlg;
    if (_d.closing) { _d.ct += 1; if (_d.ct >= KD_DLG_OUT) global.kd_dlg = undefined; return; }   // sliding away
    _d.t += 1;
    var _len = string_length(_d.lines[_d.i]);
    var _was = floor(_d.shown);
    _d.shown = min(_len, _d.shown + KD_DLG_CPS);
    if (floor(_d.shown) != _was && floor(_d.shown) mod 3 == 0 && string_char_at(_d.lines[_d.i], floor(_d.shown)) != " ")
        kd_sfx(snd_ui_click, 0.15, 0.18);                                // a soft blip as it types
    if (_d.t < 4) return;                                                // (the E that opened it doesn't skip the first line)
    var _go = kd_key_pressed(ord("E")) || kd_key_pressed(vk_space) || kd_key_pressed(vk_enter) || mouse_check_button_pressed(mb_left);
    if (kd_key_pressed(vk_escape)) { _d.i = array_length(_d.lines) - 1; _d.shown = 1000; _go = true; }
    if (!_go) return;
    if (_d.shown < _len) { _d.shown = _len; return; }                    // show the rest of the line first
    _d.i += 1;
    _d.shown = 0;
    if (_d.i >= array_length(_d.lines))
    {
        var _cb = _d.on_end;
        _d.i = array_length(_d.lines) - 1;                               // (keep the last line showing while it slides away)
        _d.shown = string_length(_d.lines[_d.i]);
        _d.closing = true;
        _d.ct = 0;
        kd_sfx(snd_ui_close, 0.05, 0.5);
        if (!is_undefined(_cb)) _cb();
    }
}

/// where Pixeled's letters really are: the font has a lot of empty space above them, so its line height
/// can't be used to place text. Measured once by drawing "AHW" to a surface:
///   top = empty rows above the capitals, cap = capital height (both at scale 1)
function kd_pix_metrics()
{
    static m = undefined;
    if (is_struct(m)) return m;
    draw_set_font(KD_FONT_PIX);
    var _ha = draw_get_halign(), _va = draw_get_valign(), _al = draw_get_alpha(), _co = draw_get_colour();
    draw_set_halign(fa_left);
    draw_set_valign(fa_top);
    var _w = ceil(string_width("AHW")) + 4, _h = ceil(string_height("AHW")) + 4;
    var _top = -1, _bot = -1;
    var _s = surface_create(max(1, _w), max(1, _h));
    if (surface_exists(_s))
    {
        surface_set_target(_s);
        draw_clear_alpha(c_black, 0);
        draw_set_alpha(1);
        draw_set_colour(c_white);
        draw_text(0, 0, "AHW");
        surface_reset_target();
        for (var _yy = 0; _yy < _h; _yy++)
        {
            for (var _xx = 0; _xx < _w; _xx++)
                if (((surface_getpixel_ext(_s, _xx, _yy) >> 24) & 255) > 0) { if (_top < 0) _top = _yy; _bot = _yy; break; }
        }
        surface_free(_s);
    }
    if (_top < 0) { _top = 0; _bot = max(1, string_height("A") - 1); }
    m = { top : _top, cap : _bot - _top + 1 };
    draw_set_halign(_ha); draw_set_valign(_va); draw_set_alpha(_al); draw_set_colour(_co);
    draw_set_font(KD_FONT_TEXT);
    return m;
}

/// text with a hard drop shadow (the reference look): Pixeled at _sc x. (_x, _y) = the TOP of the letters
/// (not the font's empty line top). _w > 0 = wrap at that width. Uses the current draw alpha + halign.
function kd_pix_text(_x, _y, _str, _col, _sc = 2, _w = -1)
{
    var _m = kd_pix_metrics();
    draw_set_font(KD_FONT_PIX);
    draw_set_valign(fa_top);
    _y -= _m.top * _sc;                                                   // so the letters start exactly at _y
    var _sep = round(_m.cap * 1.8);                                       // line spacing for wrapped text
    draw_set_colour(KD_DLG_SHADOW);
    if (_w > 0) draw_text_ext_transformed(_x + _sc, _y + _sc, _str, _sep, _w / _sc, _sc, _sc, 0);
    else draw_text_transformed(_x + _sc, _y + _sc, _str, _sc, _sc, 0);
    draw_set_colour(_col);
    if (_w > 0) draw_text_ext_transformed(_x, _y, _str, _sep, _w / _sc, _sc, _sc, 0);
    else draw_text_transformed(_x, _y, _str, _sc, _sc, 0);
    draw_set_font(KD_FONT_TEXT);
}

/// a pixel frame: dark fill, green line, a thin inner line, little crosses in the corners
function kd_dlg_frame(_x1, _y1, _x2, _y2, _alpha = 0.94)
{
    draw_set_alpha(_alpha);
    draw_set_colour(KD_DLG_FILL);
    draw_rectangle(_x1, _y1, _x2, _y2, false);
    draw_set_alpha(_alpha * 0.18);
    draw_set_colour(KD_DLG_GREEN);
    for (var _yy = _y1 + 4; _yy < _y2; _yy += 4) draw_line(_x1 + 2, _yy, _x2 - 2, _yy);   // faint scanlines
    draw_set_alpha(_alpha);
    draw_set_colour(KD_DLG_GREEN2);
    draw_rectangle(_x1, _y1, _x2, _y2, true);
    draw_set_colour(KD_DLG_GREEN);
    draw_rectangle(_x1 + 3, _y1 + 3, _x2 - 3, _y2 - 3, true);
    // corner crosses
    var _cs = [[_x1 + 3, _y1 + 3], [_x2 - 3, _y1 + 3], [_x1 + 3, _y2 - 3], [_x2 - 3, _y2 - 3]];
    for (var i = 0; i < 4; i++) { draw_rectangle(_cs[i][0] - 3, _cs[i][1], _cs[i][0] + 3, _cs[i][1], false); draw_rectangle(_cs[i][0], _cs[i][1] - 3, _cs[i][0], _cs[i][1] + 3, false); }
    draw_set_alpha(1);
    draw_set_colour(c_white);
}

/// (obj_game Draw GUI) the dialogue box along the bottom
/// the colour a word gets in dialogue / BYTE's tips, so the important bits stand out (-1 = normal text):
///   pink   = enemies + danger (robots, flying, boss, bite...)
///   teal   = places (portal, vault, door, room...)
///   yellow = items (key, gear, crate, chips...), and anything in CAPITALS or numbers (keys you press)
function kd_word_colour(_wd)
{
    static enemy = ["robot", "robots", "flying", "flyer", "flyers", "walker", "walkers", "crawler", "crawlers", "boss", "bite", "bites",
                    "titan", "monster", "monsters", "danger", "careful", "smash", "destroy", "die", "fight"];
    static place = ["portal", "portals", "vault", "vaults", "door", "doors", "room", "rooms", "chamber", "lobby", "ledge", "ledges", "lab"];
    static item  = ["key", "keys", "gear", "crate", "crates", "chip", "chips", "mask", "cap", "grenade", "grenades", "weapon", "weapons",
                    "bag", "loot", "buff", "buffs", "hook", "hooks", "shield", "kopi", "coffee"];
    var _lt = string_lettersdigits(_wd);
    if (string_length(_lt) > 1 && ((string_upper(_lt) == _lt && string_lower(_lt) != _lt) || string_digits(_lt) == _lt)) return make_colour_rgb(255, 214, 90);
    var _w = string_lower(string_letters(_wd));
    if (array_contains(enemy, _w)) return make_colour_rgb(255, 104, 132);
    if (array_contains(place, _w)) return make_colour_rgb(78, 214, 200);
    if (array_contains(item, _w))  return make_colour_rgb(255, 214, 90);
    return -1;
}

function kd_dlg_draw()
{
    // the dialogue box in the inventory's look: slate glass, a grey frame, a glowing teal line on top, the name in a
    // small tab (white, teal glow), the line typed out in light text with CAPITAL words in yellow (like BYTE's tips)
    if (!variable_global_exists("kd_dlg") || !is_struct(global.kd_dlg)) return;
    var _d = global.kd_dlg;
    var _x1 = 60, _y1 = 528, _x2 = 1220, _y2 = 690;
    // opening: slides up 40 px + fades in, easing out. Closing: slides down + fades out.
    var _a, _oy;
    if (_d.closing) { var _k = clamp(_d.ct / KD_DLG_OUT, 0, 1); var _e = _k * _k; _a = 1 - _e; _oy = round(_e * 30); }
    else            { var _k = clamp(_d.t / KD_DLG_IN, 0, 1); var _e = 1 - power(1 - _k, 3); _a = _e; _oy = round((1 - _e) * 40); }
    if (_a <= 0.01) return;
    _y1 += _oy; _y2 += _oy;
    var _teal = make_colour_rgb(78, 214, 200);
    draw_set_alpha(0.3 * _a);
    draw_set_colour(c_black);
    draw_rectangle(0, 470, 1280, 720, false);
    // the box
    draw_set_alpha(0.94 * _a);
    draw_set_colour(make_colour_rgb(22, 24, 34));
    draw_rectangle(_x1, _y1, _x2, _y2, false);
    draw_set_alpha(_a);
    draw_set_colour(make_colour_rgb(150, 158, 178));
    draw_rectangle(_x1, _y1, _x2, _y2, true);
    kd_glow_line(_x1, _y1, _x2, _teal);
    // the name tab, sitting on the top edge
    draw_set_font(KD_FONT_TEXT);
    draw_set_halign(fa_left);
    draw_set_valign(fa_top);
    var _name = string_upper(_d.name);
    var _nw = string_width(_name) * 0.95 + 28;
    var _tx1 = _x1 + 20, _ty2 = _y1, _ty1 = _y1 - 30;
    draw_set_alpha(0.94 * _a);
    draw_set_colour(make_colour_rgb(22, 24, 34));
    draw_rectangle(_tx1, _ty1, _tx1 + _nw, _ty2, false);
    draw_set_alpha(_a);
    draw_set_colour(make_colour_rgb(150, 158, 178));
    draw_rectangle(_tx1, _ty1, _tx1 + _nw, _ty2, true);
    kd_glow_line(_tx1, _ty1, _tx1 + _nw, _teal);
    draw_set_alpha(_a);
    kd_glow_text(_tx1 + 14, _ty1 + 7, _name, make_colour_rgb(238, 240, 246), 0.95, 0.8 * _a, _teal);
    // the line, typed out word by word (wraps), CAPITAL words + numbers in yellow, the rest light grey, all shadowed
    var _line = _d.lines[_d.i];
    var _left = floor(_d.shown);
    var _sc = 1.15, _lx = _x1 + 28, _ly = _y1 + 22, _maxx = _x2 - 28;
    var _words = string_split(_line, " ");
    for (var i = 0; i < array_length(_words) && _left > 0; i++)
    {
        var _wd = _words[i];
        var _ww = string_width(_wd) * _sc;
        if (_lx + _ww > _maxx && _lx > _x1 + 28) { _lx = _x1 + 28; _ly += 26; }
        var _part = string_copy(_wd, 1, _left);
        var _wc = kd_word_colour(_wd);                                   // pink enemies / teal places / yellow items + CAPS
        draw_set_alpha(_a);
        draw_set_colour(c_black);
        draw_text_transformed(_lx + 2, _ly + 2, _part, _sc, _sc, 0);
        draw_set_colour((_wc != -1) ? _wc : make_colour_rgb(222, 226, 238));
        draw_text_transformed(_lx, _ly, _part, _sc, _sc, 0);
        _left -= string_length(_wd) + 1;
        _lx += string_width(_wd + " ") * _sc;
    }
    // page dots (teal = this one) + "next": a blinking teal arrow and the keys, once the line is done
    for (var i = 0; i < array_length(_d.lines); i++)
    {
        draw_set_colour((i == _d.i) ? _teal : make_colour_rgb(52, 58, 74));
        draw_rectangle(_x1 + 28 + i * 12, _y2 - 18, _x1 + 33 + i * 12, _y2 - 15, false);
    }
    if (!_d.closing && _d.shown >= string_length(_line))
    {
        var _kx = _x2 - 150;
        _kx += kd_tut_key(_kx, _y2 - 30, "E") + 6;
        kd_tut_key(_kx, _y2 - 30, "SPACE");
        if ((_d.t div 20) mod 2 == 0)
        {
            draw_set_colour(_teal);
            draw_triangle(_x2 - 26, _y2 - 26, _x2 - 14, _y2 - 26, _x2 - 20, _y2 - 18, false);
        }
    }
    draw_set_alpha(1);
    draw_set_colour(c_white);
}

// ---------------------------------------------------------------- floating tags
/// world -> GUI position (the GUI is 1280 x 720 over the camera view)
function kd_world_to_gui(_wx, _wy)
{
    var _cam = view_camera[0];
    return [(_wx - camera_get_view_x(_cam)) * 1280 / camera_get_view_width(_cam), (_wy - camera_get_view_y(_cam)) * 720 / camera_get_view_height(_cam)];
}
/// a label over a point in the world (_wx, _wy = where its pointer touches), faded by _alpha (0..1).
/// _sub (optional) = a smaller second line under it
function kd_tag_draw(_wx, _wy, _txt, _alpha, _sub = "", _side = false)
{
    // (_side = true: the tag sits to the RIGHT of the point - its left edge there - instead of centred above it)
    // the inventory's look: slate glass with a glowing teal line on top, the word in white with a teal glow, and
    // under it an [E] key chip + the name. Fades in while GROWING to full size (from 75%).
    if (_alpha <= 0.01) return;
    var _e = _alpha * _alpha * (3 - 2 * _alpha);                         // smoothstep
    var _sc = lerp(0.75, 1, _e);
    var _teal = make_colour_rgb(78, 214, 200);
    var _p = kd_world_to_gui(_wx, _wy);
    draw_set_font(KD_FONT_TEXT);
    var _ts = 1.3 * _sc;
    var _w = string_width(_txt) * _ts + 30 * _sc, _h = 34 * _sc;
    var _cx = _side ? _p[0] + _w / 2 : _p[0];
    var _x1 = round(_cx - _w / 2), _x2 = round(_cx + _w / 2);
    var _y2 = round(_p[1] - 10), _y1 = round(_y2 - _h);
    draw_set_alpha(0.92 * _e);
    draw_set_colour(make_colour_rgb(22, 24, 34));
    draw_rectangle(_x1, _y1, _x2, _y2, false);
    draw_set_alpha(_e);
    kd_glow_line(_x1, _y1, _x2, _teal);
    draw_set_halign(fa_center);
    draw_set_valign(fa_middle);
    kd_glow_text(_cx, (_y1 + _y2) / 2 + 1, _txt, make_colour_rgb(238, 240, 246), _ts, 0.9 * _e, _teal);
    draw_set_valign(fa_top);
    draw_set_halign(fa_left);
    // the sub line: "E - Abang Jo" -> an [E] chip + the name
    if (_sub != "" && _e > 0.3)
    {
        var _parts = string_split(_sub, " - ");
        var _key = (array_length(_parts) > 1) ? _parts[0] : "";
        var _nm  = (array_length(_parts) > 1) ? _parts[1] : _sub;
        var _kw = (_key != "") ? string_width(_key) * 0.7 + 14 + 6 : 0;
        var _tw = _kw + string_width(_nm) * 0.75;
        var _sx = _side ? _x1 : round(_cx - _tw / 2), _sy = _y2 + 6;
        draw_set_alpha(_e);
        if (_key != "") _sx += kd_tut_key(_sx, _sy, _key) + 6;
        draw_set_colour(c_black);
        draw_text_transformed(_sx + 1, _sy + 4, _nm, kd_ts(0.75), kd_ts(0.75), 0);
        draw_set_colour(make_colour_rgb(214, 218, 230));
        draw_text_transformed(_sx, _sy + 3, _nm, kd_ts(0.75), kd_ts(0.75), 0);
    }
    draw_set_alpha(1);
    draw_set_colour(c_white);
    draw_set_font(KD_FONT_TEXT);
}

// ---------------------------------------------------------------- keys
function kd_key_add(_n = 1)
{
    global.kd_keys += _n;
    kd_toast("Got a KEY  (" + string(global.kd_keys) + ")  -  it opens a SEALED door", KD_DLG_YELLOW);
    kd_sfx(snd_confirm);
}
/// the KEY art (spr_key, 18x11, origin in the middle), centred on (_x, _y). _s = scale (1 = 18 px wide; whole sizes
/// stay crisp). _col: KD_DLG_YELLOW = the key in its own colours; anything else tints it (a shadow, greyed out)
function kd_key_icon(_x, _y, _s, _col)
{
    var _sc = _s;
    if (_sc >= 1) _sc = floor(_sc);
    draw_sprite_ext(spr_key, 0, round(_x), round(_y), _sc, _sc, 0, (_col == KD_DLG_YELLOW) ? c_white : _col, 1);
}

// ---------------------------------------------------------------- room NPCs: names + what they say
function kd_room_npc_names() { return ["Pak Lan", "Mak Cik Siti", "Uncle Raju", "Ah Seng", "Kak Ana", "Abang Jo", "Tok Wan", "Mei Ling"]; }
/// lines for a room NPC. _has_key = they give you the key to this room's sealed vault
function kd_room_npc_lines(_name, _has_key)
{
    if (_has_key) return choose(
        ["Psst. Builder. Over here.", "This chamber has an old VAULT. Sealed tight since the robots came.", "I found the key... but I'm not going near those things. Take it.", "Whatever is inside - it's yours."],
        ["You look like someone who breaks things for a living.", "Good. There's a SEALED door in this room.", "Here, the key. Lost it in a crate once, found it in my kopi.", "Don't tell anyone where you got it."],
        ["Wah, you made it this far? Steady lah.", "The robots locked the good gear away behind a SEALED door.", "I kept one key. Use it well, builder."]
    );
    return choose(
        ["The portal only opens when every room on the floor is cleared.", "Check your MAP with M - the rooms with a pink dot still have robots."],
        ["Grapple hooks hang near the high ledges.", "Press C, aim at one, and swing up. Easy... after the tenth try."],
        ["Gear from crates stays with you. Masks, caps...", "Press I to see your bag. Rare ones glow."],
        ["Every room is different. The walls move when nobody is looking.", "...Or maybe I just need more sleep."],
        ["Some rooms hide a SEALED vault.", "Keys fall out of crates sometimes. Keep your eyes open."],
        ["I used to fix these robots.", "Now they want to fix ME. Permanently."]
    );
}
