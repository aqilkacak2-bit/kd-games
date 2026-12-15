/// obj_player - Draw
if (global.kd_intro_hide) exit;          // not dropped in yet (KD Lobby intro)
var _ia = image_alpha;                   // (restored at the end)
image_alpha *= kd_player_blink_alpha(id); // hit flicker: see-through / solid
var _tm = kd_tumble_draw_begin(id);      // blast tumble: turn the whole drawing
var _sq = kd_squash_draw_begin(id);      // squash & stretch on jumps / landings (off while tumbling)
var _shadow = (mode != "normal") || on_ground;

// jetpack on the back (once unlocked): spr_jetpack  0 = off, 1 / 2 = flame
if (kd_skill_has("jetpack"))
{
    var _bx = x - facing * 6;
    var _by = y - recoil_lift - 14;
    var _jf = 0;
    if (jet_on) _jf = 1 + (jet_t div 3) mod 2;           // flame flickers between frames 1 and 2
    if (jet_on)
    {
        gpu_set_blendmode(bm_add);
        draw_circle_colour(_bx, _by + 12, 9, make_colour_rgb(40, 90, 10), c_black, false);
        gpu_set_blendmode(bm_normal);
    }
    draw_sprite_ext(spr_jetpack, _jf, _bx, _by, facing, 1, 0, c_white, image_alpha);
    // fuel gauge when not full
    if (jet_fuel < jet_fuel_max)
    {
        var _gx = x - facing * 15;
        draw_set_colour(make_colour_rgb(30, 34, 44));
        draw_rectangle(_gx, _by - 6, _gx + 1, _by + 6, false);
        draw_set_colour((jet_fuel < 30) ? make_colour_rgb(255, 90, 90) : make_colour_rgb(160, 240, 80));
        draw_rectangle(_gx, _by + 6 - 12 * jet_fuel / jet_fuel_max, _gx + 1, _by + 6, false);
    }
    draw_set_colour(c_white);
}
// directional light (scr_kd_light): a glowing edge on the side facing the light, drawn just behind the body
var _rl = kd_light_rim_begin(x, y - 14);
if (_rl.k > 0) { kd_draw(x + _rl.dx, y - recoil_lift + _rl.dy, facing, state, anim_frame, look, 1, c_white, kd_light_rim_alpha(_rl) * image_alpha, false, KD_ARM_NONE); kd_light_rim_end(); }
kd_draw(x, y - recoil_lift, facing, state, anim_frame, look, 1, image_blend, image_alpha, _shadow, KD_ARM_NONE);   // arm = obj_hand; recoil_lift = small hop when shooting down

// facial expression (scr_kd_emote) on the face - BEFORE the hurt flash, so the flash covers it like the rest of the body
kd_emote_face_draw(x, y - recoil_lift + draw_bob, facing, look, emote, KD_EMOTE_TIME - emote_t, image_blend, image_alpha);

// tinted by the light it stands in
if (kd_light_tint_begin(_rl)) { kd_draw(x, y - recoil_lift, facing, state, anim_frame, look, 1, c_white, kd_light_tint_alpha(_rl) * image_alpha, false, KD_ARM_NONE); kd_light_rim_end(); }

// flash when hurt (the whole silhouette, the emote face included): bright WHITE for the first frames, then red, fading out
if (hit_flash > 0)
{
    gpu_set_fog(true, (hit_flash > 7) ? c_white : make_colour_rgb(255, 60, 60), 0, 1);
    kd_draw(x, y - recoil_lift, facing, state, anim_frame, look, 1, c_white, ((hit_flash > 7) ? 0.9 : 0.25 + 0.5 * hit_flash / 7) * image_alpha, false, KD_ARM_NONE);
    gpu_set_fog(false, c_white, 0, 0);
}
if (_tm) kd_tumble_draw_end();
if (_sq) kd_squash_draw_end();
// POISONED (the Poison debuff): a toxic green bubbling + skull round your feet ("poison" pack, spr_fx_poison),
// looping while it lasts and fading out over its last half second
var _pz = kd_buff_left(KD_BUFF_POISON);
if (_pz > 0)
{
    var _pf = (current_time / (1000 / sprite_get_speed(spr_fx_poison))) mod sprite_get_number(spr_fx_poison);
    draw_sprite_ext(spr_fx_poison, floor(_pf), round(x), round(y), 1, 1, 0, c_white, min(1, _pz / 30));
}
// the emote's speech bubble over the head (not squashed / turned)
kd_emote_bubble_draw(id);
image_alpha = _ia;
