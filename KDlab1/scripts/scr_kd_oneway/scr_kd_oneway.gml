/// ONE-WAY PLATFORMS (obj_oneway, a child of obj_solid).
/// Everything else (crates, walkers, pickups, pads...) treats them as plain solid ground.
/// The PLAYER passes up through them when jumping, lands on them when falling onto their top,
/// and drops through by pressing S / DOWN while standing on one (drop_t frames of ignoring them).
/// Bullets fly through them (kd_hard_meeting).

#macro KD_ONEWAY_DROP 10     // frames the player ignores one-way platforms after pressing DOWN on one

/// solid for the player at (_x, _y)? Walls / floors always; a one-way platform only when the player's feet are
/// above its top right now, the test moves down or level (never up), and they are not dropping through.
/// (Run in the player's scope: uses its bbox, y and drop_t.)
function kd_player_solid(_x, _y)
{
    static _l = ds_list_create();
    ds_list_clear(_l);
    var _n = instance_place_list(_x, _y, obj_solid, _l, false);
    var _drop = variable_instance_exists(id, "drop_t") && drop_t > 0;
    for (var i = 0; i < _n; i++)
    {
        var _s = _l[| i];
        if (_s.object_index != obj_oneway) return true;
        if (!_drop && _y >= y && bbox_bottom < _s.bbox_top) return true;
    }
    return false;
}

/// DOWN may drop you through a one-way platform: always from the keyboard; from the touch stick only when it is
/// pulled clearly STRAIGHT down (walking with the thumb a little low used to drop players off the pond's pier)
function kd_drop_ok()
{
    if (!kd_touch_on() || !variable_global_exists("kd_tc")) return true;
    var _t = global.kd_tc;
    if (_t.mv_id < 0) return true;                  // (not the stick: a key)
    return _t.mv_ky > 0.85 && abs(_t.mv_kx) < 0.45;
}

/// solid at (_x, _y), ignoring one-way platforms (for bullets etc.)
function kd_hard_meeting(_x, _y)
{
    static _l = ds_list_create();
    ds_list_clear(_l);
    var _n = instance_place_list(_x, _y, obj_solid, _l, false);
    for (var i = 0; i < _n; i++) if (_l[| i].object_index != obj_oneway) return true;
    return false;
}

/// the player is standing on a one-way platform and nothing harder (so DOWN can drop them through)
function kd_player_on_oneway()
{
    return place_meeting(x, y + 1, obj_oneway) && !kd_hard_meeting(x, y + 1);
}

/// a wall / floor between two points, ignoring one-way platforms (grapple aim: you can hook a ring above one)
function kd_hard_line(_x1, _y1, _x2, _y2)
{
    static _l = ds_list_create();
    ds_list_clear(_l);
    var _n = collision_line_list(_x1, _y1, _x2, _y2, obj_solid, false, true, _l, false);
    for (var i = 0; i < _n; i++) if (_l[| i].object_index != obj_oneway) return true;
    return false;
}
