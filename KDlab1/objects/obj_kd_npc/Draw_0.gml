/// obj_kd_npc - Draw  (random customised look)
var _tm = kd_tumble_draw_begin(id);      // blast tumble: turn the whole drawing
var _st = "idle";
var _fr = anim_t div 15;
if (walking) { _st = "walk"; _fr = anim_t div 6; }
var _rl = kd_light_rim_begin(x, y - 14);          // directional light edge (scr_kd_light)
if (_rl.k > 0) { kd_draw(x + _rl.dx, y + _rl.dy, facing, _st, _fr, look, 1, c_white, kd_light_rim_alpha(_rl) * image_alpha, false); kd_light_rim_end(); }
kd_draw(x, y, facing, _st, _fr, look, 1, image_blend, image_alpha, true);
if (kd_light_tint_begin(_rl)) { kd_draw(x, y, facing, _st, _fr, look, 1, c_white, kd_light_tint_alpha(_rl) * image_alpha, false); kd_light_rim_end(); }

kd_npc_status_draw(_st, _fr);

// white flash when hit by a bullet
if (hit_flash > 0)
{
    gpu_set_fog(true, c_white, 0, 1);
    kd_draw(x, y, facing, _st, _fr, look, 1, c_white, 0.8, false);
    gpu_set_fog(false, c_white, 0, 0);
}
if (_tm) kd_tumble_draw_end();
