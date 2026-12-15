/// scr_kd_boss_head - TITAN STEEL's head, the trophy (obj_boss_head)
///
/// When the robot boss is beaten its head flies off (instead of lying in the wreck) and lands on the floor,
/// eyes still faintly glowing. Walk up to it:
///   E           pick it up - your weapon is put away and you hold the head in front of you with both hands
///   E again     put it down in front of you
///   left click  throw it (an arc toward the mouse). A thrown head bonks enemies it hits.
///
/// obj_hand draws the held head between your back hand and front hand (kd_boss_head_draw_held),
/// obj_gun hides while you hold it (kd_boss_head_held_by).

#macro KD_HEAD_SCALE      KD_ROBOT_SCALE   // the head keeps its original size (the same as on the boss)
#macro KD_HEAD_THROW      4.2     // throw speed
#macro KD_HEAD_BONK_DMG   20      // damage when a thrown head hits someone

global.kd_head_inst = noone;      // the head you are holding (noone = hands free)

/// is _p holding the boss head?
function kd_boss_head_held_by(_p)
{
    var _h = global.kd_head_inst;
    return instance_exists(_h) && _h.held && _h.holder == _p;
}

/// (robot boss, in kd_robot_die) the head comes off as a real object
function kd_boss_head_spawn(_p)
{
    var _h = instance_create_depth(_p.wx, _p.wy, -2, obj_boss_head);
    _h.vx = _p.vx;
    _h.vy = _p.vy;
    _h.va = _p.va;
    _h.ang = _p.wa;
    _h.hx = _p.sx;
    return _h;
}

/// where the held head sits (bottom-centre of the head): out in front of you at chest height, far enough
/// forward that the full-size head does not hide your face
function kd_boss_head_hold_pos(_p)
{
    var _by = round(_p.y) + _p.draw_bob - _p.recoil_lift;
    return [round(_p.x) + _p.facing * round(26 * KD_HEAD_SCALE), _by - 6];
}

/// a hand reaching from a shoulder toward (_tx, _ty) - never further than the arm is long
function kd_boss_head_hand(_sx, _sy, _tx, _ty, _p, _shade)
{
    var _d = min(point_distance(_sx, _sy, _tx, _ty), KD_ARM_LEN);
    var _a = point_direction(_sx, _sy, _tx, _ty);
    kd_draw_hand(_sx + lengthdir_x(_d, _a), _sy + lengthdir_y(_d, _a), _p.facing, 1, (_a - 270), _p.look, 1, _shade);
}

/// (obj_hand, front hand) back hand, the head, then the front hand on top
function kd_boss_head_draw_held(_p)
{
    var _h   = global.kd_head_inst;
    var _pos = kd_boss_head_hold_pos(_p);
    var _f   = _p.facing;
    var _by  = round(_p.y) + _p.draw_bob - _p.recoil_lift;
    var _wob = (abs(_p.hsp) > 0.1) ? sin(current_time / 90) * 4 : sin(current_time / 400) * 1.5;   // sways as you walk

    // back hand: holds the far side of the head (behind it, darker)
    var _half = round(30 * KD_HEAD_SCALE);                         // about half the head's width
    kd_boss_head_hand(round(_p.x) + _f * KD_BACK_SHOULDER_X, _by + KD_SHOULDER_Y, _pos[0] + _f * _half, _pos[1] - 6, _p, KD_BACK_SHADE);
    // the head, facing the same way you do
    with (_h) kd_boss_head_draw_at(_pos[0], _pos[1], _f, _wob, KD_HEAD_SCALE);
    // front hand: under the near side of the head
    kd_boss_head_hand(round(_p.x) + _f * KD_SHOULDER_X, _by + KD_SHOULDER_Y, _pos[0] - _f * _half, _pos[1] - 4, _p, 1);
}

/// (obj_boss_head) draw the head with its pivot (the neck) at (_x, _y); the dead eyes glow faintly
function kd_boss_head_draw_at(_x, _y, _xs, _ang, _scale)
{
    draw_sprite_ext(spr_robot_head, 0, _x, _y, _xs * _scale, _scale, _ang, c_white, 1);
    // eyes: art (131, 105) and (151, 105), the neck pivot is at art (147, 118)
    var _pulse = 0.35 + 0.25 * sin(t / 18);
    gpu_set_blendmode(bm_add);
    for (var _i = 0; _i < 2; _i++)
    {
        var _ex = ((_i == 0) ? 131 : 151) - 147, _ey = 105 - 118;
        var _px = _ex * _xs * _scale, _py = _ey * _scale;
        var _d  = point_distance(0, 0, _px, _py), _a = point_direction(0, 0, _px, _py) + _ang;
        draw_circle_colour(_x + lengthdir_x(_d, _a), _y + lengthdir_y(_d, _a), 2.5, merge_colour(c_black, KD_ROBOT_NEON, _pulse), c_black, false);
    }
    gpu_set_blendmode(bm_normal);
}

/// (obj_boss_head) let go: _throw = true throws it at the mouse, false sets it down in front of you
function kd_boss_head_release(_throw)
{
    var _p = holder;
    held   = false;
    holder = noone;
    global.kd_head_inst = noone;
    rest = false;
    var _pos = kd_boss_head_hold_pos(_p);
    x = _pos[0];
    y = _pos[1];
    hx = _p.facing;
    if (_throw)
    {
        var _dir = point_direction(x, y - 6, kd_mouse_wx(), kd_mouse_wy());
        vx = lengthdir_x(KD_HEAD_THROW, _dir) + _p.hsp * 0.5;
        vy = lengthdir_y(KD_HEAD_THROW, _dir) - 1;
        va = -_p.facing * random_range(10, 16);
        thrown = true;
        kd_sfx_p(snd_jump, 0.7, 0.05, 0.8);
    }
    else
    {
        vx = _p.facing * 0.8;
        vy = -1;
        va = 0;
        kd_sfx_p(snd_holster, 0.8, 0.05, 0.8);
    }
    // never let go inside a wall
    var _g = 0;
    while (place_meeting(x, y, obj_solid) && _g < 24) { x -= _p.facing; _g += 1; }
}
