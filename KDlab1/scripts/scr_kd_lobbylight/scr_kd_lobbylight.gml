/// KD LOBBY lighting (after pixelcore's method: light is computed over flat art, not painted in).
///   kd_lobby_light_base()   after the building is drawn: multiplies the art by a LIGHT MAP - a dim night ambient,
///                           contact shadows under every floor slab and in the corners, and stepped pools of light
///                           from every source in kd_lobby_lights() (round pools, or cones from the ceiling bars)
///   kd_lobby_light_glow(_t) at the very end: soft halos round the sources (bloom), shafts through the big window,
///                           haze in the city, a faint warm bounce off the street
/// The light map is built once into a surface (rebuilt if the surface is lost).

#macro KD_LL_AMB_R 118      // the night ambient the art is multiplied down to (0-255 per channel)
#macro KD_LL_AMB_G 122
#macro KD_LL_AMB_B 156

/// a vertical gradient band (colour _c, alpha _a1 at the top -> _a2 at the bottom)
function kd_ll_vgrad(_x1, _y1, _x2, _y2, _c, _a1, _a2)
{
    draw_primitive_begin(pr_trianglestrip);
    draw_vertex_colour(_x1, _y1, _c, _a1); draw_vertex_colour(_x2, _y1, _c, _a1);
    draw_vertex_colour(_x1, _y2, _c, _a2); draw_vertex_colour(_x2, _y2, _c, _a2);
    draw_primitive_end();
}
/// a horizontal gradient band (alpha _a1 at the left -> _a2 at the right)
function kd_ll_hgrad(_x1, _y1, _x2, _y2, _c, _a1, _a2)
{
    draw_primitive_begin(pr_trianglestrip);
    draw_vertex_colour(_x1, _y1, _c, _a1); draw_vertex_colour(_x1, _y2, _c, _a1);
    draw_vertex_colour(_x2, _y1, _c, _a2); draw_vertex_colour(_x2, _y2, _c, _a2);
    draw_primitive_end();
}
/// one stepped pool: _steps rings, each adding a share of the light (pixel-art light steps, not a smooth blur)
function kd_ll_pool(_x, _y, _r, _c, _k, _steps)
{
    draw_set_colour(_c);
    for (var _s = 0; _s < _steps; _s++)
    {
        draw_set_alpha(_k * 0.3);
        draw_circle(_x, _y, max(2, round(_r * (1 - _s / _steps))), false);
    }
}
/// a stepped cone (a ceiling light shining down): nested fans, narrower and shorter each step
function kd_ll_cone(_x, _y, _r, _dir, _wid, _c, _k, _steps)
{
    draw_set_colour(_c);
    for (var _s = 0; _s < _steps; _s++)
    {
        var _f = 1 - _s / _steps, _len = _r * _f, _h = _wid * 0.5 * (0.55 + 0.45 * _f);
        draw_set_alpha(_k * 0.28);
        draw_primitive_begin(pr_trianglelist);
        for (var _a = -_h; _a < _h; _a += 10)
        {
            var _b = min(_h, _a + 10);
            draw_vertex(_x, _y);
            draw_vertex(_x + lengthdir_x(_len, _dir + _a), _y + lengthdir_y(_len, _dir + _a));
            draw_vertex(_x + lengthdir_x(_len, _dir + _b), _y + lengthdir_y(_len, _dir + _b));
        }
        draw_primitive_end();
        draw_set_colour(_c); draw_set_alpha(_k * 0.25); draw_rectangle(_x - 9, _y - 1, _x + 9, _y + 1, false);   // the bar itself
    }
}

/// the floor slabs of the lobby (x1, x2, top y) - the same as kd_lobby_build
function kd_ll_slabs() { return [[36, 386, 284], [414, 846, 284], [36, 192, 154], [570, 846, 154]]; }

function kd_ll_build_map()
{
    var _w = room_width, _h = room_height;
    if (!variable_global_exists("kd_ll_map") || !surface_exists(global.kd_ll_map)) global.kd_ll_map = surface_create(_w, _h);
    surface_set_target(global.kd_ll_map);
    draw_clear(make_colour_rgb(KD_LL_AMB_R, KD_LL_AMB_G, KD_LL_AMB_B));
    // the window lets the city's own light in: brighter, cooler
    draw_set_alpha(1); draw_set_colour(make_colour_rgb(225, 232, 250));
    draw_rectangle(KD_LA_WX1, KD_LA_WY1, KD_LA_WX2 - 1, KD_LA_WY2 - 1, false);
    // ---- shadows (drawn dark, normal blend)
    var _sh = make_colour_rgb(20, 18, 40);
    kd_ll_vgrad(0, 34, _w, 58, _sh, 0.55, 0);                         // under the roof
    var _sl = kd_ll_slabs();
    for (var _i = 0; _i < array_length(_sl); _i++)
    {
        var _s = _sl[_i];
        kd_ll_vgrad(_s[0], _s[2] + 10, _s[1], _s[2] + 34, _sh, 0.6, 0);  // contact shadow cast down by the slab
        kd_ll_vgrad(_s[0], _s[2] - 8, _s[1], _s[2], _sh, 0, 0.25);       // a little occlusion where the floor meets the wall
    }
    kd_ll_vgrad(0, 404, _w, 432, _sh, 0, 0.35);                       // the street floor's corner
    kd_ll_hgrad(30, 34, 58, 432, _sh, 0.45, 0);                       // the outer walls' inner corners
    kd_ll_hgrad(818, 34, 846, 432, _sh, 0, 0.45);
    kd_ll_hgrad(KD_LA_WX1 - 14, 34, KD_LA_WX1, 432, _sh, 0, 0.3);     // the window frame's reveal
    kd_ll_hgrad(KD_LA_WX2, 34, KD_LA_WX2 + 14, 432, _sh, 0.3, 0);
    // under the stairs (the big stairs to the street, the top-left stairs)
    draw_set_colour(_sh); draw_set_alpha(0.3);
    draw_triangle(472, 432, 662, 432, 662, 296, false);
    draw_triangle(190, 284, 322, 284, 190, 166, false);
    // ---- light (added on)
    gpu_set_blendmode(bm_add);
    var _ll = kd_lobby_lights();
    for (var _i = 0; _i < array_length(_ll); _i++)
    {
        var _l = _ll[_i], _c = kd_la_c(_l[3]);
        if (_l[6] < 360) kd_ll_cone(_l[0], _l[1], _l[2], _l[5], _l[6], _c, _l[4], 4);
        else kd_ll_pool(_l[0], _l[1], _l[2] * ((_l[2] > 200) ? 1 : 0.9), _c, _l[4] * ((_l[2] > 200) ? 0.35 : 1), (_l[2] > 200) ? 3 : 4);
    }
    // light pooling on the floors right below the ceiling bars (the cones land)
    for (var _i = 0; _i < array_length(_ll); _i++)
    {
        var _l = _ll[_i];
        if (_l[6] >= 360) continue;
        var _fy = (_l[1] < 154) ? 154 : ((_l[1] < 284) ? 284 : 432);
        draw_set_colour(kd_la_c(_l[3])); draw_set_alpha(0.22 * _l[4]);
        draw_ellipse(_l[0] - 34, _fy - 5, _l[0] + 34, _fy + 3, false);
    }
    gpu_set_blendmode(bm_normal);
    draw_set_alpha(1);
    surface_reset_target();
}

/// after the building: multiply the art by the light map
function kd_lobby_light_base()
{
    if (!variable_global_exists("kd_ll_map") || !surface_exists(global.kd_ll_map)) kd_ll_build_map();
    gpu_set_blendmode_ext(bm_dest_colour, bm_zero);
    draw_surface(global.kd_ll_map, 0, 0);
    gpu_set_blendmode(bm_normal);
}

/// at the end: bloom round the sources, window shafts, city haze, warm street bounce
function kd_lobby_light_glow(_t)
{
    // haze over the far city (thicker low down, where the air is), drawn first so the glows sit on it
    kd_ll_vgrad(KD_LA_WX1, 200, KD_LA_WX2, KD_LA_WY2, make_colour_rgb(70, 100, 150), 0, 0.22);
    gpu_set_blendmode(bm_add);
    // shafts of city light falling in through the window, slanting, slowly breathing
    var _sc = make_colour_rgb(90, 140, 190);
    for (var _i = 0; _i < 3; _i++)
    {
        var _x = KD_LA_WX1 + 40 + _i * 100, _a = 0.05 + 0.02 * sin(_t * 0.7 + _i * 2);
        draw_primitive_begin(pr_trianglestrip);
        draw_vertex_colour(_x, 42, _sc, _a);           draw_vertex_colour(_x + 34, 42, _sc, _a);
        draw_vertex_colour(_x - 70, 430, _sc, 0);       draw_vertex_colour(_x - 10, 430, _sc, 0);
        draw_primitive_end();
    }
    // bloom: a soft halo round every round source (the lanterns breathe with their flame)
    var _ll = kd_lobby_lights();
    for (var _i = 0; _i < array_length(_ll); _i++)
    {
        var _l = _ll[_i];
        if (_l[6] < 360 || _l[2] > 200) continue;
        var _c = kd_la_c(_l[3]), _fl = (_l[3] == 0xff7a30) ? (0.8 + 0.2 * sin(_t * 5 + _i * 1.7)) : 1;
        draw_set_alpha(0.13 * _l[4] * _fl);
        draw_circle_colour(_l[0], _l[1], round(_l[2] * 0.42), _c, c_black, false);
    }
    // ceiling bars: a bright core and a short down-glow
    for (var _i = 0; _i < array_length(_ll); _i++)
    {
        var _l = _ll[_i];
        if (_l[6] >= 360) continue;
        draw_set_alpha(0.35); draw_set_colour(kd_la_c(_l[3]));
        draw_rectangle(_l[0] - 10, _l[1] - 1, _l[0] + 10, _l[1], false);
        kd_ll_vgrad(_l[0] - 14, _l[1], _l[0] + 14, _l[1] + 26, kd_la_c(_l[3]), 0.12, 0);
    }
    // warm bounce off the wet street (the mamak and the runcit spill onto it)
    kd_ll_vgrad(110, 418, 320, 432, make_colour_rgb(255, 120, 160), 0, 0.12);
    kd_ll_vgrad(680, 418, 800, 432, make_colour_rgb(255, 180, 80), 0, 0.12);
    gpu_set_blendmode(bm_normal);
    draw_set_alpha(1);
}
