/// obj_room_gen - Step: torch flicker clock; F5 = build a new random room
t += 1;
kd_vines_step(vines, t);   // hanging vines: sway + you push them (scr_kd_vines)
kd_grass_step(grass, t);   // grass tufts: breeze + bodies walking through push them aside
if (open_cz && instance_exists(obj_game)) { open_cz = false; with (obj_game) kd_cz_open("single"); }   // Singleplayer: make your builder first
// the tutorial starts once you're in control (after the character creator); F1 replays it (scr_kd_tutorial)
if (tut_pending && !open_cz && t > 30 && !global.ui_block && instance_exists(obj_player)) { tut_pending = false; kd_tut_start(); }
if (!kd_tut_active() && !tut_pending && !instance_exists(obj_guide) && kd_key_pressed(vk_f1) && !global.ui_block) kd_tut_start();   // (not the same F1 that just skipped it)

// the BOSS ARENA's goal: TITAN STEEL is down (its state turns "dead" as it falls apart)
if (layout == "arena" && !goal_done)
{
    var _down = false, _up = false;
    with (obj_robot_boss) { if (state == "dead") _down = true; else _up = true; }
    if (_down && !_up) global.kd_gen_kills = kill_goal;
}
// the goal: every robot destroyed -> this room is cleared (doors unlock; on a floor the last room opens the portal)
if (!goal_done && global.kd_gen_kills >= kill_goal)
{
    goal_done = true;
    if (layout == "arena")
    {
        // the boss is beaten: the doors open and the PORTAL beams in, in the middle of the arena
        if (is_struct(my_node)) my_node.cleared = true;
        var _ppx = ((cx0 + cx1) div 2) * cell + cell / 2, _ppy = floor_row * cell;
        with (obj_crate) if (abs(x + 8 - _ppx) < 36 && y > _ppy - 70) kd_box_break(id);   // (nothing in its way)
        instance_create_depth(_ppx, _ppy, 6, obj_portal);
        kd_sprfx(spr_fx_teleport, _ppx, _ppy, 0, 1.4);
        kd_shake(4);
        kd_toast("TITAN STEEL is down - the PORTAL is open!", make_colour_rgb(120, 236, 120));
    }
    else if (is_struct(my_node))
    {
        // on a floor: this room is CLEARED (its doors unlock); the last one opens the portal
        my_node.cleared = true;
        var _left = kd_floor_left();
        if (_left == 0) kd_toast("Every room cleared - the PORTAL is open!", make_colour_rgb(120, 236, 120));
        else kd_toast("ROOM CLEARED - the doors are open  (" + string(_left) + " room" + ((_left == 1) ? "" : "s") + " left)", make_colour_rgb(120, 236, 120));
    }
    else kd_toast("All robots destroyed - the PORTAL is open! (E to enter)", make_colour_rgb(120, 236, 120));
    kd_sfx(snd_levelup);
}

// ORB LAMPS: dark until you stand by one and press E - then the glow and its light fade in (and stay lit on revisits)
orb_near = -1;
if (instance_exists(obj_player))
{
    var _op = instance_find(obj_player, 0);
    for (var i = 0; i < array_length(orbs); i++)
    {
        var _ob = orbs[i];
        if (!_ob[3] && abs(_op.x - _ob[0]) < 22 && abs(_op.y - _ob[1]) < 30) { orb_near = i; break; }
    }
    if (orb_near >= 0 && !global.ui_block && !kd_dlg_active() && kd_use_pressed())
    {
        orbs[orb_near][@ 3] = true;
        kd_sfx(snd_ui_open, 0.05, 0.8);
        if (is_struct(my_node))
        {
            if (!variable_struct_exists(my_node, "orbs_lit")) my_node.orbs_lit = {};
            variable_struct_set(my_node.orbs_lit, string(orb_near), true);
        }
    }
}
for (var i = 0; i < array_length(orbs); i++)
{
    var _ob = orbs[i];
    if (_ob[3] && _ob[5] < 1) orbs[i][@ 5] = min(1, _ob[5] + 0.04);
    if (instance_exists(_ob[4])) _ob[4].light_intensity = _ob[5];
}
orb_tag_a = lerp(orb_tag_a, (orb_near >= 0 && !global.ui_block) ? 1 : 0, 0.14);
if (orb_near >= 0) orb_tag_i = orb_near;

// walk / fall / bounce out through an OPENING (side tunnel, floor hole, ceiling shaft) = into the room next door.
// (only once this room is cleared - until then obj_room_barrier closes them)
if (is_struct(my_node) && goal_done && !kd_fade_busy() && instance_exists(obj_player))
{
    var _pl = instance_find(obj_player, 0);
    for (var k = 0; k < array_length(openings); k++)
    {
        var _op = openings[k], _go = false;
        switch (_op.dir)
        {
            case "west":  _go = (_pl.x <= 10);                break;   // (the player is kept 8px inside the room)
            case "east":  _go = (_pl.x >= room_width - 10);   break;
            case "north": _go = (_pl.y < 12);                 break;
            case "south": _go = (_pl.y > room_height + 24);   break;
        }
        if (_go) { kd_floor_travel(_op.to, kd_dir_back(_op.dir)); break; }
    }
}

// SAFETY NET: nothing left over from another room may stop the waves for good -
// a tutorial still "running" after BYTE is gone (you left the room mid-tutorial), or a boss banner with no boss
if (!tut_pending && kd_tut_active() && !instance_exists(obj_guide) && !kd_dlg_active()) global.kd_tut = undefined;
if (kd_boss_intro_active() && !instance_exists(obj_robot_boss)) global.kd_boss_intro = -1;

// monsters keep coming: one every few seconds (faster the deeper you go), never too many at once,
// never right next to you. Walkers + chasers on the ground, robots in the air.
if (!global.ui_block && !kd_boss_intro_active() && !kd_tut_active() && array_length(spawn_pts) > 0 && instance_exists(obj_player))   // (none during the tutorial)
{
    // WAVES: the whole wave appears TOGETHER (every robot gets its warning box at the same moment and they all
    // pop out at once). The next wave only starts once this one is destroyed, after a short breather.
    var _alive = 0;
    with (obj_enemy) if (kind == "walker" || kind == "robot" || kind == "copter") _alive += 1;
    _alive += array_length(spawn_warn);                                  // (the ones about to appear count too)
    if (_alive > 0) spawn_t = max(spawn_t, KD_GEN_WAVE_GAP);             // wave still going: wait for it
    else spawn_t -= 1;
    if (spawn_t <= 0)
    {
        spawn_t = KD_GEN_WAVE_GAP;
        // wave size: 3 in the first room, +1 every 2 rooms deeper - never past the alive cap or what the goal still needs
        var _room_cap  = KD_GEN_MAX_ALIVE - instance_number(obj_enemy);
        var _goal_cap  = kill_goal - global.kd_gen_kills;
        var _group     = min(3 + (global.kd_gen_rooms - 1) div 2, _room_cap, _goal_cap);
        var _used_pts  = [];
        repeat (_group)
        {
            repeat (20)
            {
                var _sp = spawn_pts[irandom(array_length(spawn_pts) - 1)];
                if (point_distance(_sp[0], _sp[1], obj_player.x, obj_player.y) < 110) continue;
                var _clash = false;                                             // spread out: not on top of another one
                for (var k = 0; k < array_length(_used_pts); k++) if (point_distance(_sp[0], _sp[1], _used_pts[k][0], _used_pts[k][1]) < 40) _clash = true;
                for (var k = 0; k < array_length(spawn_warn); k++) if (point_distance(_sp[0], _sp[1], spawn_warn[k].x, spawn_warn[k].fy) < 40) _clash = true;
                if (_clash) continue;
                var _kind = choose("walker", "walker", "robot", "copter");   // walking robots, flying robots + propeller robots
                // not straight away: a WARNING marker shows there first, then the robot appears (below)
                array_push(spawn_warn, { x : _sp[0], y : (_kind == "robot" || _kind == "copter") ? _sp[1] - 40 : _sp[1] - 2, fy : _sp[1], kind : _kind, t : KD_SPAWN_WARN });
                array_push(_used_pts, _sp);
                break;
            }
        }
    }
}
// spawn WARNINGS count down, then the robot appears there (with a small burst)
kd_spawn_warn_step(spawn_warn);   // (scr_kd_spawnwarn)
if (kd_key_pressed(vk_f5) && !global.ui_block) kd_gen_next(false);   // a new floor (debug)
