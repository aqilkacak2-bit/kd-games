/// obj_enemy_shot - Draw: glowing orb
if (puddle > 0)
{
    // the poison puddle: a flat glowing green smear that fades out
    var _a = min(1, puddle / 30);
    gpu_set_blendmode(bm_add);
    draw_ellipse_colour(x - 14, y - 3, x + 14, y + 2, merge_colour(c_black, col, 0.5 * _a), c_black, false);
    gpu_set_blendmode(bm_normal);
    draw_set_alpha(0.8 * _a);
    draw_set_colour(merge_colour(col, c_black, 0.35));
    draw_ellipse(x - 11, y - 2, x + 11, y + 1, false);
    draw_set_alpha(1);
    draw_set_colour(c_white);
    exit;
}
if (lob)
{
    // the poison glob: a wobbly green blob
    gpu_set_blendmode(bm_add);
    draw_circle_colour(x, y, 8, merge_colour(c_black, col, 0.6), c_black, false);
    gpu_set_blendmode(bm_normal);
    draw_set_colour(merge_colour(col, c_black, 0.3));
    draw_ellipse(x - 3.5 - sin(t / 2), y - 3 + sin(t / 2), x + 3.5 + sin(t / 2), y + 3 - sin(t / 2), false);
    draw_set_colour(col);
    draw_circle(x - 1, y - 1, 1.5, false);
    draw_set_colour(c_white);
    exit;
}
gpu_set_blendmode(bm_add);
draw_circle_colour(x, y, 7, merge_colour(c_black, col, 0.7), c_black, false);
gpu_set_blendmode(bm_normal);
draw_set_colour(col);
draw_circle(x, y, 2.5 + 0.5 * sin(t / 3), false);
draw_set_colour(c_white);
draw_circle(x, y, 1.2, false);
