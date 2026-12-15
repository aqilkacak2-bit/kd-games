/// obj_key_pickup - Draw: a warm glow + the key art (spr_key)
gpu_set_blendmode(bm_add);
draw_set_alpha(0.35 + 0.1 * sin(t / 9));
draw_circle_colour(x, y, 13, make_colour_rgb(255, 190, 60), c_black, false);
draw_set_alpha(1);
gpu_set_blendmode(bm_normal);
draw_sprite_ext(spr_key, 0, round(x) + 1, round(y) + 1, 1, 1, 0, c_black, 0.5);   // a soft shadow
draw_sprite_ext(spr_key, 0, round(x), round(y), 1, 1, 0, c_white, 1);             // the key (spr_key)
