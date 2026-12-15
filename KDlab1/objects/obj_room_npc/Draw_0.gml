/// obj_room_npc - Draw: the character (idle), and a bobbing "!" over them while they still have something for you
kd_draw(x, y, facing, "idle", t div 15, look, 1, c_white, 1, true);
if (has_key && !key_given)
{
    var _by = y - 40 + round(sin(t / 10) * 2);
    draw_set_colour(KD_DLG_SHADOW);
    draw_rectangle(x, _by + 1, x + 2, _by + 7, false);
    draw_rectangle(x, _by + 10, x + 2, _by + 12, false);
    draw_set_colour(KD_DLG_YELLOW);
    draw_rectangle(x - 1, _by, x + 1, _by + 6, false);
    draw_rectangle(x - 1, _by + 9, x + 1, _by + 11, false);
    draw_set_colour(c_white);
}
