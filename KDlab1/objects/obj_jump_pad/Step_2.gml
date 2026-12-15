/// obj_jump_pad - End Step: stick to the ground, loop the sparkles, and launch anyone whose feet touch the pad
t += 1;

// stick to the ground: the pad's bottom (y) rests on a solid. The first time it snaps straight down;
// after that, if what it stands on is destroyed (a crate...), it falls until it lands again.
var _on = position_meeting(x, y + 1, obj_solid) || position_meeting(x - 8, y + 1, obj_solid) || position_meeting(x + 8, y + 1, obj_solid);
if (!_on)
{
    if (!settled) { repeat (400) { if (position_meeting(x, y + 1, obj_solid) || y > room_height) break; y += 1; } }
    else
    {
        fall_v = min(fall_v + 0.3, 6);
        repeat (ceil(fall_v)) { if (position_meeting(x, y + 1, obj_solid) || position_meeting(x - 8, y + 1, obj_solid) || position_meeting(x + 8, y + 1, obj_solid)) break; y += 1; }
    }
    if (y > room_height + 64) { instance_destroy(); exit; }
}
else fall_v = 0;
settled = true;
// it floats above the ground with a slow bob (dips a little when it launches someone)
hover = KD_PAD_HOVER + KD_PAD_HOVER_BOB * sin(t * 0.06) - 3 * glow * glow;

// sparkles: always playing; faster right after a bounce, easing back to normal
var _fps = sprite_get_speed(spr_jump_pad_particle);                   // 10 fps (set in the sprite)
part_frame = (part_frame + part_speed * _fps / game_get_speed(gamespeed_fps)) mod sprite_get_number(spr_jump_pad_particle);
part_speed = lerp(part_speed, 1, 3 / KD_PAD_BOOST_TIME);
glow       = max(0, glow - 1 / KD_PAD_BOOST_TIME);

with (obj_player)
{
    if (mode != "normal" || kd_tumbling(id)) continue;
    if (vsp < 0) continue;                                            // already going up
    if (x < other.bbox_left - 2 || x > other.bbox_right + 2) continue;
    if (y < other.bbox_top - other.hover - 1 || y > other.y + 2) continue;   // feet not on the pad (or in the lift under it)

    y         = min(y, other.bbox_top - other.hover);                 // feet on top of the pad
    vsp       = -other.bounce_power;
    on_ground = false;
    sq_y      = 1.45;                                                 // big stretch (player squash & stretch)
    sq_v      = 0;
    other.part_speed = KD_PAD_BOOST_SPEED;                            // sparkles speed up...
    other.glow       = 1;                                             // ...and glow bright
    kd_sfx_p(snd_jump, 1.5, 0.05, 0.9);
}
