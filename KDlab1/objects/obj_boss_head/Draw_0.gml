/// obj_boss_head - Draw (only when it is NOT held: then obj_hand draws it in your hands)
if (held) exit;
// a small shadow when it is on the floor
if (rest)
{
    draw_set_alpha(0.25);
    draw_set_colour(c_black);
    draw_ellipse(x - 30 * KD_HEAD_SCALE, y - 2, x + 30 * KD_HEAD_SCALE, y + 1, false);
    draw_set_alpha(1);
    draw_set_colour(c_white);
}
kd_boss_head_draw_at(x, y, hx, ang, KD_HEAD_SCALE);
if (near) draw_sprite_ext(spr_key_e, 0, x, y - 66 * KD_HEAD_SCALE - 8 + round(sin(current_time / 200)), 1, 1, 0, c_white, 1);
