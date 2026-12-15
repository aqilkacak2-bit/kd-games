/// obj_portal - Draw: a green glow behind, the swirl, spins faster and flares while pulling you in
var _k = used ? min(1, warp_t / 24) : 0;
gpu_set_blendmode(bm_add);
var _pl = 0.7 + 0.3 * sin(t * 0.08) + _k;
draw_set_alpha(0.18 * _pl);
draw_circle_colour(x, y - 22, 34 + 20 * _k, open ? make_colour_rgb(70, 200, 255) : make_colour_rgb(160, 40, 50), c_black, false);
draw_set_alpha(1);
gpu_set_blendmode(bm_normal);
// locked: frozen, grey and dim, with a red lock glow. Open: swirls and glows green.
// the WORMHOLE (spr_fx_wormhole): a swirling ring standing on the floor, spinning faster as it pulls you in
image_speed = 0;
if (open) wh_f = (wh_f + (1 + 3 * _k) * sprite_get_speed(spr_fx_wormhole) / game_get_speed(gamespeed_fps)) mod sprite_get_number(spr_fx_wormhole);
var _pc = open ? c_white : make_colour_rgb(110, 110, 130);
var _ws = 0.85 * (1 + 0.3 * _k);
draw_sprite_ext(spr_fx_wormhole, floor(wh_f), x, y, _ws, _ws, 0, _pc, open ? 1 : 0.6);
// "PORTAL" hint when you are close
if (!used && instance_exists(obj_player) && point_distance(obj_player.x, obj_player.y, x, y) < 70)
{
    draw_set_font(KD_FONT_TEXT);
    draw_set_halign(fa_center);
    draw_set_valign(fa_bottom);
    draw_set_colour(c_black);
    var _hint = "next room";
    if (!open && instance_exists(obj_room_gen)) _hint = "locked - destroy " + string(max(0, obj_room_gen.kill_goal - global.kd_gen_kills)) + " more robots";
    draw_text_transformed(x + 1, y - 50, _hint, 0.5, 0.5, 0);
    draw_set_colour(open ? make_colour_rgb(160, 255, 120) : make_colour_rgb(255, 130, 120));
    draw_text_transformed(x, y - 51, _hint, 0.5, 0.5, 0);
    draw_set_halign(fa_left);
    draw_set_valign(fa_top);
    draw_set_colour(c_white);
}