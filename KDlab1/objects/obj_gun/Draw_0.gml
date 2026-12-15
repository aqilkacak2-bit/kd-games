/// obj_gun - Draw
if (equipped && global.kd_intro_hide) exit;
if (equipped && variable_global_exists("kd_fish_hide") && global.kd_fish_hide && instance_exists(owner) && owner.object_index == obj_player) exit;   // fishing: the rod instead (scr_kd_fish)   // held by a player who isn't dropped in yet (KD Lobby intro)
if (!equipped)
{
    // lying in the room: gentle float + a highlight in the weapon's RARITY colour (kd_weapon_rarity):
    // white Common, blue Rare, purple Epic, gold Legendary - outline, soft outer glow, coloured shadow, sparkles
    var _oy  = sin(degtorad(bob)) * 2.5 - 4;                 // levitates slowly up and down
    var _rar = kd_weapon_rarity(weapon_key);
    var _rc  = kd_gear_rarity()[_rar].col;
    var _pl  = 0.5 + 0.5 * sin(degtorad(bob * 2));           // 0..1 pulse
    // coloured shadow on the floor
    draw_set_alpha(0.22 + 0.1 * _pl);
    draw_set_colour(_rc);
    draw_ellipse(x - 11, y + 1, x + 11, y + 4, false);
    // soft glow round it (stronger for rarer weapons)
    gpu_set_blendmode(bm_add);
    draw_set_alpha(1);
    draw_circle_colour(x, y + _oy - 2, 14 + 2 * _rar, merge_colour(c_black, _rc, (0.18 + 0.07 * _rar) * (0.7 + 0.3 * _pl)), c_black, false);
    gpu_set_blendmode(bm_normal);
    // outer ring: the sprite 2 px out, faint
    gpu_set_fog(true, _rc, 0, 1);
    var _oa = (0.18 + 0.08 * _rar) * (0.6 + 0.4 * _pl);
    draw_sprite_ext(sprite_index, 0, x - 2, y + _oy, 1, 1, 0, c_white, _oa);
    draw_sprite_ext(sprite_index, 0, x + 2, y + _oy, 1, 1, 0, c_white, _oa);
    draw_sprite_ext(sprite_index, 0, x, y + _oy - 2, 1, 1, 0, c_white, _oa);
    draw_sprite_ext(sprite_index, 0, x, y + _oy + 2, 1, 1, 0, c_white, _oa);
    // the outline: 1 px all round, solid in the rarity colour, pulsing gently
    var _hl = 0.8 + 0.2 * _pl;
    draw_sprite_ext(sprite_index, 0, x - 1, y + _oy, 1, 1, 0, c_white, _hl);
    draw_sprite_ext(sprite_index, 0, x + 1, y + _oy, 1, 1, 0, c_white, _hl);
    draw_sprite_ext(sprite_index, 0, x, y + _oy - 1, 1, 1, 0, c_white, _hl);
    draw_sprite_ext(sprite_index, 0, x, y + _oy + 1, 1, 1, 0, c_white, _hl);
    gpu_set_fog(false, c_white, 0, 0);
    draw_sprite_ext(sprite_index, 0, x, y + _oy, 1, 1, 0, c_white, 1);
    // Epic / Legendary: little sparkles drifting up round it
    if (_rar >= 2)
    {
        draw_set_colour(merge_colour(_rc, c_white, 0.4));
        for (var _s = 0; _s < _rar; _s++)
        {
            var _st = (bob * 2 + _s * 120) mod 360;                       // each rises for a while, then starts again
            draw_set_alpha(1 - _st / 360);
            var _sx = x + sin(degtorad(_s * 137 + bob)) * 10, _sy = y + _oy - 2 - _st / 30;
            draw_rectangle(_sx, _sy - 1, _sx, _sy + 1, false);
            draw_rectangle(_sx - 1, _sy, _sx + 1, _sy, false);
        }
    }
    draw_set_alpha(1);
    draw_set_colour(c_white);
    exit;
}
if (!visible) exit;

// squash & stretch with the player holding it (every exit below puts the matrix back).
// The laser beam is drawn after the matrix is reset, so it still hits where it really hits.
var _sq = kd_squash_draw_begin(owner);
kd_axefx_glow(weapon_key, x, y, image_angle, weapon.muzzle_x);   // hot / icy / charged blades glow (scr_kd_axefx)

if (weapon.type == "melee")
{
    // slash trail: a fading arc from where the swing started to the blade now
    if (swing_t > 0)
    {
        var _k  = swing_t / weapon.swing_time;       // 1 -> 0
        var _r  = weapon.muzzle_x;
        var _n  = 10;
        var _px = x + lengthdir_x(_r, swing_from);
        var _py = y + lengthdir_y(_r, swing_from);
        for (var _i = 1; _i <= _n; _i++)
        {
            var _a  = swing_from + angle_difference(image_angle, swing_from) * (_i / _n);
            var _nx = x + lengthdir_x(_r, _a);
            var _ny = y + lengthdir_y(_r, _a);
            draw_set_alpha((_i / _n) * 0.75 * _k);
            draw_set_colour(merge_colour(weapon.trail, c_white, _i / _n));   // (each blade its own colour - the axes)
            draw_line_width(_px, _py, _nx, _ny, 1 + 2 * (_i / _n));
            _px = _nx;
            _py = _ny;
        }
        draw_set_alpha(1);
        draw_set_colour(c_white);
    }
    draw_sprite_ext(sprite_index, 0, round(x), round(y), wsq, image_yscale / wsq, image_angle, (variable_instance_exists(id, "weapon") && is_struct(weapon) && variable_struct_exists(weapon, "tint")) ? weapon.tint : c_white, kd_player_blink_alpha(owner));   // wsq = weapon squash & stretch
    if (_sq) kd_squash_draw_end();
    exit;
}

draw_sprite_ext(sprite_index, 0, round(x), round(y), wsq, image_yscale / wsq, image_angle, (variable_instance_exists(id, "weapon") && is_struct(weapon) && variable_struct_exists(weapon, "tint")) ? weapon.tint : c_white, kd_player_blink_alpha(owner));   // wsq = weapon squash & stretch
if (_sq) kd_squash_draw_end();

// magnet gun: the field and the glow round what it holds (scr_kd_magnet)
if (weapon.type == "magnet") kd_magnet_draw();

// laser beam: soft glow + bright core + flickering hit point
if (weapon.type == "beam" && beam_on > 0)
{
    gpu_set_blendmode(bm_add);
    draw_set_colour(weapon.colour);
    draw_set_alpha(0.3 + random(0.15));
    draw_line_width(beam_x1, beam_y1, beam_x2, beam_y2, 5);
    draw_set_alpha(0.8);
    draw_line_width(beam_x1, beam_y1, beam_x2, beam_y2, 2);
    draw_set_colour(c_white);
    draw_set_alpha(1);
    draw_line_width(beam_x1, beam_y1, beam_x2, beam_y2, 1);
    draw_set_colour(weapon.colour);
    draw_set_alpha(0.7);
    draw_circle(beam_x2, beam_y2, random_range(2, 4), false);
    gpu_set_blendmode(bm_normal);
    draw_set_alpha(1);
    draw_set_colour(c_white);
}

if (flash > 0)
{
    var _mx = x + lengthdir_x((weapon.muzzle_x + 1) * wsq, aim_dir) + lengthdir_x(weapon.muzzle_y * image_yscale, aim_dir - 90);
    var _my = y + lengthdir_y((weapon.muzzle_x + 1) * wsq, aim_dir) + lengthdir_y(weapon.muzzle_y * image_yscale, aim_dir - 90);
    draw_sprite_ext(spr_muzzle, 0, _mx, _my, 1, 1, aim_dir, weapon.colour, 1);
}
// the flamethrower's FIRE STREAM ("Flamethrower" pack, spr_fx_flamethrower): a looping jet of flame from the
// barrel along the aim, about as long as the flame particles fly (they do the damage); it fades as you let go
if (flame_on > 0)
{
    var _fx = x + lengthdir_x((weapon.muzzle_x - 1) * wsq, aim_dir) + lengthdir_x(weapon.muzzle_y * image_yscale, aim_dir - 90);
    var _fy = y + lengthdir_y((weapon.muzzle_x - 1) * wsq, aim_dir) + lengthdir_y(weapon.muzzle_y * image_yscale, aim_dir - 90);
    var _fa = min(1, flame_on / 3);
    draw_sprite_ext(spr_fx_flamethrower, floor(flame_f), _fx, _fy, 1.2, 1.1 * image_yscale, aim_dir, c_white, _fa);
    gpu_set_blendmode(bm_add);                                            // a soft glow on top
    draw_sprite_ext(spr_fx_flamethrower, floor(flame_f), _fx, _fy, 1.2, 1.1 * image_yscale, aim_dir, c_white, 0.25 * _fa);
    gpu_set_blendmode(bm_normal);
}
// the animated muzzle flash (pvfx): a burst out of the barrel that turns into a little smoke puff
if (muzzle_k > 0)
{
    var _mx2 = x + lengthdir_x((weapon.muzzle_x + 1) * wsq, aim_dir) + lengthdir_x(weapon.muzzle_y * image_yscale, aim_dir - 90);
    var _my2 = y + lengthdir_y((weapon.muzzle_x + 1) * wsq, aim_dir) + lengthdir_y(weapon.muzzle_y * image_yscale, aim_dir - 90);
    draw_sprite_ext(spr_fx_muzzle, floor(muzzle_k - 1), _mx2, _my2, 0.6, 0.6 * image_yscale, aim_dir, c_white, 1);
}
