/// KDlab1 world: the rooms, doors between them, health, face icons and name plates.
///
///   rm_title    title screen (room 1)
///   rm_lobby    KD Lobby (first room after the title screen)
///   rm_select   Character Lab
///   rm_main     KD Lab (office, control room, basement)
///   rm_range    Training Range (test dummies)
///   rm_rooftop  Rooftop
///   rm_showcase Showcase Hall (after choosing your character): statues link to the games
///   rm_kl       Kuala Lumpur street

// ---------------- DOORS ----------------
/// which room a door station leads to
function kd_door_dest(_station)
{
    switch (_station)
    {
        case "door_lab":                                   // Character Lab -> Showcase -> street -> KD Lab
            if (room == rm_lobby)    return rm_select;      // lobby lift -> Character Lab
            if (room == rm_select)   return rm_showcase;
            if (room == rm_showcase) return rm_kl;
            return rm_main;
        case "door_select":                                // KD Lab -> street -> Showcase -> Character Lab
            if (room == rm_main) return rm_kl;
            if (room == rm_kl)   return rm_showcase;
            return rm_select;
        case "door_lobby":  return rm_lobby;
        case "door_range":  return rm_range;
        case "door_roof":   return rm_rooftop;
        case "door_back":   return rm_main;
        case "door_dungeon": return rm_dungeon;
    }
    return -1;
}

function kd_is_door(_station)
{
    return string_copy(_station, 1, 5) == "door_";
}

/// go through a door (remembers where you came from, so you arrive at the matching door)
function kd_use_door(_station)
{
    var _dest = kd_door_dest(_station);
    if (_dest == -1) return;
    if (_station == "door_dungeon") kd_run_start();      // new Neon Dungeon run
    global.kd_prev_room = room;
    kd_sfx(snd_door, 0.03);
    room_goto(_dest);
}

/// called at Room Start: put the player at the door that leads back to the room they came from
function kd_place_player_at_door()
{
    if (global.kd_prev_room == -1 || !instance_exists(obj_player)) return;
    var _from = global.kd_prev_room;
    var _door = noone;
    with (obj_station) if (kd_is_door(station) && kd_door_dest(station) == _from) _door = id;
    if (_door != noone)
    {
        with (obj_player)
        {
            x = _door.x;
            y = _door.y;
            xstart = x;            // respawn here if knocked out
            ystart = y;
        }
    }
    global.kd_prev_room = -1;
    // just chose a character: arrive with a power-up burst
    if (variable_global_exists("kd_arrive_fx") && global.kd_arrive_fx)
    {
        global.kd_arrive_fx = false;
        with (obj_player) kd_vfx_powerup(id);
    }
}

/// a simple pixel door (used by the doors that are not painted in the room background)
function kd_draw_door(_x, _y, _light)
{
    var _x1 = _x - 9;
    var _y1 = _y - 31;
    draw_set_colour(make_colour_rgb(24, 28, 32));
    draw_rectangle(_x1 - 1, _y1 - 1, _x + 9, _y - 1, false);          // frame
    draw_set_colour(make_colour_rgb(70, 81, 106));
    draw_rectangle(_x1 + 1, _y1 + 1, _x + 7, _y - 1, false);          // door
    draw_set_colour(make_colour_rgb(98, 110, 140));
    draw_rectangle(_x1 + 3, _y1 + 3, _x + 5, _y1 + 13, true);         // upper panel
    draw_rectangle(_x1 + 3, _y1 + 16, _x + 5, _y - 4, true);          // lower panel
    draw_set_colour(make_colour_rgb(203, 189, 188));
    draw_rectangle(_x + 4, _y - 16, _x + 5, _y - 15, false);          // handle
    draw_set_colour(_light);
    draw_rectangle(_x1 + 2, _y1 - 5, _x + 6, _y1 - 3, false);         // exit light
    draw_set_colour(c_white);
}

// ---------------- HEALTH ----------------
/// damage a person; at 0 HP they are "knocked out" for a few seconds, then get back up
function kd_npc_damage(_npc, _dmg)
{
    with (_npc)
    {
        if (ko > 0) return;
        var _dealt = _dmg * kd_dmg_mult();           // skill: Sharp Shooter, gear, buffs
        // gear (scr_kd_gear): crit chance = double damage, lifesteal = heal a share of what you deal
        var _is_crit = (_dealt > 0 && random(1) < kd_gear_bonus("crit"));
        if (_is_crit) { _dealt *= 2; kd_shake(3); kd_sfx_p(snd_hit, 1.6, 0.05, 0.7); }   // a crit: double damage, a harder shake, a sharp hit sound
        var _took = min(_dealt, hp);                 // (lifesteal only counts the HP it really lost)
        hp = max(0, hp - _dealt);
        kd_dmg_number(id, _dealt, _is_crit);         // the number pops up - with the CRIT! mark on a crit (scr_kd_hitfx)
        var _ls = kd_gear_bonus("lifesteal");
        if (_ls > 0 && _took > 0) with (obj_player) if (hp > 0) hp = min(hp_max, hp + _took * _ls);
        if (hp <= 0)
        {
            kd_chips_add(1);                         // a chip for every knock-out
            ko     = 240;
            burn   = 0;
            freeze = 0;
            shock  = 0;
            walking = false;
            bubble_text  = choose("I need a coffee break...", "Going offline...", "404: energy not found", "Brb, rebooting");
            bubble_timer = 120;
        }
    }
}

/// damage the player (explosions). Regenerates after a short rest; at 0 HP you respawn.
/// (_sx, _sy) = where the hit came from: the shield (F) blocks it and ripples there.
function kd_player_damage(_dmg, _sx, _sy)
{
    with (obj_player)
    {
        if (kd_shield_up(shield_fx))
        {
            if (!is_undefined(_sx)) kd_shield_hit(shield_fx, _sx, _sy);
            return;
        }
        if (invul > 0) return;
        if (kd_dlg_active()) return;                         // no hits while you're talking to someone (scr_kd_dialog)
        if (kd_tut_active()) return;                         // ...or while BYTE is teaching you (scr_kd_tutorial)
        _dmg = round(_dmg * kd_buff_mult("taken") * (1 - min(0.6, kd_gear_bonus("armor"))));   // buffs / debuffs (scr_kd_buffs) + gear armour (scr_kd_gear, max 60%)
        hp = max(0, hp - _dmg);
        if (random(1) < KD_HIT_DEBUFF_CHANCE) kd_buff_random_bad();   // a hit can leave you with a debuff
        hurt_t    = 0;
        invul     = 20;
        hit_flash = 10;
        hit_blink = KD_HIT_BLINK;
        kd_shake(min(10, 4 + _dmg * 0.2));
        if (!is_undefined(_sx)) kd_cam_kick(point_direction(_sx, _sy, x, y - 13), 2.5);
        global.kd_flash = max(global.kd_flash, 0.15);
        if (hp <= 0)
        {
            if (kd_net_duel_on()) { hp = hp_max; if (room == rm_duel_tower) kd_tower_knock(id); else kd_net_duel_lost(); return; }   // lost an online duel (scr_kd_net): no knock-out
            if (room == rm_dungeon) { hp = hp_max; kd_run_end(false); return; }
            hp  = hp_max;
            x   = xstart;
            y   = ystart;
            vsp = 0;
            hsp = 0;
            mode = "normal";
            tumble = undefined;
            kd_toast("You got knocked out and respawned. Careful with explosives!", make_colour_rgb(255, 110, 110));
            global.kd_flash = 0.5;
        }
    }
}

function kd_hp_colour(_frac)
{
    if (_frac > 0.5)  return make_colour_rgb(64, 226, 110);
    if (_frac > 0.25) return make_colour_rgb(255, 204, 64);
    return make_colour_rgb(235, 64, 80);
}

// ---------------- FACE ICON ----------------
/// draws just the head of a look (hair, face, skin) into a square of _size pixels at (_x, _y) top-left
function kd_draw_face_icon(_x, _y, _look, _size)
{
    var _d = kd_custom_data();
    var _l = 6;         // head area inside the 32x32 character layers
    var _t = 0;
    var _w = 20;
    var _h = 20;
    var _s = _size / _w;
    var _hb = _d.hair_back_spr[_look.hair];
    if (_hb != -1) draw_sprite_part_ext(_hb, _look.hair_col * 2, _l, _t, _w, _h, _x, _y, _s, _s, c_white, 1);
    draw_sprite_part_ext(spr_cz_body, _look.skin, _l, _t, _w, _h, _x, _y, _s, _s, c_white, 1);
    draw_sprite_part_ext(_d.top_spr[_look.top], _look.top_col, _l, _t, _w, _h, _x, _y, _s, _s, c_white, 1);
    draw_sprite_part_ext(_d.face_spr[_look.face], _look.skin, _l, _t, _w, _h, _x, _y, _s, _s, c_white, 1);
    draw_sprite_part_ext(_d.hair_spr[_look.hair], _look.hair_col, _l, _t, _w, _h, _x, _y, _s, _s, c_white, 1);
}

// ---------------- NAME PLATE (under the feet) ----------------
/// GUI: [face] Name  +  health bar, centred just below a character's feet
/// NAME TAG under a character (Draw GUI), in the inventory's style: a near-black slate card with pixel-rounded
/// corners, a 1 px grey-blue edge and a soft glow in the character's colour, a colour stripe down the left,
/// the name in white with a glow, a small tag chip (YOU / VS / NPC), corner brackets, a notch pointing up at the
/// character, and a segmented health bar (bright top edge, darker bottom, ticks every 10%).
/// _name_col = the character's colour (me: teal, others: light blue, duel foe: red, NPCs: blue)
function kd_draw_nameplate(_wx, _wy, _name, _look, _hp, _hp_max, _name_col, _ko, _tag = "")
{
    var _cam = view_camera[0];
    var _s   = 1280 / camera_get_view_width(_cam);
    var _gx  = round((_wx - camera_get_view_x(_cam)) * _s);
    var _gy  = round((_wy - camera_get_view_y(_cam)) * _s) + 6;
    if (_gx < -120 || _gx > 1280 + 120 || _gy < -40 || _gy > 720 + 10) return;

    draw_set_font(KD_FONT_TEXT);
    draw_set_halign(fa_left);
    draw_set_valign(fa_top);
    var _ts  = 0.72;                                    // (never smaller than before)
    var _tgs = 0.5;
    var _nw  = string_width(_name) * _ts, _nh = string_height("A") * _ts;
    var _cw  = (_tag == "") ? 0 : string_width(_tag) * _tgs + 8;      // the chip
    var _iw  = max(64, _nw + ((_cw > 0) ? _cw + 6 : 0));               // inner width
    var _x1  = _gx - floor(_iw / 2) - 9, _x2 = _gx + ceil(_iw / 2) + 7;
    var _y1  = _gy + 4;
    var _by  = _y1 + 5 + _nh + 2;                                       // the health bar row
    var _y2  = _by + 6 + 5;

    // soft glow in the character's colour, then the slate card (pixel-rounded corners, like the inventory cells)
    kd_glow_rect(_x1, _y1, _x2, _y2, _name_col, 0.55);
    draw_set_alpha(0.93);
    draw_set_colour(KD_INV_INK);
    draw_rectangle(_x1 + 2, _y1, _x2 - 2, _y2, false);
    draw_rectangle(_x1, _y1 + 2, _x2, _y2 - 2, false);
    draw_rectangle(_x1 + 1, _y1 + 1, _x2 - 1, _y2 - 1, false);
    // a faint sheen on the top half
    draw_set_alpha(0.35);
    draw_set_colour(KD_INV_PANEL);
    draw_rectangle(_x1 + 2, _y1 + 1, _x2 - 2, _y1 + (_y2 - _y1) div 2, false);
    draw_set_alpha(1);
    // edge: 1 px grey-blue with the corner pixels left out
    draw_set_colour(KD_INV_LINE);
    draw_rectangle(_x1 + 2, _y1, _x2 - 2, _y1, false);
    draw_rectangle(_x1 + 2, _y2, _x2 - 2, _y2, false);
    draw_rectangle(_x1, _y1 + 2, _x1, _y2 - 2, false);
    draw_rectangle(_x2, _y1 + 2, _x2, _y2 - 2, false);
    draw_point(_x1 + 1, _y1 + 1); draw_point(_x2 - 1, _y1 + 1); draw_point(_x1 + 1, _y2 - 1); draw_point(_x2 - 1, _y2 - 1);
    // the notch pointing up at the character (sits on the top edge)
    draw_set_colour(KD_INV_INK);
    draw_triangle(_gx - 5, _y1 + 1, _gx + 5, _y1 + 1, _gx, _y1 - 4, false);
    draw_set_colour(_name_col);
    draw_line(_gx - 5, _y1, _gx, _y1 - 5); draw_line(_gx + 5, _y1, _gx, _y1 - 5);
    // colour stripe down the left (bright top, darker bottom) + corner brackets in the colour
    draw_rectangle_colour(_x1 + 2, _y1 + 3, _x1 + 3, _y2 - 3, _name_col, _name_col, merge_colour(_name_col, KD_INV_INK, 0.5), merge_colour(_name_col, KD_INV_INK, 0.5), false);
    draw_set_colour(_name_col);
    var _b = 4;
    draw_rectangle(_x2 - 1 - _b, _y1 - 1, _x2 + 1, _y1 - 1, false); draw_rectangle(_x2 + 1, _y1 - 1, _x2 + 1, _y1 - 1 + _b, false);
    draw_rectangle(_x2 - 1 - _b, _y2 + 1, _x2 + 1, _y2 + 1, false); draw_rectangle(_x2 + 1, _y2 + 1 - _b, _x2 + 1, _y2 + 1, false);
    draw_rectangle(_x1 - 1, _y2 + 1, _x1 - 1 + _b, _y2 + 1, false);

    // the name: white with a glow in the character's colour
    var _tx = _x1 + 8;
    kd_glow_text(_tx, _y1 + 3, _name, KD_INV_TITLE, _ts, 0.75, _name_col);
    // the chip on the right of the name
    if (_cw > 0)
    {
        var _cx2 = _x2 - 5, _cx1 = _cx2 - _cw, _cy1 = _y1 + 4, _cy2 = _cy1 + string_height("A") * _tgs + 3;
        draw_set_colour(merge_colour(_name_col, KD_INV_INK, 0.72));
        draw_rectangle(_cx1 + 1, _cy1, _cx2 - 1, _cy2, false); draw_rectangle(_cx1, _cy1 + 1, _cx2, _cy2 - 1, false);
        draw_set_colour(_name_col);
        draw_set_halign(fa_center);
        draw_text_transformed((_cx1 + _cx2) / 2, _cy1 + 2, _tag, _tgs, _tgs, 0);
        draw_set_halign(fa_left);
    }

    // health bar: dark track, 1 px edge, fill with a bright top + darker bottom, ticks every 10%
    var _bx1 = _x1 + 8, _bx2 = _x2 - 6, _bw = _bx2 - _bx1;
    draw_set_colour(make_colour_rgb(6, 7, 11));
    draw_rectangle(_bx1, _by, _bx2, _by + 5, false);
    if (_ko)
    {
        draw_set_colour(KD_INV_FAINT);
        for (var _k = _bx1 + 1; _k < _bx2; _k += 4) draw_rectangle(_k, _by + 1, _k + 1, _by + 4, false);   // hatched: knocked out
        draw_set_halign(fa_right);
        draw_set_colour(KD_INV_DIM);
        draw_text_transformed(_bx2, _y1 + 4, "KO", _tgs, _tgs, 0);
        draw_set_halign(fa_left);
    }
    else
    {
        var _f = clamp(_hp / max(1, _hp_max), 0, 1);
        var _hc = kd_hp_colour(_f);
        var _fx = _bx1 + 1 + round((_bw - 2) * _f);
        if (_fx > _bx1 + 1)
        {
            draw_set_colour(_hc);
            draw_rectangle(_bx1 + 1, _by + 1, _fx, _by + 4, false);
            draw_set_colour(merge_colour(_hc, c_white, 0.45));
            draw_rectangle(_bx1 + 1, _by + 1, _fx, _by + 1, false);
            draw_set_colour(merge_colour(_hc, c_black, 0.35));
            draw_rectangle(_bx1 + 1, _by + 4, _fx, _by + 4, false);
            gpu_set_blendmode(bm_add);                                          // a little glow on the fill
            draw_set_alpha(0.25); draw_set_colour(_hc);
            draw_rectangle(_bx1, _by - 1, _fx + 1, _by + 6, true);
            draw_set_alpha(1);
            gpu_set_blendmode(bm_normal);
        }
        draw_set_colour(make_colour_rgb(6, 7, 11));
        for (var _k = 1; _k < 10; _k++) { var _tkx = _bx1 + round(_bw * _k / 10); draw_rectangle(_tkx, _by + 1, _tkx, _by + 4, false); }
    }
    draw_set_colour(KD_INV_LINE);
    draw_rectangle(_bx1 - 1, _by - 1, _bx2 + 1, _by + 6, true);
    draw_set_colour(c_white);
    draw_set_alpha(1);
}


/// HIT FLICKER: for KD_HIT_BLINK steps after a hit the player (body, arms, gun) blinks between see-through and solid
#macro KD_HIT_BLINK      48     // how long it flickers (steps)
#macro KD_HIT_BLINK_RATE 4      // steps per on / off
#macro KD_HIT_BLINK_LOW  0.3    // the see-through opacity
function kd_player_blink_alpha(_p)
{
    if (!instance_exists(_p) || _p.object_index != obj_player || !variable_instance_exists(_p, "hit_blink") || _p.hit_blink <= 0) return 1;
    return ((_p.hit_blink div KD_HIT_BLINK_RATE) mod 2 == 0) ? KD_HIT_BLINK_LOW : 1;
}

/// KD Lobby: the painted lobby (spr_lobby_bg, 879x481). obj_game Room Start lays the floors, stairs and ladders
/// over the picture, and puts the door, the people and you where they belong in it.
///   ground y 432 | middle floors y 284 | upper floors y 154
function kd_lobby_build()
{
    if (room != rm_lobby) return;
    // the lobby is drawn in code now (scr_kd_lobbyart): run it on the Background layer, hide the old picture
    var _bl = layer_get_id("Background");
    if (_bl != -1) { layer_script_begin(_bl, kd_lobby_art_draw); var _be = layer_background_get_id(_bl); if (_be != -1) layer_background_visible(_be, false); }
    with (obj_solid) instance_destroy();
    with (obj_jump_pad) instance_destroy();
    with (obj_grapple_point) instance_destroy();
    with (obj_stairs) instance_destroy();
    with (obj_ladder) instance_destroy();
    var _solid = function(_x1, _y1, _x2, _y2) { var _o = instance_create_depth(_x1, _y1, 0, obj_solid); _o.image_xscale = _x2 - _x1; _o.image_yscale = _y2 - _y1; };
    var _floor = function(_x1, _x2, _y)        { var _o = instance_create_depth(_x1, _y, 0, obj_oneway); _o.image_xscale = _x2 - _x1; _o.image_yscale = 6; _o.visible = false; };
    var _ladder = function(_x1, _x2, _y1, _y2) { var _o = instance_create_depth(_x1, _y1, 0, obj_ladder); _o.image_xscale = _x2 - _x1; _o.image_yscale = _y2 - _y1; };
    var _stairs = function(_bx, _by, _tx, _ty)
    {
        var _o = instance_create_depth(min(_bx, _tx), _ty, 0, obj_stairs);
        _o.image_xscale = abs(_tx - _bx); _o.image_yscale = _by - _ty;
        _o.bottom_x = _bx; _o.bottom_y = _by; _o.top_x = _tx; _o.top_y = _ty;
    };
    _solid(-40, 432, room_width + 40, room_height + 40);      // the street-level floor
    _solid(-40, -200, 30, 384);                                 // outer walls (the left one has a way out at street level: TAMAN NEON, scr_kd_pond)
    _solid(-80, 384, -30, 432);
    _solid(846, -200, room_width + 40, 384);                   // the right wall: a way out at street level too (HENTIAN BAS, scr_kd_busstop)
    _solid(room_width + 30, 384, room_width + 80, 432);
    _solid(-40, -200, room_width + 40, 34);                     // roof
    _floor(36, 386, 284);                                       // middle: KEDAI KOPI side
    _floor(414, 846, 284);                                      // middle: the bridge + LOBI UTAMA side
    _floor(36, 192, 154);                                       // top: lift on the left
    _floor(570, 846, 154);                                      // top: the balcony + the lounge
    _stairs(322, 284, 190, 154);                                // top-left stairs (rise to the left)
    _stairs(472, 432, 662, 284);                                // the big stairs down to the street
    _ladder(398, 413, 276, 432);                                // ladder by the bridge
    _ladder(673, 689, 146, 284);                                // ladder up to the balcony
    with (obj_station_door_lab) { x = 790; y = 284; }
    with (obj_station_pets)     { x = 124; y = 284; }
    with (obj_kd_girl_npc)      { x = 236; y = 432; xstart = x; ystart = y; }
    with (obj_kd_npc) if (object_index == obj_kd_npc) { x = 600; y = 432; xstart = x; ystart = y; }
    kd_pond_init();
    kd_stop_init();
    with (obj_player)           { x = global.kd_from_pond ? 44 : (global.kd_from_stop ? room_width - 40 : 340); y = 432; xstart = x; ystart = y; if (global.kd_from_pond) facing = 1; if (global.kd_from_stop) facing = -1; }
    global.kd_from_pond = false;
    global.kd_from_stop = false;
}
