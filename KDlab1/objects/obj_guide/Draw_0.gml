/// obj_guide - Draw: BYTE bobbing, a soft purple glow under it, a tiny thruster flicker, a hop when you do well -
/// and its FACE on the screen, drawn in code so it can change expression:
///   wow    (just arrived)          big eyes, little "o" mouth
///   idle                           eyes + smile, blinks now and then
///   talk   (BYTE is typing a line) the mouth opens and closes
///   think  (waiting a while)       eyes glance up, flat mouth, "..." above its head
///   happy  (you did the task)      ^ ^ eyes, big grin, pink cheeks
var _bob = sin(t / 18) * 2;
var _hp  = sin(happy * pi);                              // 0 -> 1 -> 0 over the hop
var _xs  = facing * (1 + 0.18 * _hp), _ys = 1 - 0.14 * _hp;
var _dy  = _bob - _hp * 6;
var _ox  = round(x), _oy = round(y + _dy);
// glow
gpu_set_blendmode(bm_add);
draw_set_alpha(alpha);
draw_circle_colour(x, y + 10 + _dy, 18, merge_colour(c_black, make_colour_rgb(150, 90, 255), 0.35), c_black, false);
// thruster: a couple of flickering pixels under it
draw_set_colour(choose(make_colour_rgb(120, 220, 255), make_colour_rgb(200, 140, 255)));
draw_rectangle(x - 1, y + 16 + _dy, x, y + 17 + _dy + irandom(2), false);
draw_set_alpha(1);
gpu_set_blendmode(bm_normal);
draw_sprite_ext(sprite_index, 0, _ox, _oy, _xs, _ys, 0, c_white, alpha);

// ---------- the face ----------
// which expression?
var _mode = "idle";
if (age < 50) _mode = "wow";
if (kd_tut_active() && global.kd_tut.started && global.kd_tut.wait <= 0 && global.kd_tut.t > 360) _mode = "think";
if (kd_dlg_active() && global.kd_dlg.name == "BYTE")
    _mode = (global.kd_dlg.shown < string_length(global.kd_dlg.lines[global.kd_dlg.i])) ? "talk" : "idle";
if (kd_tip_active() && global.kd_tip.t < 50) _mode = "talk";              // it just flew in with a tip: chatting
if (happy > 0 || leaving) _mode = "happy";

// a pixel on the face: (sprite x, sprite y, w, h) -> the world, following the facing / squash (origin 16, 16)
var _px = function(_ox, _oy, _xs, _ys, _sx, _sy, _w, _h)
{
    var _a = _ox + (_sx - 16) * _xs, _b = _ox + (_sx + _w - 16) * _xs;
    var _c = _oy + (_sy - 16) * _ys, _d = _oy + (_sy + _h - 16) * _ys;
    draw_rectangle(min(_a, _b), min(_c, _d), max(_a, _b) - 1, max(_c, _d) - 1, false);
};
var _eye = make_colour_rgb(232, 255, 253);
draw_set_alpha(alpha);
// a faint screen glow behind the face
gpu_set_blendmode(bm_add);
draw_circle_colour(_ox + (15 - 16) * _xs, _oy + (11 - 16) * _ys, 7, merge_colour(c_black, make_colour_rgb(90, 220, 255), 0.18), c_black, false);
gpu_set_blendmode(bm_normal);
draw_set_colour(_eye);
switch (_mode)
{
    case "wow":
        _px(_ox, _oy, _xs, _ys, 10, 8, 3, 5);  _px(_ox, _oy, _xs, _ys, 17, 8, 3, 5);       // big eyes
        _px(_ox, _oy, _xs, _ys, 14, 14, 2, 2);                                              // "o"
        break;
    case "talk":
        _px(_ox, _oy, _xs, _ys, 11, 9, 2, 4);  _px(_ox, _oy, _xs, _ys, 17, 9, 2, 4);
        if ((age div 5) mod 2 == 0) _px(_ox, _oy, _xs, _ys, 14, 14, 2, 2);                  // open
        else                        _px(_ox, _oy, _xs, _ys, 13, 15, 4, 1);                  // closed
        break;
    case "think":
        _px(_ox, _oy, _xs, _ys, 12, 9, 2, 2);  _px(_ox, _oy, _xs, _ys, 18, 9, 2, 2);       // glancing up
        _px(_ox, _oy, _xs, _ys, 14, 15, 3, 1);                                              // hmm
        // "..." over its head
        for (var i = 0; i < 3; i++) if ((age div 15) mod 4 > i) draw_rectangle(_ox - 4 + i * 4, _oy - 24, _ox - 3 + i * 4, _oy - 23, false);
        break;
    case "happy":
        // ^ ^
        _px(_ox, _oy, _xs, _ys, 10, 10, 1, 1); _px(_ox, _oy, _xs, _ys, 11, 9, 2, 1); _px(_ox, _oy, _xs, _ys, 13, 10, 1, 1);
        _px(_ox, _oy, _xs, _ys, 16, 10, 1, 1); _px(_ox, _oy, _xs, _ys, 17, 9, 2, 1); _px(_ox, _oy, _xs, _ys, 19, 10, 1, 1);
        _px(_ox, _oy, _xs, _ys, 13, 14, 4, 1); _px(_ox, _oy, _xs, _ys, 14, 15, 2, 1);       // big grin
        draw_set_colour(make_colour_rgb(255, 120, 200));                                    // cheeks
        _px(_ox, _oy, _xs, _ys, 10, 13, 1, 1); _px(_ox, _oy, _xs, _ys, 19, 13, 1, 1);
        break;
    default:   // idle: eyes (with a blink every few seconds) + a small smile
        if ((age mod 190) < 6) { _px(_ox, _oy, _xs, _ys, 11, 11, 2, 1); _px(_ox, _oy, _xs, _ys, 17, 11, 2, 1); }
        else                   { _px(_ox, _oy, _xs, _ys, 11, 9, 2, 4);  _px(_ox, _oy, _xs, _ys, 17, 9, 2, 4); }
        _px(_ox, _oy, _xs, _ys, 13, 14, 1, 1); _px(_ox, _oy, _xs, _ys, 16, 14, 1, 1); _px(_ox, _oy, _xs, _ys, 14, 15, 2, 1);
        break;
}
draw_set_alpha(1);

// sparkles while it cheers
if (happy > 0.2)
{
    draw_set_colour(make_colour_rgb(255, 230, 140));
    for (var i = 0; i < 4; i++)
    {
        var _a = i * 90 + t * 6, _r = 14 + (1 - happy) * 12;
        var _sx = x + lengthdir_x(_r, _a), _sy = y + _dy + lengthdir_y(_r, _a);
        draw_rectangle(_sx, _sy - 1, _sx, _sy + 1, false);
        draw_rectangle(_sx - 1, _sy, _sx + 1, _sy, false);
    }
}
draw_set_colour(c_white);
