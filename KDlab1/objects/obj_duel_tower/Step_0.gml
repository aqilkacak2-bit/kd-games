/// obj_duel_tower - Step: grab the flag = win. Not in a duel any more = back to where you came from.
t += 1;
kd_vines_step(vines, t);     // vines sway + you push them
kd_grass_step(grass, t);     // grass bends when you walk through
if (done) exit;
if (!kd_net_duel_on())
{
    if (t > 30) { done = true; kd_tower_leave(); }
    exit;
}
var _p = instance_find(obj_player, 0);
if (_p != noone && abs(_p.x - flag_x) < 22 && abs(_p.y - flag_y) < 30)
{
    done = true;
    var _d = kd_duel();
    kd_net_send({ t : "df", to : _d.who });
    kd_duel_end("FLAG CAPTURED - you WON the duel against " + _d.name + "!", make_colour_rgb(90, 236, 140));
    kd_sfx(snd_confirm);
    kd_tower_leave();
}

// SHARED ROBOTS: the host runs them and sends them; the guest shows copies (scr_kd_net)
if (kd_tower_host()) { if (t mod 4 == 0) kd_tower_robot_send(id); }
else { kd_tower_robot_apply(); exit; }

// ROBOT WAVES (no boss, host only): 3-4 robots like the single-player rooms, near one of the players
if (!global.ui_block && instance_exists(obj_player))
{
    var _alive = array_length(spawn_warn);
    with (obj_enemy) if (kind == "walker" || kind == "robot" || kind == "copter") _alive += 1;
    if (_alive > 0) spawn_t = max(spawn_t, 150);
    else spawn_t -= 1;
    if (spawn_t <= 0)
    {
        spawn_t = 150;
        var _pl = instance_find(obj_player, 0);
        var _tier = kd_tower_tier(_pl.y);
        var _oo = global.kd_net.others[$ kd_duel().who];
        if (is_struct(_oo) && irandom(1) == 0) _tier = kd_tower_tier(_oo.dy);    // near your partner half the time
        // the single-player mix (obj_room_gen): spider walkers, flying robots and propeller copters - never the boss
        var _kinds = [];
        repeat (min(3 + irandom(1), 6 - instance_number(obj_enemy))) array_push(_kinds, choose("walker", "walker", "robot", "copter"));
        for (var _w = 0; _w < array_length(_kinds); _w++)
        {
            repeat (20)
            {
                var _sp = spawn_pts[irandom(array_length(spawn_pts) - 1)];
                var _st = kd_tower_tier(_sp[1] - 4);
                if (_st < _tier || _st > _tier + 1) continue;                     // on your floor or the next one up
                if (point_distance(_sp[0], _sp[1], _pl.x, _pl.y) < 110) continue;
                if (is_struct(_oo) && point_distance(_sp[0], _sp[1], _oo.dx, _oo.dy) < 110) continue;
                var _kind = _kinds[_w];
                array_push(spawn_warn, { x : _sp[0], y : (_kind == "robot" || _kind == "copter") ? _sp[1] - 40 : _sp[1] - 2, fy : _sp[1], kind : _kind, t : 90 });
                break;
            }
        }
    }
}
kd_spawn_warn_step(spawn_warn);
