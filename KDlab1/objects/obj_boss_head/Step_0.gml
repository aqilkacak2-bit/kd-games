/// obj_boss_head - Step: fall / bounce / roll to a stop; E = pick up, then E = put down, click = throw
t += 1;
var _free = !(variable_global_exists("ui_block") && global.ui_block);
var _no_station = !instance_exists(obj_game) || obj_game.near_station == noone;

// ---------- held: stays in your hands (obj_hand draws it) ----------
if (held)
{
    if (!instance_exists(holder)) { held = false; holder = noone; global.kd_head_inst = noone; exit; }
    var _pos = kd_boss_head_hold_pos(holder);
    x = _pos[0];
    y = _pos[1];
    if (_free && _no_station && kd_use_pressed()) kd_boss_head_release(false);
    else if (_free && mouse_check_button_pressed(mb_left) && !global.mouse_over_ui) kd_boss_head_release(true);
    exit;
}

// ---------- loose: physics ----------
var _un = 0;
while (place_meeting(x, y, obj_solid) && _un < 32) { y -= 1; _un += 1; }   // came off inside the floor: pop out
if (rest && !place_meeting(x, y + 1, obj_solid)) rest = false;     // what it lay on is gone
if (!rest)
{
    vy = min(vy + 0.25, 7);
    if (place_meeting(x + vx, y, obj_solid)) { vx = -vx * 0.45; va = -va * 0.5; }
    else x += vx;
    if (place_meeting(x, y + vy, obj_solid))
    {
        var _g = 0;
        while (!place_meeting(x, y + sign(vy), obj_solid) && _g < 8) { y += sign(vy); _g += 1; }
        if (vy > 0 && vy < 1.4)
        {
            rest = true; vy = 0; vx = 0; va = 0;
            ang = round(ang / 90) * 90;                                   // settles upright / on its side
            thrown = false;
        }
        else
        {
            if (vy > 2) { kd_land_fx(x, y, 0.6); kd_sfx_p(snd_land, 1.2, 0.05, 0.5); }
            vy = -vy * 0.4; vx *= 0.7; va *= 0.6;
        }
    }
    else y += vy;
    ang += va;
    x = clamp(x, 6, room_width - 6);

    // a thrown head bonks the first enemy / NPC it hits
    if (thrown && point_distance(0, 0, vx, vy) > 2)
    {
        var _n = instance_place(x, y, obj_kd_npc);
        if (_n != noone && _n.hp > 0)
        {
            kd_npc_damage(_n, KD_HEAD_BONK_DMG);
            _n.hit_flash = 8;
            kd_vfx_impact(x, y - 6, point_direction(0, 0, vx, vy), false, -1, 0, _n.y, 0.8);
            kd_shake(3);
            kd_sfx_p(snd_hit, 1.1, 0.05, 0.8);
            vx = -vx * 0.4; vy = -2; thrown = false;
        }
    }
}

// ---------- pick it up ----------
near = false;
if (instance_exists(obj_player) && !instance_exists(global.kd_head_inst))
{
    var _p = instance_find(obj_player, 0);
    near = abs(_p.x - x) < 16 && abs(_p.y - y) < 22 && _p.mode == "normal";
    if (near && _free && _no_station && kd_use_pressed())
    {
        held   = true;
        holder = _p;
        rest   = false;
        thrown = false;
        global.kd_head_inst = id;
        kd_sfx(snd_pickup, 0.05);
        kd_toast("You hold TITAN STEEL's head!   E = put down   click = throw", KD_ROBOT_NEON);
    }
}
