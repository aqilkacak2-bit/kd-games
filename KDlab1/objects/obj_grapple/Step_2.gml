/// obj_grapple - End Step (after the player has moved): fly out, stick, drag things back, come home
t += 1;
if (!instance_exists(owner)) { instance_destroy(); exit; }
var _a = kd_grapple_anchor(owner);

switch (state)
{
    case "fly":
        // move a pixel at a time so it never skips through a thin platform
        repeat (KD_HOOK_SPEED)
        {
            x += lengthdir_x(1, dir);
            y += lengthdir_y(1, dir);
            dist += 1;
            var _rg = kd_grapple_ring_at(x, y);
            if (_rg != noone)
            {
                // caught a grapple ring: hold on to its centre
                ring  = _rg;
                x = _rg.x; y = _rg.y;
                state = "hold";
                rope  = point_distance(x, y, owner.x, owner.y - 13);
                with (owner) { if (mode == "normal") { mode = "grapple"; jet_on = false; } }
                kd_sfx_p(snd_pickup, 1.3, 0.05, 0.6);
                kd_shake(1);
                break;
            }
            if (position_meeting(x, y, obj_solid))
            {
                state = "hold";
                rope  = point_distance(x, y, owner.x, owner.y - 13);
                with (owner) { if (mode == "normal") { mode = "grapple"; jet_on = false; } }
                kd_vfx_impact(x, y, dir + 180, false, -1, 0, 100000, 0.5);
                kd_sfx_p(snd_land, 1.6, 0.05, 0.6);
                kd_shake(1);
                break;
            }
            var _grab = kd_grapple_grab_at(x, y);
            if (_grab != noone)
            {
                state  = "yank";
                target = _grab;
                kd_sfx_p(snd_hit, 1.4, 0.05, 0.6);
                break;
            }
            if (dist >= KD_HOOK_RANGE) { state = "back"; break; }
        }
        break;

    case "hold":
        // on a grapple ring: stay on it (if the ring is gone, let go)
        if (ring != noone)
        {
            if (instance_exists(ring)) { x = ring.x; y = ring.y; }
            else { with (owner) if (mode == "grapple") kd_grapple_release(false); state = "back"; ring = noone; }
        }
        // what it was stuck in is gone (a crate broke): let go
        else if (!position_meeting(x, y, obj_solid))
        {
            with (owner) if (mode == "grapple") kd_grapple_release(false);
            state = "back";
        }
        // the player dashed / climbed a ladder / got blown away: the hook comes back
        if (owner.mode != "grapple") state = "back";
        break;

    case "yank":
        // drag the thing back to you
        dir = point_direction(x, y, _a[0], _a[1]);
        x += lengthdir_x(KD_HOOK_BACK * 0.7, dir);
        y += lengthdir_y(KD_HOOK_BACK * 0.7, dir);
        if (instance_exists(target))
        {
            target.x = x;
            target.y = y + ((object_is_ancestor(target.object_index, obj_kd_npc) || target.object_index == obj_kd_npc) ? 13 : 4);
            if (variable_instance_exists(target, "hsp")) target.hsp = 0;
            if (variable_instance_exists(target, "vsp")) target.vsp = 0;
            if (variable_instance_exists(target, "vx"))  { target.vx = 0; target.vy = 0; }
            if (variable_instance_exists(target, "shock")) target.shock = max(target.shock, 4);
        }
        if (point_distance(x, y, _a[0], _a[1]) < 16)
        {
            // arrived: enemies get bonked and stay stunned a moment, the boss head drops at your feet
            if (instance_exists(target))
            {
                if (variable_instance_exists(target, "hp") && variable_instance_exists(target, "ko"))
                {
                    kd_npc_damage(target, KD_HOOK_YANK_DMG);
                    target.hit_flash = 8;
                    target.shock = max(target.shock, 45);
                    kd_shake(2);
                    kd_sfx_p(snd_hit, 0.9, 0.05, 0.8);
                }
                if (target.object_index == obj_boss_head) { target.vx = owner.facing * 0.5; target.vy = -1; target.rest = false; }
            }
            instance_destroy();
            exit;
        }
        break;

    case "back":
        dir = point_direction(x, y, _a[0], _a[1]);
        var _d = point_distance(x, y, _a[0], _a[1]);
        if (_d <= KD_HOOK_BACK) { instance_destroy(); exit; }
        x += lengthdir_x(KD_HOOK_BACK, dir);
        y += lengthdir_y(KD_HOOK_BACK, dir);
        break;
}
