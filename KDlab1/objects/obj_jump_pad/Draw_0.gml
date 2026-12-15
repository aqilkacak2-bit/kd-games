/// obj_jump_pad - Draw: the pad, a soft green glow over it, and the looping sparkles
var _hy = round(hover);                                               // it floats: everything is drawn _hy px up
// a soft shadow + a faint green lift beam on the ground under it
draw_set_alpha(0.35 - 0.02 * _hy);
draw_set_colour(c_black);
draw_ellipse(x - 13 + _hy * 0.4, y - 2, x + 13 - _hy * 0.4, y + 1, false);
gpu_set_blendmode(bm_add);
draw_set_alpha(0.10 + 0.25 * glow);
draw_rectangle_colour(x - 12, y - _hy, x + 12, y, c_black, c_black, make_colour_rgb(110, 255, 90), make_colour_rgb(110, 255, 90), false);
gpu_set_blendmode(bm_normal);
draw_set_alpha(1);
draw_sprite_ext(sprite_index, image_index, x, y - _hy, image_xscale, image_yscale, 0, c_white, 1);

var _top   = bbox_top + 1 - _hy;
var _pulse = 0.5 + 0.5 * sin(t * 0.08);                               // a slow idle pulse
var _g     = 0.12 + 0.06 * _pulse + 0.45 * glow;                      // glow strength (bright after a bounce)
var _green = make_colour_rgb(110, 255, 90);

gpu_set_blendmode(bm_add);
// glow rising off the pad: wider + taller right after a bounce
draw_set_alpha(_g);
draw_ellipse_colour(x - 15 - 4 * glow, _top - 4 - 6 * glow, x + 15 + 4 * glow, _top + 3, _green, c_black, false);
draw_set_alpha(_g * 0.6);
draw_ellipse_colour(x - 22 - 8 * glow, _top - 9 - 14 * glow, x + 22 + 8 * glow, _top + 4, _green, c_black, false);
draw_set_alpha(1);

// the sparkles, then the same again additively so they glow (brighter after a bounce)
gpu_set_blendmode(bm_normal);
draw_sprite_ext(spr_jump_pad_particle, part_frame, x, _top, 1, 1, 0, c_white, 1);
gpu_set_blendmode(bm_add);
draw_sprite_ext(spr_jump_pad_particle, part_frame, x, _top, 1, 1, 0, c_white, 0.35 + 0.65 * glow);
gpu_set_blendmode(bm_normal);
draw_set_colour(c_white);
