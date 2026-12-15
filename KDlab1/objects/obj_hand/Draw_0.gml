/// obj_hand - Draw
if (!instance_exists(owner)) { instance_destroy(); exit; }
if (global.kd_intro_hide) exit;          // the player isn't dropped in yet (KD Lobby intro)
var _back = (side == "back");
var _by = round(owner.y) + owner.draw_bob - owner.recoil_lift;

// blast tumble: just the arms, turned with the body (the gun is put away)
if (kd_tumbling(owner))
{
    kd_tumble_draw_begin(owner);
    if (_back) { depth = owner.depth + 1; kd_draw_arm(round(owner.x), _by, owner.facing, owner.arm_swing_back, owner.look, 1, true); }
    else       { depth = owner.depth - 1; kd_draw_arm(round(owner.x), _by, owner.facing, owner.arm_swing, owner.look, 1, false); }
    kd_tumble_draw_end();
    exit;
}

// squash & stretch with the body (every exit below puts the matrix back)
var _sq = kd_squash_draw_begin(owner);

// holding the robot boss's head: the front hand draws back hand + head + front hand (scr_kd_boss_head)
if (kd_boss_head_held_by(owner))
{
    if (!_back) { depth = owner.depth - 1; kd_boss_head_draw_held(owner); }
    if (_sq) kd_squash_draw_end();
    exit;
}

// throwing a grenade: the front arm winds up and throws (the gun is put away for a moment)
if (!_back && owner.throw_t > 0)
{
    depth = owner.depth - 1;
    if (!owner.thrown)
    {
        var _h = kd_throw_hand(owner);
        draw_sprite_ext(spr_item_grenade, 0, _h[0], _h[1] + 6, KD_GRENADE_ART_SCALE, KD_GRENADE_ART_SCALE, 0, c_white, 1);   // grenade in hand
    }
    kd_draw_arm(round(owner.x), _by, owner.facing, owner.throw_ang, owner.look, 1, false);
    if (_sq) kd_squash_draw_end();
    exit;
}

if (instance_exists(gun) && gun.visible)
{
    var _melee = (gun.weapon.type == "melee");
    if (!_back)
    {
        // trigger / sword hand on the grip, sleeve pointing back to the shoulder
        depth = gun.depth - 2;
        kd_draw_hand(round(gun.x), round(gun.y), gun.image_yscale, 1, gun.image_angle + 90, owner.look, 1);
        if (_sq) kd_squash_draw_end();
        exit;
    }
    if (!_melee)
    {
        // support hand on the front of the gun (drawn over the gun, under the front hand)
        depth = gun.depth - 1;
        var _s = kd_support_hand(gun.x, gun.y, gun.image_angle, gun.image_yscale, gun.weapon, round(owner.x), _by, owner.facing, 1);
        kd_draw_hand(round(_s[0]), round(_s[1]), gun.image_yscale, 1, _s[2], owner.look, 1, KD_BACK_SHADE);
        if (_sq) kd_squash_draw_end();
        exit;
    }
    // the keris is one-handed: the back arm keeps swinging normally (below)
}

// no weapon: swing from the shoulder pivot
if (_back)
{
    depth = owner.depth + 1;                       // behind the body
    kd_draw_arm(round(owner.x), _by, owner.facing, owner.arm_swing_back, owner.look, 1, true);
}
else
{
    depth = owner.depth - 1;
    kd_draw_arm(round(owner.x), _by, owner.facing, owner.arm_swing, owner.look, 1, false);
}
if (_sq) kd_squash_draw_end();
