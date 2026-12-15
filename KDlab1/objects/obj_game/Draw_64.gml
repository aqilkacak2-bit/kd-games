/// obj_game - Draw GUI   (GUI is 1280 x 720)
draw_set_font(KD_FONT_TEXT);
draw_set_halign(fa_left);
draw_set_valign(fa_top);
var _green = make_colour_rgb(64, 226, 110);
var _dark  = make_colour_rgb(18, 22, 30);
var _grey  = make_colour_rgb(160, 168, 180);
var _mx = kd_gui_mx(0);
var _my = kd_gui_my(0);

// settings open = the game is paused (everything else is frozen): just the panel over the frozen frame
if (set_paused)
{
    kd_set_draw(_mx, _my);
    if (!kd_touch_on()) draw_sprite_ext(spr_cursor, 0, round(_mx), round(_my), 2, 2, 0, c_white, 1);   // PC: the mouse arrow
    exit;
}

// KD Lobby intro: letterbox + title card instead of the HUD
if (kd_intro_active() && global.kd_intro_t < KD_INTRO_LENGTH - 40 && !select_open) { kd_intro_draw_gui(); exit; }

// ---------- damage numbers over whoever got hit (scr_kd_hitfx) ----------
kd_dmg_numbers_draw();

// ---------- speech bubbles ----------
if (global.kd_show_bubbles)
{
    with (obj_kd_npc) kd_speaker_bubble();      // white text on black, drifts up + fades (scr_kd_game)
    with (obj_player) kd_speaker_bubble();
}

// ---------- name plates under everyone's feet: face, name, health ----------
// (the robots - flying robot, spider walker, copter - have a small health bar over their head instead: kd_enemy_hpbar)
with (obj_kd_npc) if (object_index != obj_robot_boss && !(object_index == obj_enemy && (kind == "robot" || kind == "walker" || kind == "copter"))) kd_draw_nameplate(x, y, npc_name, look, hp, hp_max, make_colour_rgb(150, 200, 255), ko > 0, "NPC");
with (obj_player) kd_draw_nameplate(x, y, global.kd_name, look, hp, hp_max, KD_INV_GREEN, false, "YOU");
with (obj_player) kd_img_avatar(x, y, global.kd_img_url, global.kd_photo_url, global.kd_photo_t, global.kd_vc_talk_t, global.kd_photo_capt);   // my HEAD IMAGE (scr_kd_img)
try { kd_net_nameplates(); } catch (_e) { }   // the other online players (scr_kd_net)

// ---------- HUD: one player card, top left (face, name, level, HP, EXP) - scr_kd_hud ----------
if (instance_exists(obj_player)) { kd_hud_player_card(16, 16); kd_hud_buffs(1264, 86); }   // + the gear you wear: top right, under the corner buttons (scr_kd_hud)

// ---------- skill tree hint + chips ----------
if (instance_exists(obj_player)) { kd_skill_hud_draw(); kd_buff_hud(16 + KD_CARD_W + 76, 16 + KD_CARD_H + 8, _mx, _my); }   // + active buffs / debuffs (scr_kd_buffs)

// ---------- Stats / Inventory / Equipment side panel, under the skill tree bar (scr_kd_sidebar) ----------
kd_sidebar_draw(_mx, _my);

// ---------- corner buttons: chat + settings (top right) ----------
var _hc = point_in_rectangle(_mx, _my, chat_btn[0], chat_btn[1], chat_btn[2], chat_btn[3]) || chat_typing;
var _hg = point_in_rectangle(_mx, _my, gear_btn[0], gear_btn[1], gear_btn[2], gear_btn[3]) || settings_open;

kd_hud_frame(chat_btn[0], chat_btn[1], chat_btn[2], chat_btn[3], _hc ? KD_HUD_TRIM : -1);       // scr_kd_hud
kd_hud_frame(gear_btn[0], gear_btn[1], gear_btn[2], gear_btn[3], _hg ? KD_HUD_TRIM : -1);

// chat icon
var _cx = (chat_btn[0] + chat_btn[2]) / 2;
var _cy = (chat_btn[1] + chat_btn[3]) / 2;
draw_set_colour(c_white);
if (_hc) draw_set_colour(_green);
draw_rectangle(_cx - 11, _cy - 9, _cx + 11, _cy + 5, false);                 // pixel speech box
draw_triangle(_cx - 7, _cy + 4, _cx - 1, _cy + 4, _cx - 8, _cy + 10, false);
draw_set_colour(_dark);
draw_rectangle(_cx - 7, _cy - 3, _cx - 5, _cy - 1, false);
draw_rectangle(_cx - 1, _cy - 3, _cx + 1, _cy - 1, false);
draw_rectangle(_cx + 5, _cy - 3, _cx + 7, _cy - 1, false);

// gear icon
var _gx = (gear_btn[0] + gear_btn[2]) / 2;
var _gy = (gear_btn[1] + gear_btn[3]) / 2;
draw_set_colour(c_white);
if (_hg) draw_set_colour(_green);
for (var _a = 0; _a < 360; _a += 45)
{
    draw_line_width(_gx, _gy, _gx + lengthdir_x(11, _a), _gy + lengthdir_y(11, _a), 5);
}
draw_circle(_gx, _gy, 8, false);
draw_set_colour(_dark);
draw_circle(_gx, _gy, 3, false);

// Discord button (opens the KD channel)
var _dc = (discord_btn[0] + discord_btn[2]) / 2;
var _dcy = (discord_btn[1] + discord_btn[3]) / 2;
var _hd = point_in_rectangle(_mx, _my, discord_btn[0], discord_btn[1], discord_btn[2], discord_btn[3]);
var _blurple = make_colour_rgb(88, 101, 242);
kd_hud_frame(discord_btn[0], discord_btn[1], discord_btn[2], discord_btn[3], _hd ? _blurple : -1);
draw_set_colour(_blurple);
if (_hd) draw_set_colour(c_white);
draw_roundrect_ext(_dc - 11, _dcy - 8, _dc + 11, _dcy + 8, 7, 7, false);     // little "controller" face
draw_triangle(_dc - 11, _dcy + 2, _dc - 6, _dcy + 8, _dc - 13, _dcy + 10, false);
draw_triangle(_dc + 11, _dcy + 2, _dc + 6, _dcy + 8, _dc + 13, _dcy + 10, false);
draw_set_colour(_dark);
draw_ellipse(_dc - 7, _dcy - 3, _dc - 3, _dcy + 2, false);
draw_ellipse(_dc + 3, _dcy - 3, _dc + 7, _dcy + 2, false);
if (_hd)
{
    draw_set_colour(_grey);
    draw_set_halign(fa_center);
    draw_text(_dc, 66, "KD Discord");
    draw_set_halign(fa_left);
}

// tooltips
draw_set_colour(_grey);
draw_set_halign(fa_center);
if (point_in_rectangle(_mx, _my, chat_btn[0], chat_btn[1], chat_btn[2], chat_btn[3])) draw_text(_cx, 66, "Chat (T)");
if (point_in_rectangle(_mx, _my, gear_btn[0], gear_btn[1], gear_btn[2], gear_btn[3])) draw_text(_gx - 20, 66, "Chat settings");
draw_set_halign(fa_left);

// ---------- CHAT: bottom-left on PC (phones: under the sidebar - the joystick owns the bottom-left there) ----------
//      each message has a coloured stripe in its sender's colour, the name on a little tag, then the text (word-wrapped)
draw_set_font(KD_FONT_TEXT);
var _chat_teal = make_colour_rgb(78, 214, 200);
var _ctch = kd_touch_on();
var _lx1 = 16, _lx2 = _ctch ? 470 : 456;
var _cs = kd_ts(_ctch ? 0.75 : 0.72);                    // message scale
var _lh = string_height("A") * _cs + 5;                  // row height from the real font
var _hs = kd_ts(0.62);
var _hh = string_height("A") * _hs + 12;                 // header height
var _is = kd_ts(_ctch ? 0.9 : 0.8);
var _ih = max(40, string_height("A") * _is + 16);        // input box height
var _maxrows = _ctch ? 6 : 7;
// rows newest -> oldest, each message wrapped
var _rows = [];
var _n = array_length(global.kd_chat_log);
var _tx0 = _lx1 + 14;                                    // text starts after the stripe
var _tw = _lx2 - _tx0 - 10;
for (var _i = _n - 1; _i >= 0 && array_length(_rows) < _maxrows; _i--)
{
    var _e = global.kd_chat_log[_i];
    var _nm = (_e.name == "") ? "" : string_copy(_e.name, 1, 12);
    var _nw = (_nm == "") ? 0 : string_width(_nm) * _cs + 14;    // tag width (+ a gap)
    var _ls = kd_chat_wrap(_e.text, _cs, _tw - _nw, _tw);
    for (var _j = array_length(_ls) - 1; _j >= 0 && array_length(_rows) < _maxrows; _j--)
        array_insert(_rows, 0, { nm : (_j == 0) ? _nm : "", nw : (_j == 0) ? _nw : 0, txt : _ls[_j], col : _e.col, sys : (_e.name == ""), first : (_j == 0) });
}
var _show = array_length(_rows);
var _bodyh = _hh + max(1, _show) * _lh + 8;
var _ly1, _ly2;
if (_ctch) { _ly1 = KD_SB_Y1 + KD_SB_MIN_H + 10; _ly2 = _ly1 + _bodyh; }
else { _ly2 = 720 - 16 - (chat_typing ? _ih + 6 : 0); _ly1 = _ly2 - _bodyh; }

var _log_alpha = 0;
if (chat_typing) _log_alpha = 1;
else if (global.kd_chat_log_timer > 0) _log_alpha = min(1, global.kd_chat_log_timer / 60);
if (global.kd_show_log && _log_alpha > 0)
{
    // panel: near-black glass, teal frame, a brighter top edge
    draw_set_alpha(0.9 * _log_alpha);
    draw_set_colour(make_colour_rgb(10, 12, 20));
    draw_rectangle(_lx1, _ly1, _lx2, _ly2, false);
    draw_set_alpha(0.5 * _log_alpha);
    draw_set_colour(_chat_teal);
    draw_rectangle(_lx1, _ly1, _lx2, _ly2, true);
    draw_set_alpha(_log_alpha);
    kd_glow_line(_lx1, _ly1, _lx2, _chat_teal);
    // header: a little speech-bubble icon, the title, the hint on the right
    var _hy = _ly1 + _hh / 2;
    draw_set_colour(_chat_teal);
    draw_rectangle(_lx1 + 10, _hy - 6, _lx1 + 24, _hy + 3, false);
    draw_rectangle(_lx1 + 13, _hy + 3, _lx1 + 16, _hy + 6, false);
    draw_set_colour(make_colour_rgb(10, 12, 20));
    draw_rectangle(_lx1 + 13, _hy - 3, _lx1 + 14, _hy, false);
    draw_rectangle(_lx1 + 17, _hy - 3, _lx1 + 18, _hy, false);
    draw_rectangle(_lx1 + 21, _hy - 3, _lx1 + 21, _hy, false);
    draw_set_valign(fa_middle);
    var _ttl = "CHAT" + kd_net_online_label();
    draw_set_colour(_chat_teal);
    draw_text_transformed(_lx1 + 32, _hy, _ttl, _hs, _hs, 0);
    var _hint = _ctch ? "MENU > CHAT to talk" : (chat_typing ? "" : "T to talk");
    var _his = kd_fit_scale(_hint, kd_ts(0.55), _lx2 - _lx1 - 52 - string_width(_ttl) * _hs);
    draw_set_colour(make_colour_rgb(120, 128, 150));
    draw_set_halign(fa_right);
    draw_text_transformed(_lx2 - 10, _hy, _hint, _his, _his, 0);
    draw_set_halign(fa_left);
    draw_set_alpha(0.22 * _log_alpha);
    draw_set_colour(_chat_teal);
    draw_line(_lx1 + 8, _ly1 + _hh - 1, _lx2 - 8, _ly1 + _hh - 1);
    draw_set_alpha(_log_alpha);
    // rows
    var _ly = _ly1 + _hh + 4;
    for (var _r = 0; _r < _show; _r++)
    {
        var _w = _rows[_r];
        var _mid = _ly + _lh / 2 - 1;
        var _bright = merge_colour(_w.col, c_white, 0.3);
        // the sender's stripe (runs down every line of their message)
        draw_set_colour(_bright);
        draw_rectangle(_lx1 + 5, _ly + 1, _lx1 + 7, _ly + _lh - 2, false);
        var _tx = _tx0;
        if (_w.nm != "")
        {
            // name on a tag: dark tint of their colour behind, bright name on top
            draw_set_colour(merge_colour(_w.col, c_black, 0.7));
            draw_rectangle(_tx - 3, _ly + 1, _tx + _w.nw - 9, _ly + _lh - 2, false);
            draw_set_colour(_bright);
            draw_text_transformed(_tx + 2, _mid, _w.nm, _cs, _cs, 0);
            _tx += _w.nw;
        }
        draw_set_colour(c_black);
        draw_text_transformed(_tx + 1, _mid + 1, _w.txt, _cs, _cs, 0);
        draw_set_colour(_w.sys ? merge_colour(_w.col, c_white, 0.5) : c_white);
        draw_text_transformed(_tx, _mid, _w.txt, _cs, _cs, 0);
        _ly += _lh;
    }
    draw_set_valign(fa_top);
    draw_set_alpha(1);
}

// ---------- chat input: a ">" prompt chip, your text (shows the end when long), blinking cursor, ENTER / ESC ----------
if (chat_typing)
{
    var _ix1 = _lx1, _ix2 = _lx2;
    var _iy1 = _ctch ? ((global.kd_show_log ? _ly2 : _ly1) + 6) : (720 - 16 - _ih);
    var _iy2 = _iy1 + _ih;
    var _imid = (_iy1 + _iy2) / 2;
    draw_set_alpha(0.95);
    draw_set_colour(make_colour_rgb(10, 12, 20));
    draw_rectangle(_ix1, _iy1, _ix2, _iy2, false);
    draw_set_alpha(1);
    kd_glow_rect(_ix1, _iy1, _ix2, _iy2, _chat_teal, 0.5);
    draw_set_colour(_chat_teal);
    draw_rectangle(_ix1, _iy1, _ix2, _iy2, true);
    // prompt chip
    draw_rectangle(_ix1 + 6, _iy1 + 6, _ix1 + 30, _iy2 - 6, false);
    draw_set_valign(fa_middle);
    draw_set_halign(fa_center);
    draw_set_colour(make_colour_rgb(10, 12, 20));
    draw_text_transformed(_ix1 + 18, _imid, ">", _is, _is, 0);
    draw_set_halign(fa_left);
    var _tx = _ix1 + 40;
    var _chips_w = _ctch ? 0 : (string_width("ENTER") * 0.7 + 14) + (string_width("ESC") * 0.7 + 14) + 12;
    var _avail = _ix2 - 12 - _chips_w - _tx;
    var _shown = chat_text;
    while (_shown != "" && string_width(_shown) * _is + 12 > _avail) _shown = string_delete(_shown, 1, 1);
    if (_shown != chat_text) _shown = ".." + string_delete(_shown, 1, min(2, string_length(_shown)));
    if (chat_text == "")
    {
        draw_set_colour(make_colour_rgb(100, 108, 130));
        draw_text_transformed(_tx + 12, _imid, "say something...", _is * 0.85, _is * 0.85, 0);
    }
    draw_set_colour(c_white);
    draw_text_transformed(_tx, _imid, _shown, _is, _is, 0);
    if ((blink div 30) mod 2 == 0)
    {
        var _cx2 = _tx + string_width(_shown) * _is + 2;
        var _chh = string_height("A") * _is * 0.38;
        draw_set_colour(_chat_teal);
        draw_rectangle(_cx2, _imid - _chh, _cx2 + 6, _imid + _chh, false);
    }
    draw_set_valign(fa_top);
    if (!_ctch)       // ENTER / ESC chips on the right (PC)
    {
        var _kx = _ix2 - 10 - _chips_w + 12;
        _kx += kd_tut_key(_kx, _imid - 10, "ENTER") + 4;
        kd_tut_key(_kx, _imid - 10, "ESC");
    }
    draw_set_colour(c_white);
}

kd_net_gui_draw(_mx, _my);
kd_vc_gui_draw(_mx, _my);      // photo / mic / sound buttons next to the chat (scr_kd_img)     // online duel button / request / banner (scr_kd_net)

// ---------- interaction prompt (uses the E key icon) ----------
var _prompt = "", _pcol = c_white, _pedge = _green;
if (!global.ui_block && near_station != noone) _prompt = kd_station_name(near_station.station);
else if (!global.ui_block && kd_stop_vend_prompt() != "") { _prompt = kd_stop_vend_prompt(); _pedge = make_colour_rgb(90, 160, 255); }
else if (!global.ui_block && kd_fish_prompt() != "") { _prompt = kd_fish_prompt(); _pedge = make_colour_rgb(90, 170, 255); if (_prompt == "REEL IT IN!") { _pcol = make_colour_rgb(255, 220, 60); _pedge = _pcol; } }
else if (!global.ui_block && near_gun != noone && instance_exists(near_gun))     // (it can be gone since Step: picked up / room change)
{
    // a weapon: its name + rarity, in the rarity colour (the same colour it glows on the ground)
    var _gw = kd_weapon_get(near_gun.weapon_key);
    var _gr = kd_gear_rarity()[kd_weapon_rarity(near_gun.weapon_key)];
    _prompt = "Pick up " + _gw.name + "  (" + _gr.name + ")";
    _pcol = merge_colour(_gr.col, c_white, 0.25);
    _pedge = _gr.col;
}
if (_prompt != "")
{
    draw_set_font(KD_FONT_TITLE); var _w = string_width(_prompt) * 1.3 + 30 + 46; draw_set_font(KD_FONT_TEXT);   // (measured in the font it's drawn in)
    var _px1 = 640 - _w / 2, _pt = 516;
    // never over your own name tag / health bar: if you stand where the box goes, it goes above your head
    if (instance_exists(obj_player))
    {
        var _pl = instance_find(obj_player, 0), _cm = view_camera[0];
        var _gx = (_pl.x - camera_get_view_x(_cm)) / camera_get_view_width(_cm) * 1280, _gy = (_pl.y - camera_get_view_y(_cm)) / camera_get_view_height(_cm) * 720;
        if (abs(_gx - 640) < _w / 2 + 70 && _gy > 380 && _gy < 640) _pt = max(90, _gy - 230);
    }
    draw_set_alpha(0.85);
    draw_set_colour(_dark);
    draw_roundrect_ext(_px1, _pt, 640 + _w / 2, _pt + 48, 10, 10, false);
    draw_set_alpha(1);
    draw_set_colour(_pedge);
    draw_roundrect_ext(_px1, _pt, 640 + _w / 2, _pt + 48, 10, 10, true);
    draw_sprite_ext(spr_key_e, 0, _px1 + 26, _pt + 24, 2, 2, 0, c_white, 1);
    draw_set_colour(_pcol);
    kd_title_text(_px1 + 50, _pt + 14, _prompt, 1.3, 1.3, 0);   // (raised: the hotbar sits under it)
}

// ---------- weapon bar + lab map (bottom right) ----------
if (!select_open)
{
    var _bar_y2 = 720 - 16;                  // weapon bar sits on the bottom when the map is not in the corner
    // touch: the fire / dash buttons own the bottom-right corner, so the map goes top right, under MENU
    if (kd_touch_on()) { if (global.kd_minimap == 1) kd_minimap_draw(1264, 252, 210, 90, false); }   // (right of the G button, below MENU)
    else
    {
        if (global.kd_minimap == 1) _bar_y2 = kd_minimap_draw(1280 - 24, 720 - 24, 240, 130, false) - 8;
        if (global.kd_minimap == 0) _bar_y2 = kd_minimap_mini_draw(1280 - 16, 720 - 16) - 8;      // minimised: just a small tab
    }

    wslot = undefined;
    // ----- weapon hotbar, bottom centre (spr_hud_hotbar): slots 1-8 = the weapons on keys 1-8,
    //       the round window in the middle = the weapon in your hand. Click it = weapon locker. -----
    // (no dark strip below the room any more: the camera stops at the floor - KD_CAM_HUD_ROOM 0, scr_kd_camera)
    if (!chat_typing)
    {
        // (the weapon hotbar is gone - user asked to remove it; keys 1-8 / Tab still work)
        // the weapon in your hand: a box right of SKILL TREE / STATS & GEAR. Click it = weapon locker.
        if (instance_exists(obj_player))
        {
            var _wb1 = 16 + KD_SB_W + 8, _wb2 = 16 + KD_CARD_W + 64, _wbt = 16 + KD_CARD_H + 8, _wbb = KD_SB_Y1 + KD_SB_MIN_H;
            var _wbh = point_in_rectangle(_mx, _my, _wb1, _wbt, _wb2, _wbb);
            var _wt  = current_time / 1000;
            var _wg  = make_colour_hsv(138 + 14 * sin(_wt * 1.3), 150 + 30 * sin(_wt * 0.7), 255);   // soft blue, slowly drifting to cyan / violet
            kd_inv_panel(_wb1, _wbt, _wb2, _wbb, _wbh ? KD_INV_YEL : _wg, _wbh ? 0.6 : 0.35);
            // corner brackets
            draw_set_colour(_wg);
            var _bl = 8;
            draw_rectangle(_wb1 + 3, _wbt + 3, _wb1 + 3 + _bl, _wbt + 4, false); draw_rectangle(_wb1 + 3, _wbt + 3, _wb1 + 4, _wbt + 3 + _bl, false);
            draw_rectangle(_wb2 - 3 - _bl, _wbt + 3, _wb2 - 3, _wbt + 4, false); draw_rectangle(_wb2 - 4, _wbt + 3, _wb2 - 3, _wbt + 3 + _bl, false);
            draw_rectangle(_wb1 + 3, _wbb - 4, _wb1 + 3 + _bl, _wbb - 3, false); draw_rectangle(_wb1 + 3, _wbb - 3 - _bl, _wb1 + 4, _wbb - 3, false);
            draw_rectangle(_wb2 - 3 - _bl, _wbb - 4, _wb2 - 3, _wbb - 3, false); draw_rectangle(_wb2 - 4, _wbb - 3 - _bl, _wb2 - 3, _wbb - 3, false);
            if (global.kd_weapon != "")
            {
                var _wpi = kd_weapon_get(global.kd_weapon);
                draw_set_font(KD_FONT_TEXT);
                var _wns = kd_fit_scale(_wpi.name, kd_ts(0.62), _wb2 - _wb1 - 20);
                var _wnh = string_height("A") * _wns;
                // the name on top
                draw_set_halign(fa_center);
                draw_set_valign(fa_top);
                draw_set_colour(c_black);
                draw_text_transformed((_wb1 + _wb2) / 2 + 1, _wbt + 6, _wpi.name, _wns, _wns, 0);
                draw_set_colour(merge_colour(_wg, c_white, 0.55));
                draw_text_transformed((_wb1 + _wb2) / 2, _wbt + 5, _wpi.name, _wns, _wns, 0);
                draw_set_halign(fa_left);
                // the gun, floating on a soft blue glow
                var _wcx = (_wb1 + _wb2) / 2, _wcy = (_wbt + 6 + _wnh + _wbb) / 2 + sin(_wt * 2) * 1.5;
                var _wa = global.kd_weapon_out ? 1 : 0.45;
                kd_glow_dot(_wcx, _wcy, 34, _wg, 0.28 * _wa);
                kd_glow_dot(_wcx, _wcy, 16, merge_colour(_wg, c_white, 0.4), 0.18 * _wa);
                kd_nx_weapon_icon(global.kd_weapon, _wcx, _wcy, _wb2 - _wb1 - 28, 2.5, make_colour_rgb(16, 24, 56), true, _wa, max(8, _wbb - (_wbt + 6 + _wnh) - 12));
                if (!global.kd_weapon_out)
                {
                    draw_set_halign(fa_right);
                    draw_set_colour(KD_INV_FAINT);
                    draw_text_transformed(_wb2 - 8, _wbb - 6 - string_height("A") * kd_ts(0.5), kd_touch_on() ? "away" : "Q", kd_ts(0.5), kd_ts(0.5), 0);
                    draw_set_halign(fa_left);
                }
            }
            draw_set_colour(c_white);
            wslot = [_wb1, _wbt, _wb2, _wbb];
        }
        kd_hud_abilities(640 + 63, 720 - 12);       // bottom centre (the hotbar is gone)        // F / H / G, just left of the hotbar (scr_kd_hud)
    }

    // big map goes over everything else in the HUD
    if (global.kd_minimap == 2) kd_minimap_draw(0, 0, 900, 440, true);
    draw_set_colour(c_white);
    draw_set_alpha(1);
}

// ---------- info panel ----------
if (panel_open && !is_undefined(panel) && panel.feed && array_length(feed_events) > 0)
{
    var _ev = feed_events[feed_index];
    var _st = kd_event_status(_ev);

    draw_set_alpha(0.55);
    draw_set_colour(c_black);
    draw_rectangle(0, 0, 1280, 720, false);
    draw_set_alpha(0.97);
    draw_set_colour(_dark);
    draw_roundrect_ext(pan_x1, pan_y1, pan_x2, pan_y2, 16, 16, false);
    draw_set_alpha(1);
    draw_set_colour(_green);
    draw_roundrect_ext(pan_x1, pan_y1, pan_x2, pan_y2, 16, 16, true);

    // header: feed name + today's date
    kd_title_text(pan_x1 + 30, pan_y1 + 20, "KD Feed", 2, 2, 0);
    draw_set_colour(_grey);
    draw_text(pan_x1 + 30, pan_y1 + 58, "@krackeddev   |   events");
    draw_set_halign(fa_right);
    draw_set_colour(c_white);
    draw_text_transformed(pan_x2 - 30, pan_y1 + 22, "Today: " + kd_date_text(), 1.2, 1.2, 0);
    draw_set_colour(_green);
    draw_text(pan_x2 - 30, pan_y1 + 52, kd_time_text());
    draw_set_halign(fa_left);
    draw_set_colour(_green);
    draw_rectangle(pan_x1 + 30, pan_y1 + 84, pan_x2 - 30, pan_y1 + 85, false);

    // poster (any image size, scaled to fit 280 x 350)
    var _bx = pan_x1 + 30;
    var _byy = pan_y1 + 100;
    draw_set_colour(make_colour_rgb(30, 38, 50));
    draw_rectangle(_bx, _byy, _bx + 280, _byy + 350, false);
    var _spr = _ev.img;
    var _sc = min(280 / sprite_get_width(_spr), 350 / sprite_get_height(_spr));
    var _dw = sprite_get_width(_spr) * _sc;
    var _dh = sprite_get_height(_spr) * _sc;
    gpu_set_texfilter(true);
    draw_sprite_ext(_spr, 0, _bx + (280 - _dw) / 2, _byy + (350 - _dh) / 2, _sc, _sc, 0, c_white, 1);
    gpu_set_texfilter(false);

    // prev / next + page number
    var _hp = point_in_rectangle(_mx, _my, feed_prev_btn[0], feed_prev_btn[1], feed_prev_btn[2], feed_prev_btn[3]);
    var _hn = point_in_rectangle(_mx, _my, feed_next_btn[0], feed_next_btn[1], feed_next_btn[2], feed_next_btn[3]);
    draw_set_colour(make_colour_rgb(34, 42, 56));
    draw_roundrect_ext(feed_prev_btn[0], feed_prev_btn[1], feed_prev_btn[2], feed_prev_btn[3], 8, 8, false);
    draw_roundrect_ext(feed_next_btn[0], feed_next_btn[1], feed_next_btn[2], feed_next_btn[3], 8, 8, false);
    draw_set_colour(_grey);
    if (_hp) draw_set_colour(_green);
    draw_triangle(feed_prev_btn[0] + 20, feed_prev_btn[1] + 20, feed_prev_btn[0] + 38, feed_prev_btn[1] + 10, feed_prev_btn[0] + 38, feed_prev_btn[1] + 30, false);
    draw_set_colour(_grey);
    if (_hn) draw_set_colour(_green);
    draw_triangle(feed_next_btn[2] - 20, feed_next_btn[1] + 20, feed_next_btn[2] - 38, feed_next_btn[1] + 10, feed_next_btn[2] - 38, feed_next_btn[1] + 30, false);
    draw_set_colour(c_white);
    draw_set_halign(fa_center);
    draw_text(_bx + 140, feed_prev_btn[1] + 12, string(feed_index + 1) + " / " + string(array_length(feed_events)));
    draw_set_halign(fa_left);

    // right column: status, title, details
    var _tx = pan_x1 + 340;
    var _ty2 = pan_y1 + 104;
    var _wrap = pan_x2 - 30 - _tx;

    var _bcol = make_colour_rgb(110, 116, 128);
    if (_st == "LIVE TODAY") _bcol = make_colour_rgb(235, 64, 80);
    if (_st == "UPCOMING") _bcol = make_colour_rgb(255, 196, 60);
    var _bw = string_width(_st) + 28;
    draw_set_colour(_bcol);
    draw_roundrect_ext(_tx, _ty2, _tx + _bw, _ty2 + 28, 14, 14, false);
    draw_set_colour(_dark);
    if (_st == "LIVE TODAY") draw_set_colour(c_white);
    draw_text(_tx + 14, _ty2 + 6, _st);
    draw_set_colour(_green);
    draw_text(_tx + _bw + 14, _ty2 + 6, _ev.tag);
    _ty2 += 44;

    draw_set_colour(c_white);
    draw_text_ext_transformed(_tx, _ty2, _ev.title, -1, _wrap / 1.6, 1.6, 1.6, 0);
    _ty2 += string_height_ext(_ev.title, -1, _wrap / 1.6) * 1.6 + 16;

    var _rows = [ ["Date", _ev.date], ["Time", _ev.time], ["Where", _ev.place], ["Host", _ev.host] ];
    for (var _r = 0; _r < array_length(_rows); _r++)
    {
        if (_rows[_r][1] == "") continue;
        draw_set_colour(_grey);
        draw_text(_tx, _ty2, _rows[_r][0]);
        draw_set_colour(c_white);
        draw_text(_tx + 70, _ty2, _rows[_r][1]);
        _ty2 += 26;
    }
    _ty2 += 10;
    draw_set_colour(make_colour_rgb(200, 206, 216));
    draw_text_ext(_tx, _ty2, _ev.desc, 28, _wrap);

    draw_set_colour(_grey);
    draw_set_halign(fa_right);
    draw_text(pan_x2 - 24, pan_y2 - 34, "A / D or arrows = browse     E / Esc = close");
    draw_set_halign(fa_left);
}
else if (panel_open && !is_undefined(panel))
{
    draw_set_alpha(0.55);
    draw_set_colour(c_black);
    draw_rectangle(0, 0, 1280, 720, false);
    draw_set_alpha(0.97);
    draw_set_colour(_dark);
    draw_roundrect_ext(pan_x1, pan_y1, pan_x2, pan_y2, 16, 16, false);
    draw_set_alpha(1);
    draw_set_colour(_green);
    draw_roundrect_ext(pan_x1, pan_y1, pan_x2, pan_y2, 16, 16, true);
    draw_rectangle(pan_x1 + 30, pan_y1 + 84, pan_x2 - 30, pan_y1 + 85, false);

    kd_title_text(pan_x1 + 30, pan_y1 + 22, panel.title, 2, 2, 0);
    draw_set_colour(_grey);
    draw_text(pan_x1 + 30, pan_y1 + 58, panel.sub);

    var _y = pan_y1 + 104;

    // stat tiles
    var _nt = array_length(panel.tiles);
    if (_nt > 0)
    {
        var _tw = (pan_x2 - pan_x1 - 60 - (_nt - 1) * 16) / _nt;
        for (var _i = 0; _i < _nt; _i++)
        {
            var _tx = pan_x1 + 30 + _i * (_tw + 16);
            draw_set_colour(make_colour_rgb(30, 38, 50));
            draw_roundrect_ext(_tx, _y, _tx + _tw, _y + 92, 10, 10, false);
            draw_set_colour(_green);
            draw_set_halign(fa_center);
            kd_title_text(_tx + _tw / 2, _y + 14, panel.tiles[_i][0], 2.4, 2.4, 0);
            draw_set_colour(_grey);
            draw_text(_tx + _tw / 2, _y + 62, panel.tiles[_i][1]);
            draw_set_halign(fa_left);
        }
        _y += 112;
    }

    // two-column list
    var _nc = array_length(panel.cols);
    if (_nc > 0)
    {
        var _half = ceil(_nc / 2);
        for (var _i = 0; _i < _nc; _i++)
        {
            var _col = _i div _half;
            var _row = _i mod _half;
            var _lx = pan_x1 + 40 + _col * 420;
            var _ly2 = _y + _row * 28;
            draw_set_colour(_green);
            draw_circle(_lx, _ly2 + 8, 3, false);
            draw_set_colour(c_white);
            draw_text(_lx + 14, _ly2, panel.cols[_i]);
        }
        _y += _half * 28;
    }

    // text lines ("## " = heading)
    for (var _i = 0; _i < array_length(panel.lines); _i++)
    {
        var _ln = panel.lines[_i];
        if (string_copy(_ln, 1, 3) == "## ")
        {
            draw_set_colour(_green);
            draw_text_transformed(pan_x1 + 30, _y, string_delete(_ln, 1, 3), 1.15, 1.15, 0);
            _y += 28;
        }
        else
        {
            draw_set_colour(c_white);
            draw_text(pan_x1 + 30, _y, _ln);
            _y += 24;
        }
    }

    draw_set_colour(_grey);
    draw_set_halign(fa_right);
    draw_text(pan_x2 - 24, pan_y2 - 34, "[E] / [Esc] / click to close");
    draw_set_halign(fa_left);
}

// ---------- settings panel (scr_kd_inv: kd_set_draw - same look as the CHARACTER menu) ----------
if (settings_open) kd_set_draw(_mx, _my);

// ---------- NPC dialogue box (scr_kd_dialog) ----------
kd_dlg_draw();

// ---------- emote wheel (hold Z, scr_kd_emote) ----------
kd_emote_wheel_draw();

// ---------- side panel tooltip: over the HUD, under the full-screen menus (scr_kd_sidebar) ----------
kd_sidebar_tooltip_draw(_mx, _my);

// ---------- Character Creator (scr_kd_ui) ----------
if (select_open && !is_undefined(cz_look)) kd_cz_draw(_mx, _my);

// ---------- skill tree (K) ----------
if (skills_open) kd_inv_draw(_mx, _my);     // CHARACTER menu: bag + skill tree tabs (scr_kd_inv)
if (pets_open)   kd_pets_panel_draw();
if (shop_open)   kd_shop_panel_draw();
if (wp_open)     kd_wp_draw(_mx, _my);     // weapon locker (scr_kd_ui)

// ---------- toasts (top centre) ----------
// (under the robot goal panel - it sits lower while the boss bar shows - so they never cover it)
var _ty = instance_exists(obj_room_gen) ? (instance_exists(obj_robot_boss) ? 146 : 82) : 90;
if (select_open || wp_open || pets_open || shop_open) _ty = 674;                   // a panel is open: toasts go under it
if (skills_open) _ty = 670;                                                        // (the Character window ends higher)
// an online duel: its window sits at the top centre - the toasts go under it (the request window is taller)
if (variable_global_exists("kd_net") && global.kd_net.on)
{
    var _dst = kd_duel().st;
    if (_dst == "invited") _ty = max(_ty, 330);
    else if (_dst == "on") _ty = max(_ty, 188);
    else if (_dst == "asked") _ty = max(_ty, 154);
}
for (var _i = 0; _i < array_length(global.kd_toasts); _i++)
{
    _ty += kd_toast_draw(global.kd_toasts[_i], 640, _ty) + 12;                     // inventory-style card (scr_kd_game)
}
draw_set_alpha(1);
draw_set_colour(c_white);


// ---------- circular aiming indicator (replaces the mouse cursor during gameplay) ----------
if (!global.ui_block)
{
    var _kick = 0;
    with (obj_gun)
    {
        if (equipped && visible) _kick = recoil;
    }
    // spr_crosshair (centred origin), drawn at 2x; the gun's recoil kicks it wider
    var _s = 2.5 + _kick * 0.25;
    if (!global.mouse_over_ui && !kd_touch_on()) draw_sprite_ext(spr_crosshair, 0, round(_mx), round(_my), _s, _s, 0, c_white, 1);
}
// ---------- touch controls: joystick + buttons (mobile / HTML5, F8 on PC - scr_kd_touch) ----------
if (!select_open && !settings_open && !wp_open && !global.kd_actmenu && !kd_touch_panel_open() && !kd_dlg_active()) kd_touch_draw();   // (hidden while someone talks: the talk box needs the room, and the controls are off then anyway)
kd_touch_ui_draw();        // MENU / BACK buttons + the MENU panel (touch only - scr_kd_touch)
kd_touch_marks_draw();     // (a ring under each finger - scr_kd_touch)
// ---------- arrow pointer: a click here goes to the UI, not the gun ----------
if ((global.ui_block || global.mouse_over_ui) && !kd_touch_on())     // (no pointer on phones: a finger needs none)
{
    draw_sprite_ext(spr_cursor, 0, round(_mx), round(_my), 2, 2, 0, c_white, 1);
}

// KD Lobby intro: the bars slide out over the HUD
if (kd_intro_active() && !select_open) kd_intro_draw_gui();
// boss intro banner (scr_kd_boss_intro) over everything
kd_boss_intro_draw_gui();
if (room == rm_lobby && variable_global_exists("kd_lobby_warn")) kd_spawn_warn_gui(global.kd_lobby_warn);   // off-screen arrows to lobby spawns

// phone held upright: ask to turn it sideways (scr_kd_window)
kd_rotate_hint_draw();
