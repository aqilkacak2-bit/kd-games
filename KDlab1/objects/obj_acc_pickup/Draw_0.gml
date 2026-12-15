/// obj_acc_pickup - Draw: a glow in its rarity colour, the accessory (in its tint) bobbing, and its attributes when you are close
var _d   = kd_custom_data();
var _spr = _d.acc_spr[item.acc];
var _rar = kd_gear_rarity()[item.rarity];
var _bob = sin(t / 14) * 2;
gpu_set_blendmode(bm_add);
draw_set_alpha(0.25 + 0.1 * sin(t / 9) + 0.05 * item.rarity);
draw_circle_colour(x, y - 12 + _bob, 14 + 3 * item.rarity, _rar.col, c_black, false);
draw_set_alpha(1);
gpu_set_blendmode(bm_normal);
// Legendary: little sparkles rising
if (item.rarity >= 3)
{
    draw_set_colour(_rar.col);
    for (var s = 0; s < 3; s++)
    {
        var _st = (t + s * 20) mod 60;                                  // each rises for 1 s, then starts again
        draw_set_alpha(1 - _st / 60);
        var _sx = x + sin(s * 2.1 + t / 30) * 9, _sy = y - 4 - _st * 0.4;
        draw_rectangle(_sx, _sy - 1, _sx, _sy + 1, false);
        draw_rectangle(_sx - 1, _sy, _sx + 1, _sy, false);
    }
    draw_set_alpha(1);
    draw_set_colour(c_white);
}
// the art is drawn on the 32x32 head template: centre its visible box on the pickup
var _bl = sprite_get_bbox_left(_spr), _br = sprite_get_bbox_right(_spr);
var _bt = sprite_get_bbox_top(_spr),  _bb = sprite_get_bbox_bottom(_spr);
var _dx = x - ((_bl + _br + 1) / 2 - sprite_get_xoffset(_spr));
var _dy = y - 12 + _bob - ((_bt + _bb + 1) / 2 - sprite_get_yoffset(_spr));
gpu_set_fog(true, (item.rarity == 0) ? c_white : _rar.col, 0, 1);      // an outline in its rarity colour (white = Common)
var _ol = 0.6 + 0.3 * sin(t / 9);
draw_sprite_ext(_spr, 0, round(_dx) - 1, round(_dy), 1, 1, 0, c_white, _ol);
draw_sprite_ext(_spr, 0, round(_dx) + 1, round(_dy), 1, 1, 0, c_white, _ol);
draw_sprite_ext(_spr, 0, round(_dx), round(_dy) - 1, 1, 1, 0, c_white, _ol);
draw_sprite_ext(_spr, 0, round(_dx), round(_dy) + 1, 1, 1, 0, c_white, _ol);
gpu_set_fog(false, c_white, 0, 0);
draw_sprite_ext(_spr, 0, round(_dx), round(_dy), 1, 1, 0, _d.acc_cols[item.tint], 1);
if (near)
{
    // the name in its rarity colour, then one line per attribute, then what it replaces
    var _lines = [[ "E: wear " + kd_gear_name(item), _rar.col ]];
    for (var k = 0; k < array_length(item.stats); k++) array_push(_lines, [ kd_gear_stat_text(item.stats[k]), kd_stat_colour(item.stats[k].stat) ]);   // damage red, speed blue, health green...
    var _cur = kd_equip_get(kd_gear_slot(item.acc));
    if (is_struct(_cur)) array_push(_lines, [ "(swaps your " + kd_gear_name(_cur) + ")", make_colour_rgb(160, 168, 180) ]);
    draw_set_font(KD_FONT_TEXT);
    draw_set_halign(fa_center);
    draw_set_valign(fa_bottom);
    var _n = array_length(_lines);
    for (var i = 0; i < _n; i++)
    {
        var _ly = y - 34 - (_n - 1 - i) * 8;
        draw_set_colour(c_black);
        draw_text_transformed(x + 1, _ly + 1, _lines[i][0], 0.45, 0.45, 0);
        draw_set_colour(_lines[i][1]);
        draw_text_transformed(x, _ly, _lines[i][0], 0.45, 0.45, 0);
    }
    draw_set_halign(fa_left);
    draw_set_valign(fa_top);
    draw_set_colour(c_white);
}
