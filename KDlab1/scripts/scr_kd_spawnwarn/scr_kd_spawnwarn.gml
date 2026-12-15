/// scr_kd_spawnwarn - spawn WARNINGS: where a robot is about to appear (KD_SPAWN_WARN steps, 1.5 s).
/// A pink RECTANGLE the size of the robot: its outline blinks faster and faster, it fills up from the bottom as the
/// time runs out, corner brackets close in on it, and a "!" sits on top. Off screen, a pink arrow on the screen edge.
/// Then the robot pops out there. A list holds { x, y (where it appears), fy (the floor under it), kind, t }.
/// Used by obj_room_gen (spawn_warn) and the KD Lobby robots (global.kd_lobby_warn, scr_kd_robot_enemy).

/// count the warnings down (paused while the UI blocks); at 0 the robot appears
function kd_spawn_warn_step(_list)
{
    for (var i = array_length(_list) - 1; i >= 0; i--)
    {
        var _w = _list[i];
        if (!global.ui_block) _w.t -= 1;
        if (_w.t <= 0)
        {
            kd_enemy_spawn(_w.kind, _w.x, _w.y);
            // it beams in: a teleport beam (spr_fx_teleport, pvfx) standing on the floor / under the flying robot
            var _tb = kd_sprfx(spr_fx_teleport, _w.x, (_w.kind == "robot" || _w.kind == "copter") ? _w.y + 14 : _w.fy, 0, 0.75);
            _tb.depth = 20;                                                   // behind the robot
            kd_sfx_p(snd_dash, 1.5, 0.05, 0.35);
            array_delete(_list, i, 1);
        }
    }
}

/// (Draw) the boxes in the room
function kd_spawn_warn_draw(_list)
{
    for (var i = 0; i < array_length(_list); i++)
    {
        var _w  = _list[i];
        var _k  = 1 - _w.t / KD_SPAWN_WARN;                                  // 0 -> 1 as it gets close
        var _col = make_colour_rgb(240, 96, 124);
        // the box: a walker stands on the floor, a flying robot hangs in the air
        var _bw = 11, _bh = 26;
        var _x1 = _w.x - _bw, _x2 = _w.x + _bw;
        var _y2 = (_w.kind == "robot" || _w.kind == "copter") ? _w.y + 12 : _w.fy - 1;
        var _y1 = _y2 - _bh;
        var _on = sin(current_time / lerp(150, 40, _k)) > -0.2;              // blink, faster near the end
        // fill rising from the bottom (progress)
        draw_set_alpha(0.10 + 0.18 * _k);
        draw_set_colour(_col);
        draw_rectangle(_x1, _y2 - (_y2 - _y1) * _k, _x2, _y2, false);
        // the outline
        draw_set_alpha(_on ? 0.95 : 0.4);
        draw_rectangle(_x1, _y1, _x2, _y2, true);
        // the LOCK-ON reticle (spr_fx_lock_on, "Lock on" pack): a ring with 4 arrows that closes in on the spot,
        // timed to the warning, so it lands on its final dot just as the robot appears
        var _g = 12;                                                      // (the "!" sits above the reticle)
        var _lf = min(sprite_get_number(spr_fx_lock_on) - 1, floor(_k * sprite_get_number(spr_fx_lock_on)));
        draw_set_alpha(1);
        draw_sprite_ext(spr_fx_lock_on, _lf, _w.x, (_y1 + _y2) / 2, 0.8, 0.8, 0, c_white, 0.95);
        draw_set_alpha(1);
        kd_glow((_x1 + _x2) / 2, (_y1 + _y2) / 2, 14 + 8 * _k, _col, 0.2 + 0.3 * _k);
        // the "!" on top
        if (_on)
        {
            var _ey = _y1 - _g - 12;
            draw_set_colour(c_black);
            draw_rectangle(_w.x - 2, _ey - 1, _w.x + 2, _ey + 8, false);
            draw_set_colour(_col);
            draw_rectangle(_w.x - 1, _ey, _w.x, _ey + 4, false);
            draw_rectangle(_w.x - 1, _ey + 6, _w.x, _ey + 7, false);
        }
    }
    draw_set_alpha(1);
    draw_set_colour(c_white);
}

/// (Draw GUI) arrows on the screen edge for the ones off screen
function kd_spawn_warn_gui(_list)
{
    if (array_length(_list) > 0)
    {
        var _gw = display_get_gui_width(), _gh = display_get_gui_height(), _m = 34;
        for (var i = 0; i < array_length(_list); i++)
        {
            var _w = _list[i];
            var _p = kd_world_to_gui(_w.x, _w.y - 8);
            if (_p[0] >= 0 && _p[0] <= _gw && _p[1] >= 0 && _p[1] <= _gh) continue;     // on screen: the marker in the room shows it
            var _ax = clamp(_p[0], _m, _gw - _m), _ay = clamp(_p[1], _m, _gh - _m);
            var _dir = point_direction(_gw / 2, _gh / 2, _p[0], _p[1]);
            var _k = 1 - _w.t / KD_SPAWN_WARN;
            var _pulse = 0.6 + 0.4 * sin(current_time / lerp(140, 50, _k));
            var _col = make_colour_rgb(240, 96, 124);
            kd_glow(_ax, _ay, 22, _col, 0.35 * _pulse);
            draw_set_alpha(0.85 * _pulse + 0.15);
            var _tx = _ax + lengthdir_x(12, _dir), _ty = _ay + lengthdir_y(12, _dir);
            var _lx = _ax + lengthdir_x(7, _dir + 140), _ly = _ay + lengthdir_y(7, _dir + 140);
            var _rx = _ax + lengthdir_x(7, _dir - 140), _ry = _ay + lengthdir_y(7, _dir - 140);
            draw_set_colour(c_black);
            draw_triangle(_tx + 1, _ty + 1, _lx + 1, _ly + 1, _rx + 1, _ry + 1, false);
            draw_set_colour(_col);
            draw_triangle(_tx, _ty, _lx, _ly, _rx, _ry, false);
            draw_set_halign(fa_center); draw_set_valign(fa_middle);
            draw_text_transformed(_ax - lengthdir_x(14, _dir), _ay - lengthdir_y(14, _dir), "!", 0.9, 0.9, 0);
            draw_set_halign(fa_left); draw_set_valign(fa_top);
        }
        draw_set_alpha(1);
        draw_set_colour(c_white);
    }
}
