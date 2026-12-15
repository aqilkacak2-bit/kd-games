/// obj_grapple_point - Step: glow when the player can reach it
t += 1;
var _want = 0;
if (instance_exists(obj_player))
{
    var _p = instance_find(obj_player, 0);
    var _a = kd_grapple_anchor(_p);
    if (point_distance(_a[0], _a[1], x, y) <= KD_HOOK_RANGE) _want = 1;
}
hooked = false;
with (obj_grapple) if (state == "hold" && ring == other.id) other.hooked = true;
lit = lerp(lit, _want, 0.15);
