/// scr_kd_light - directional glowing lights that light up the characters
///
/// HOW TO USE
///   Drop obj_light into a room. Set its variables in the room editor (double-click it -> Variables):
///     light_colour     the colour of the light
///     light_dir        which way it shines (0 = right, 90 = up, 180 = left, 270 = down)
///     light_cone       how wide the beam is in degrees (360 = a round lamp that shines everywhere)
///     light_range      how far it reaches (world pixels)
///     light_intensity  brightness (1 = normal, 1.5 = strong)
///   The light layer (obj_light_layer) appears by itself in any room that has a light.
///
/// WHAT IT DOES
///   1) Light layer: the room is darkened to the ambient colour, and every light adds its cone back in,
///      so whatever stands inside a beam (characters, tiles, everything) is lit in the light's colour.
///   2) Rim light: a character standing in a beam gets a glowing edge on the side facing the light and
///      a soft tint, so it really looks lit from that direction (kd_light_rim_* below, used by obj_player,
///      obj_kd_npc and the person enemies in obj_enemy).
/// Lights shine through walls (no shadows) - keep that in mind when placing them.

#macro KD_LIGHT_AMBIENT     make_colour_rgb(178, 172, 206)    // how dark the room gets around the lights (c_white = no darkening)
#macro KD_LIGHT_RIM         0.75                              // strength of the glowing edge on characters
#macro KD_LIGHT_TINT        0.22                              // strength of the colour tint on the lit character

/// the strongest light on a point: { k : 0..1 strength, col : colour, dx, dy : one pixel toward the light }
function kd_light_at(_px, _py)
{
    var _best = { k : 0, col : c_white, dx : 0, dy : 0 };
    with (obj_light)
    {
        var _d = point_distance(x, y, _px, _py);
        if (_d >= light_range) continue;
        var _toward = point_direction(x, y, _px, _py);
        var _off = abs(angle_difference(_toward, light_dir));
        var _half = light_cone / 2;
        if (light_cone < 360 && _off > _half) continue;
        var _k = (1 - _d / light_range);
        if (light_cone < 360) _k *= sqrt(1 - _off / max(1, _half));
        _k = clamp(_k * light_intensity, 0, 1);
        if (_k > _best.k)
        {
            _best.k   = _k;
            _best.col = light_colour;
            _best.dx  = -lengthdir_x(1, _toward);          // one pixel back toward the light
            _best.dy  = -lengthdir_y(1, _toward);
        }
    }
    // the KD Lobby: its neon signs, lanterns and ceiling lights are painted into the art, so they light the characters from this list
    if (room == rm_lobby)
    {
        var _ll = kd_lobby_lights();
        for (var _i = 0; _i < array_length(_ll); _i++)
        {
            var _l = _ll[_i];
            var _d = point_distance(_l[0], _l[1], _px, _py);
            if (_d >= _l[2]) continue;
            var _toward = point_direction(_l[0], _l[1], _px, _py);
            var _k = 1 - _d / _l[2];
            if (_l[6] < 360)
            {
                var _off = abs(angle_difference(_toward, _l[5])), _half = _l[6] / 2;
                if (_off > _half) continue;
                _k *= sqrt(1 - _off / max(1, _half));
            }
            _k = clamp(_k * _l[4], 0, 1);
            if (_k > _best.k)
            {
                _best.k   = _k;
                _best.col = kd_la_c(_l[3]);
                _best.dx  = -lengthdir_x(1, _toward);
                _best.dy  = -lengthdir_y(1, _toward);
            }
        }
    }
    return _best;
}

/// KD Lobby lights: [x, y, range, colour 0xRRGGBB, intensity, direction, cone] (cone 360 = shines all round)
function kd_lobby_lights()
{
    static _l = [
        [126, 208,  90, 0x48d8f0, 0.9, 0, 360], [225,  90,  80, 0xff4fd8, 0.8, 0, 360], [319, 150,  80, 0x3ff0e0, 0.8, 0, 360],   // KOPI, batik panels
        [269,  78,  60, 0x5aff8a, 0.6, 0, 360], [221, 334, 120, 0xff50c8, 1.0, 0, 360], [710,  77,  80, 0xffa030, 0.8, 0, 360],   // <KD/>, MAMAK, STESEN
        [735, 203,  90, 0x48b8f0, 0.8, 0, 360], [746, 331, 110, 0xffb040, 0.9, 0, 360], [829, 355,  60, 0x48d8f0, 0.6, 0, 360],   // LOBI, RUNCIT, KAUNTER
        [764, 110,  70, 0x4a8aff, 0.6, 0, 360], [790, 116,  70, 0xffd090, 0.7, 0, 360], [321, 404,  50, 0xd0f0ff, 0.5, 0, 360],   // TV, lamp, fridge
        [739, 237,  60, 0x48d8f0, 0.5, 0, 360],                                                                                      // info screen
        [300,  74,  60, 0xff7a30, 0.8, 0, 360], [328,  70,  60, 0xff7a30, 0.8, 0, 360], [358,  74,  60, 0xff7a30, 0.8, 0, 360],   // lanterns
        [ 72, 336,  60, 0xff7a30, 0.8, 0, 360], [110, 336,  60, 0xff7a30, 0.8, 0, 360], [358, 332,  60, 0xff7a30, 0.8, 0, 360],
        [430, 334,  60, 0xff7a30, 0.8, 0, 360], [300, 364,  55, 0xff7a30, 0.8, 0, 360],
        [109,  52, 112, 0x9af0ff, 0.7, 270, 60], [755,  52, 112, 0x9af0ff, 0.7, 270, 60],                                         // ceiling light bars (down cones)
        [109, 174, 120, 0x9af0ff, 0.7, 270, 60], [263, 174, 120, 0x9af0ff, 0.7, 270, 60], [729, 174, 120, 0x9af0ff, 0.7, 270, 60],
        [109, 310, 132, 0x9af0ff, 0.7, 270, 60], [249, 310, 132, 0x9af0ff, 0.7, 270, 60], [749, 310, 132, 0x9af0ff, 0.7, 270, 60],
        [500, 230, 260, 0x5aa0c0, 0.45, 0, 360],                                                                                     // city glow through the big window
    ];
    return _l;
}

// ---------------------------------------------------------------- rim light on characters
// Use them round a character's normal draw call:
//     var _rl = kd_light_rim_begin(x, y - 14);    // BEFORE: the glowing edge (only shows round the outline)
//     if (_rl.k > 0) kd_draw(x + _rl.dx, y + _rl.dy, ...);      (inside: draws the character's silhouette)
//     kd_light_rim_end();
//     ...the normal kd_draw...
//     if (kd_light_tint_begin(_rl)) { kd_draw(...same as normal...); kd_light_rim_end(); }   // AFTER: the tint
/// sets up the edge pass: returns the light (k = 0: no light here, skip the extra draw)
function kd_light_rim_begin(_px, _py)
{
    if (!instance_exists(obj_light) && room != rm_lobby) return { k : 0, col : c_white, dx : 0, dy : 0 };
    var _rl = kd_light_at(_px, _py);
    if (_rl.k > 0)
    {
        gpu_set_blendmode(bm_add);
        gpu_set_fog(true, _rl.col, 0, 1);
        draw_set_alpha(1);
    }
    return _rl;
}
/// the tint pass after the character: true = draw the character again now (then call kd_light_rim_end)
function kd_light_tint_begin(_rl)
{
    if (_rl.k <= 0) return false;
    gpu_set_blendmode(bm_add);
    gpu_set_fog(true, _rl.col, 0, 1);
    return true;
}
function kd_light_rim_end()
{
    gpu_set_fog(false, c_white, 0, 0);
    gpu_set_blendmode(bm_normal);
}
/// alpha for the two passes
function kd_light_rim_alpha(_rl)  { return _rl.k * KD_LIGHT_RIM; }
function kd_light_tint_alpha(_rl) { return _rl.k * KD_LIGHT_TINT; }

// ---------------------------------------------------------------- the light layer (obj_light_layer)
/// one light's glow into the light surface (camera space): a soft cone, brightest at the lamp
function kd_light_draw_one(_cx, _cy, _alpha = 1)
{
    var _lx = x - _cx, _ly = y - _cy;
    var _col = merge_colour(c_black, light_colour, clamp(light_intensity, 0, 1));
    var _n = (light_cone >= 360) ? 24 : max(6, ceil(light_cone / 8));
    var _a0 = (light_cone >= 360) ? 0 : light_dir - light_cone / 2;
    var _step = ((light_cone >= 360) ? 360 : light_cone) / _n;
    draw_primitive_begin(pr_trianglelist);
    for (var i = 0; i < _n; i++)
    {
        var _a1 = _a0 + i * _step, _a2 = _a1 + _step;
        draw_vertex_colour(_lx, _ly, _col, _alpha);
        draw_vertex_colour(_lx + lengthdir_x(light_range, _a1), _ly + lengthdir_y(light_range, _a1), c_black, _alpha);
        draw_vertex_colour(_lx + lengthdir_x(light_range, _a2), _ly + lengthdir_y(light_range, _a2), c_black, _alpha);
    }
    draw_primitive_end();
    // a small bright core at the lamp itself
    draw_set_alpha(_alpha);
    draw_circle_colour(_lx, _ly, 10, _col, c_black, false);
    draw_set_alpha(1);
}

/// (obj_light_layer Draw) darken the room, add the lights back in, multiply it over the world
function kd_light_layer_draw()
{
    if (!instance_exists(obj_light)) return;
    var _cam = view_camera[0];
    var _cx = camera_get_view_x(_cam), _cy = camera_get_view_y(_cam);
    var _w  = ceil(camera_get_view_width(_cam)), _h = ceil(camera_get_view_height(_cam));
    if (!surface_exists(surf) || surface_get_width(surf) != _w || surface_get_height(surf) != _h)
    {
        if (surface_exists(surf)) surface_free(surf);
        surf = surface_create(_w, _h);
    }
    surface_set_target(surf);
    draw_clear(instance_exists(obj_room_gen) ? obj_room_gen.ambient : KD_LIGHT_AMBIENT);   // generated rooms pick their own darkness
    gpu_set_blendmode(bm_add);
    with (obj_light) kd_light_draw_one(_cx, _cy);
    gpu_set_blendmode(bm_normal);
    surface_reset_target();
    // multiply: dark where there is no light, the light's colour where there is
    gpu_set_blendmode_ext(bm_dest_colour, bm_zero);
    draw_surface(surf, _cx, _cy);
    gpu_set_blendmode(bm_normal);
    // the beams also glow a little in the air (soft additive haze), so the light reads as a light
    gpu_set_blendmode(bm_add);
    with (obj_light) kd_light_draw_one(0, 0, 0.18);
    gpu_set_blendmode(bm_normal);
}
