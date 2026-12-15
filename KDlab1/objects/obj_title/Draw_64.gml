/// obj_title - Draw GUI  (the Kracked Games art is the whole background; it already has the logo)
var _green = make_colour_rgb(64, 226, 110);
var _dark  = make_colour_rgb(18, 22, 30);
var _grey  = make_colour_rgb(160, 168, 180);
draw_set_font(KD_FONT_TEXT);
draw_set_valign(fa_top);

// ---------- the art: still (no zoom), scaled once so it just fills the screen ----------
var _bw = sprite_get_bbox_right(spr_title_art) + 1, _bh = sprite_get_bbox_bottom(spr_title_art) + 1;
var _zs = max(1280 / _bw, 720 / _bh);
draw_sprite_ext(spr_title_art, 0, 640 - _bw * _zs / 2, 360 - _bh * _zs / 2, _zs, _zs, 0, c_white, 1);


// ---------- fire: a hot glow along the bottom + embers rising ----------
gpu_set_blendmode(bm_add);
var _heat = 0.22 + 0.06 * sin(t * 0.09) + 0.04 * sin(t * 0.23);
draw_set_alpha(_heat);
draw_rectangle_colour(0, 560, 1280, 720, c_black, c_black, make_colour_rgb(255, 110, 30), make_colour_rgb(255, 110, 30), false);
draw_set_alpha(1);
for (var _i = 0; _i < array_length(embers); _i++)
{
    var _e = embers[_i];
    var _k = _e.life / _e.max_life;                                   // 1 = just lit, 0 = burnt out
    var _c = merge_colour(make_colour_rgb(200, 40, 20), merge_colour(make_colour_rgb(255, 150, 40), make_colour_rgb(255, 240, 160), _k), min(1, _k * 1.6));
    var _sz = _e.size * (0.5 + 0.5 * _k);
    draw_set_alpha(min(1, _k * 1.5) * (0.7 + 0.3 * sin((t + _e.ph) * 0.5)));
    draw_set_colour(_c);
    draw_rectangle(_e.x - _sz, _e.y - _sz, _e.x + _sz, _e.y + _sz, false);
    draw_set_alpha(0.25 * _k);
    draw_circle(_e.x, _e.y, _sz * 3, false);                          // its glow
}
draw_set_alpha(1);
gpu_set_blendmode(bm_normal);

// ---------- menu: chunky orange pill buttons (pixel style), white text with a dark red outline.
//      Selected: brighter, slides out to the right with a bounce (menu_sc spring) and gets a soft glow. ----------
var _labels = ["SINGLEPLAYER", "MULTIPLAYER", "CONTROLS", "QUIT GAME"];
draw_set_font(kd_font_get("pixeled.ttf", 7.5, fnt_name_2));            // 10 px, drawn at 2x = crisp
draw_set_halign(fa_left);
draw_set_valign(fa_middle);
for (var _i = 0; _i < array_length(menu); _i++)
{
    var _r  = kd_title_btn_rect(_i);
    var _on = (_i == sel);
    var _pop = (menu_sc[_i] - 2) / 0.5;                                    // 0 = resting, 1 = fully popped out
    var _tw = kd_block_width(_labels[_i], 3);
    var _x1 = _r[0] + 18 * _pop, _x2 = _x1 + _tw + 44;
    var _y1 = _r[1], _y2 = _r[3], _ty = (_y1 + _y2) / 2;
    kd_title_pill(_x1, _y1, _x2, _y2, _on);
    kd_block_text(round(_x1 + 22), round(_ty) - 1, _labels[_i], 3, c_white, _on ? make_colour_rgb(255, 236, 190) : make_colour_rgb(255, 222, 200), 2, make_colour_rgb(120, 26, 34));
}
draw_set_valign(fa_top);
draw_set_colour(_grey);
draw_text_transformed(70, 690, "W / S or arrows   -   ENTER or click", 0.75, 0.75, 0);
// ---------- controls panel ----------
if (show_controls)
{
    draw_set_alpha(0.6);
    draw_set_colour(c_black);
    draw_rectangle(0, 0, 1280, 720, false);
    draw_set_alpha(0.97);
    draw_set_colour(_dark);
    draw_roundrect_ext(240, 40, 1040, 690, 16, 16, false);
    draw_set_alpha(1);
    draw_set_colour(_green);
    draw_roundrect_ext(240, 40, 1040, 690, 16, 16, true);
    kd_title_text(270, 56, "Controls", 2, 2, 0);
    var _rows = [
        ["A / D  or  arrows", "Walk   (hold SHIFT to run)"],
        ["SPACE", "Jump"],
        ["W / S", "Climb stairs / reel the grapple rope in and out"],
        ["R", "Dash"],
        ["E", "Use a station / go through a door"],
        ["MOUSE + LEFT CLICK", "Aim and shoot / swing"],
        ["1 - 9, 0, -, =", "Pick one of the 12 weapons"],
        ["MOUSE WHEEL", "Next / previous weapon"],
        ["Q", "Holster or draw your weapon"],
        ["F", "Shield dome - blocks explosions (8 s cooldown)"],
        ["H", "Heal 40 HP (10 s cooldown)"],
        ["G", "Throw a grenade at the mouse (find more in boxes)"],
        ["M", "Lab map: corner / big / minimise"],
        ["K", "Skill tree: spend chips on upgrades and trails"], ["TAB", "Weapon locker: see every weapon and pick one"],
        ["SPACE (hold)", "Fly with the jetpack (unlock it in the skill tree)"],
        ["T  or  ENTER", "Chat"],
        ["F2", "Change the screen shader"]
    ];
    for (var _r = 0; _r < array_length(_rows); _r++)
    {
        draw_set_colour(_green);
        draw_text(280, 104 + _r * 31, _rows[_r][0]);
        draw_set_colour(c_white);
        draw_text(560, 104 + _r * 31, _rows[_r][1]);
    }
    draw_set_colour(_grey);
    draw_set_halign(fa_right);
    draw_text(1016, 656, "click or ESC to go back");
    draw_set_halign(fa_left);
}

// the TOUCH CONTROLS on / off button (top right; shown everywhere - some web exports don't say they're a browser)
{
    var _tr = kd_touch_toggle_rect(), _ton = kd_touch_on();
    draw_set_font(KD_FONT_TEXT);
    draw_set_alpha(0.75);
    draw_set_colour(_ton ? make_colour_rgb(30, 110, 100) : c_black);
    draw_rectangle(_tr[0], _tr[1], _tr[2], _tr[3], false);
    draw_set_alpha(1);
    draw_set_colour(_ton ? make_colour_rgb(78, 214, 200) : _grey);
    draw_rectangle(_tr[0], _tr[1], _tr[2], _tr[3], true);
    draw_set_halign(fa_center);
    draw_set_valign(fa_middle);
    draw_set_colour(c_white);
    draw_text_transformed((_tr[0] + _tr[2]) / 2, (_tr[1] + _tr[3]) / 2 + 1, "TOUCH CONTROLS: " + (_ton ? "ON" : "OFF"), 0.8, 0.8, 0);
    draw_set_halign(fa_left);
    draw_set_valign(fa_top);
}

// fade to black on START
if (fade > 0)
{
    draw_set_alpha(fade);
    draw_set_colour(c_black);
    draw_rectangle(0, 0, 1280, 720, false);
}
draw_set_alpha(1);
draw_set_colour(c_white);

// phone held upright: ask to turn it sideways (scr_kd_window)
kd_touch_marks_draw();     // (touch screens: a ring under each finger - scr_kd_touch)
kd_rotate_hint_draw();
