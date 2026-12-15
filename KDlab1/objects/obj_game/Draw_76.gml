/// obj_game - Post Draw
// Draws the game (application_surface) to the window through the post-process shader.
// Draw GUI happens after this, so the HUD / menus are never affected by the shader.
// drawn where GameMaker would put it (letterboxed to keep 16:9 when the window is resized - scr_kd_window),
// so the picture, the GUI and mouse_x / mouse_y all line up
var _ap = application_get_position();
var _ax = _ap[0], _ay = _ap[1], _ww = _ap[2] - _ap[0], _wh = _ap[3] - _ap[1];
if (kd_window_fill())
{
    // mobile / HTML5: as big as the screen allows WITHOUT stretching (a wide phone gets thin bars at the sides)
    var _sw = window_get_width(), _sh = window_get_height();
    var _k = min(_sw / 1280, _sh / 720);
    _ww = 1280 * _k; _wh = 720 * _k;
    _ax = (_sw - _ww) / 2; _ay = (_sh - _wh) / 2;
}
draw_clear(c_black);                                    // the bars round the picture
var _src = (set_paused && set_snap != -1 && surface_exists(set_snap)) ? set_snap : application_surface;   // paused: the frozen frame
if (global.kd_shader == 0 || u_time == -1 || !shaders_are_supported() || !shader_is_compiled(sh_kd_post))
{
    draw_surface_stretched(_src, _ax, _ay, _ww, _wh);
    exit;
}
var _tex = surface_get_texture(_src);
var _uvs = texture_get_uvs(_tex);
shader_set(sh_kd_post);
shader_set_uniform_f(u_time, current_time / 1000);
shader_set_uniform_f(u_texel, texture_get_texel_width(_tex), texture_get_texel_height(_tex));
shader_set_uniform_f(u_uvmax, _uvs[2], _uvs[3]);
shader_set_uniform_f(u_mode, global.kd_shader);
shader_set_uniform_f(u_pix, max(2, floor(_wh / 180)));
shader_set_uniform_f(u_flash, global.kd_flash);
draw_surface_stretched(_src, _ax, _ay, _ww, _wh);
shader_reset();
