/// scr_kd_hitfx - damage numbers + the sprite effects (hit slash, landing smoke)
///
///   kd_dmg_number(target, amount)     a bold number with a black outline pops up over whoever got hit.
///                                     Sized and kicked by its damage, away from the attacker.
///                                     Hits close together add up into one number.
///   kd_sprfx(sprite, x, y, angle, scale)   plays a sprite once, then removes itself (obj_kd_sprfx)
///   kd_hit_fx(npc, dir)                    spr_hit_enemy_effect on a hit, turned along the shot
///   kd_land_fx(x, y, scale)                spr_landing_smoke_effect at someone's feet
///
/// obj_game: End Step -> kd_dmg_numbers_step()     Draw GUI -> kd_dmg_numbers_draw()

// ---------- damage numbers ----------
// Hits close together on one target add into one number. The bigger the hit:
//   bigger text, a harder kick (it recoils up and AWAY from the attacker, then falls back under gravity),
//   more tilt and shake, a warmer colour, and it stays a little longer. Then it shrinks and fades away.
#macro KD_DMG_LIFE      42      // steps a small number stays (big hits stay up to +24 more)
#macro KD_DMG_BIG       60      // damage that counts as a "full size" hit
#macro KD_DMG_SIZE_MIN  0.5     // text size of a tiny hit   (times KD_FONT_NUM: 0.5 = 8 px, Press Start 2P's native size)
#macro KD_DMG_SIZE_MAX  1.25    // text size of a KD_DMG_BIG hit (20 px)
#macro KD_DMG_CRIT      25      // a hit this big (or bigger) is drawn warm orange (a REAL crit - kd_dmg_number(..., true) - gets the CRIT! mark)
#macro KD_DMG_MERGE     12      // hits on the same target within this many steps add into ONE number (it grows + kicks again)
#macro KD_DMG_MAX       12      // most numbers on screen at once (the oldest goes first)
#macro KD_HIT_FX_SCALE  0.6     // size of the hit slash
global.kd_dmg_nums = [];

/// 0..1: how big a hit this is
function kd_dmg_weight(_v) { return clamp(sqrt(max(0, _v) / KD_DMG_BIG), 0, 1); }

/// _crit = true: a critical hit (gear crit chance, kd_npc_damage) -> the number gets the CRIT! mark
function kd_dmg_number(_target, _amount, _crit = false)
{
    if (_amount <= 0 || !instance_exists(_target)) return;
    var _ax = _target.x;
    var _ay = min(_target.y - 30, _target.bbox_top - 2);

    // the number flies AWAY from whoever hit it (the opposite side from the attacker)
    var _side = choose(-1, 1);
    if (instance_exists(obj_player) && abs(_ax - obj_player.x) > 1) _side = sign(_ax - obj_player.x);

    // hits close together (shotgun pellets, rapid fire, laser, burning) add into the newest number:
    // it grows, flashes and gets kicked again instead of a new number appearing
    for (var _i = array_length(global.kd_dmg_nums) - 1; _i >= 0; _i--)
    {
        var _n = global.kd_dmg_nums[_i];
        if (_n.tgt != _target || _n.t >= KD_DMG_MERGE) continue;
        _n.val  += _amount;
        if (_crit) { _n.crit = true; _n.critt = 0; }                 // a crit landing in it makes it a crit number
        _n.k     = kd_dmg_weight(_n.val);
        _n.t     = 0;
        _n.life  = KD_DMG_LIFE + round(24 * _n.k);
        _n.punch = 1;
        _n.side  = _side;
        _n.vx    = clamp(_n.vx + _side * (0.05 + 0.15 * kd_dmg_weight(_amount)), -1.2, 1.2);
        _n.vy    = min(_n.vy, -(0.3 + 0.5 * kd_dmg_weight(_amount)));
        return;
    }

    // a new number: kicked away from the attacker, harder for bigger hits
    var _k = kd_dmg_weight(_amount);
    array_push(global.kd_dmg_nums, {
        tgt   : _target,
        val   : _amount,
        k     : _k,
        t     : 0,
        life  : KD_DMG_LIFE + round(24 * _k),
        x     : _ax + _side * random_range(2, 6),
        y     : _ay,
        vx    : _side * (0.15 + 0.5 * _k) + random_range(-0.05, 0.05),
        vy    : -(0.6 + 0.9 * _k) - random(0.15),                   // the recoil: a small hop up
        side  : _side,
        punch : 1,                                                   // 1 = just hit (scale pop + shake), eases to 0
        seed  : random(1000),
        shown : _amount * 0.3,                                       // the number ticks up from here to val
        crit  : _crit,                                               // a critical hit: CRIT! mark, gold-red, a sparkle burst
        critt : 0                                                    // steps since it became a crit (the mark pops in)
    });
    if (array_length(global.kd_dmg_nums) > KD_DMG_MAX) array_delete(global.kd_dmg_nums, 0, 1);
}

function kd_dmg_numbers_step()
{
    if (!variable_global_exists("kd_dmg_nums")) global.kd_dmg_nums = [];
    for (var _i = array_length(global.kd_dmg_nums) - 1; _i >= 0; _i--)
    {
        var _n = global.kd_dmg_nums[_i];
        _n.t += 1;
        _n.x += _n.vx;
        _n.y += _n.vy;
        _n.vx *= 0.85;                                       // air drag
        _n.vy  = min(_n.vy + 0.08, 0);                       // slows to a stop after the hop (no falling)
        _n.punch = max(0, _n.punch - 0.12);
        if (variable_struct_exists(_n, "critt")) _n.critt += 1;
        if (!variable_struct_exists(_n, "shown")) _n.shown = _n.val;
        _n.shown = min(_n.val, _n.shown + max(1, (_n.val - _n.shown) * 0.35));   // count up to the total
        if (_n.life - _n.t < 14) _n.y -= 0.35;               // floats up a little as it fades out
        if (_n.t >= _n.life) array_delete(global.kd_dmg_nums, _i, 1);
    }
}

/// (Draw GUI) the numbers, placed over the world through the camera
function kd_dmg_numbers_draw()
{
    if (!variable_global_exists("kd_dmg_nums") || array_length(global.kd_dmg_nums) == 0) return;
    var _cam = view_camera[0];
    var _cx = camera_get_view_x(_cam), _cy = camera_get_view_y(_cam);
    var _sx = 1280 / camera_get_view_width(_cam), _sy = 720 / camera_get_view_height(_cam);   // world -> GUI (1280 x 720)
    draw_set_font(KD_FONT_NUM);         // Press Start 2P (scr_kd_fonts)
    draw_set_halign(fa_center);
    draw_set_valign(fa_middle);
    for (var _i = 0; _i < array_length(global.kd_dmg_nums); _i++)
    {
        var _n = global.kd_dmg_nums[_i];
        var _v = round(variable_struct_exists(_n, "shown") ? _n.shown : _n.val);
        if (_v <= 0) continue;
        var _k    = _n.k;
        var _crit = variable_struct_exists(_n, "crit") && _n.crit;   // a REAL critical hit
        var _big  = (_n.val >= KD_DMG_CRIT);

        // colours: a glossy two-tone fill (light top -> deeper bottom) and an outline in a dark shade of it.
        // small = white/grey, medium = yellow, big = orange, crit = gold -> red. Flashes white on the hit.
        var _top = c_white, _bot = make_colour_rgb(200, 210, 224);
        if (_crit)          { _top = make_colour_rgb(255, 236, 120); _bot = make_colour_rgb(255, 70, 50); }
        else if (_big || _v >= 14) { _top = make_colour_rgb(255, 214, 120); _bot = make_colour_rgb(255, 128, 40); }
        else if (_v >= 7)   { _top = make_colour_rgb(255, 250, 190); _bot = make_colour_rgb(255, 206, 60); }
        if (_n.punch > 0.7) { _top = c_white; _bot = c_white; }
        var _edge = merge_colour(_bot, c_black, 0.78);

        // size + squash & stretch: it pops in tall and thin, squashes, then wobbles to rest (again on every merged hit)
        var _left = _n.life - _n.t;
        var _sc   = lerp(KD_DMG_SIZE_MIN, KD_DMG_SIZE_MAX, _k) * (_crit ? 1.3 : 1);
        var _sq   = exp(-_n.t * 0.32) * cos(_n.t * 0.95);              // 1 -> wobble -> 0
        var _xs   = _sc * (1 - 0.28 * _sq + 0.25 * _n.punch);
        var _ys   = _sc * (1 + 0.45 * _sq + 0.25 * _n.punch);
        var _a    = clamp(_left / 14, 0, 1);

        // a little shake while it is fresh + a tilt toward the side it was knocked
        var _shake = (0.6 + 1.6 * _k) * _n.punch;
        var _jx = sin(_n.seed + _n.t * 2.7) * _shake;
        var _jy = cos(_n.seed + _n.t * 3.1) * _shake;
        var _ang = -_n.side * ((2 + 6 * _k) * _n.punch + 1.5 * _k);

        var _gx = round((_n.x - _cx) * _sx + _jx);
        var _gy = round((_n.y - _cy) * _sy + _jy);
        var _s  = string(_v) + (_crit ? "!" : "");

        // crit: a spinning 4-point sparkle burst behind the number, fading out fast
        if (_crit && _n.t < 22)
        {
            var _bk = 1 - _n.t / 22;
            var _br = (10 + 22 * _k) * (0.6 + 0.6 * (1 - _bk));
            var _ba = _n.seed + _n.t * 6;
            gpu_set_blendmode(bm_add);
            draw_set_alpha(_a * _bk * 0.9);
            for (var _r = 0; _r < 4; _r++)
            {
                var _d  = _ba + _r * 90;
                var _l  = (_r mod 2 == 0) ? _br : _br * 0.6;
                draw_triangle_colour(_gx + lengthdir_x(3, _d + 90), _gy + lengthdir_y(3, _d + 90),
                                     _gx + lengthdir_x(3, _d - 90), _gy + lengthdir_y(3, _d - 90),
                                     _gx + lengthdir_x(_l, _d), _gy + lengthdir_y(_l, _d),
                                     make_colour_rgb(255, 210, 90), make_colour_rgb(255, 210, 90), c_black, false);
            }
            gpu_set_blendmode(bm_normal);
        }

        // outline (dark shade of the colour) + a black drop shadow, then the two-tone fill
        var _o = max(1, round(_sc * 1.2));
        draw_set_alpha(_a);
        draw_set_colour(c_black);
        draw_text_transformed(_gx + _o, _gy + _o * 2, _s, _xs, _ys, _ang);                         // drop shadow
        draw_set_colour(_edge);
        for (var _ox = -_o; _ox <= _o; _ox += _o)
            for (var _oy = -_o; _oy <= _o; _oy += _o)
                if (_ox != 0 || _oy != 0) draw_text_transformed(_gx + _ox, _gy + _oy, _s, _xs, _ys, _ang);
        draw_text_transformed_colour(_gx, _gy, _s, _xs, _ys, _ang, _top, _top, _bot, _bot, _a);

        // the CRIT! mark: a small gold label above the number, popping in (overshoot) with a glow and a dark outline
        if (_crit)
        {
            var _ct = variable_struct_exists(_n, "critt") ? _n.critt : _n.t;
            var _pop = 1 + 0.6 * exp(-_ct * 0.35) * cos(_ct * 0.9);           // 1.6 -> wobble -> 1
            var _ls = 0.5 * _pop;
            var _ly = _gy - (string_height("0") * _ys * 0.5) - 10;
            gpu_set_blendmode(bm_add);
            draw_set_colour(make_colour_rgb(255, 120, 60));
            draw_set_alpha(_a * 0.35);
            for (var _q = 0; _q < 8; _q++) draw_text_transformed(_gx + lengthdir_x(2, _q * 45), _ly + lengthdir_y(2, _q * 45), "CRIT!", _ls, _ls, _ang * 0.5);
            gpu_set_blendmode(bm_normal);
            draw_set_alpha(_a);
            draw_set_colour(make_colour_rgb(70, 10, 10));
            for (var _ox = -1; _ox <= 1; _ox++) for (var _oy = -1; _oy <= 1; _oy++) if (_ox != 0 || _oy != 0) draw_text_transformed(_gx + _ox, _ly + _oy, "CRIT!", _ls, _ls, _ang * 0.5);
            draw_text_transformed_colour(_gx, _ly, "CRIT!", _ls, _ls, _ang * 0.5, make_colour_rgb(255, 244, 150), make_colour_rgb(255, 244, 150), make_colour_rgb(255, 120, 40), make_colour_rgb(255, 120, 40), _a);
        }
    }
    draw_set_alpha(1);
    draw_set_colour(c_white);
    draw_set_halign(fa_left);
    draw_set_valign(fa_top);
}

/// play a sprite once at (x, y), then it removes itself
function kd_sprfx(_spr, _x, _y, _ang, _scale)
{
    var _f = instance_create_depth(_x, _y, -60, obj_kd_sprfx);
    _f.sprite_index = _spr;
    _f.image_index  = 0;
    _f.image_speed  = 1;
    _f.image_angle  = _ang;
    _f.image_xscale = _scale;
    _f.image_yscale = _scale;
    return _f;
}

/// the hit slash, turned along the shot (the slash in the art runs top-left to bottom-right)
global.kd_hit_pt = undefined;   // set by obj_bullet while it hits someone: the exact spot the bullet touched

function kd_hit_fx(_npc, _dir)
{
    var _boss = (_npc.object_index == obj_robot_boss);
    var _sc = KD_HIT_FX_SCALE * (_boss ? 1.4 : 1);
    var _hx = _npc.x + random_range(-3, 3), _hy = _npc.y - 14 + random_range(-3, 3);
    if (is_array(global.kd_hit_pt))
    {
        // a bullet: the effect goes exactly where it hit (on the big robot that can be any part of its body)
        _hx = global.kd_hit_pt[0];
        _hy = global.kd_hit_pt[1];
    }
    else if (_boss) _hy = _npc.y - 10 + random_range(-6, 6);                         // melee etc.: the robot's chest, not its face
    if (_boss)
    {
        // the boss: its own hit burst (hiteffect.aseprite -> spr_hit_boss), a random quarter turn for variety
        kd_sprfx(spr_hit_boss, _hx, _hy, irandom(3) * 90, 1);
        return;
    }
    kd_sprfx(spr_hit_enemy_effect, _hx, _hy, _dir + 45 + random_range(-15, 15), _sc);
    kd_sprfx(spr_fx_hit_spark, _hx, _hy, irandom(3) * 90, 0.4);                                  // + a hit spark (pvfx)
}

/// landing smoke at someone's feet
function kd_land_fx(_x, _y, _scale)
{
    var _f = kd_sprfx(spr_landing_smoke_effect, _x, _y, 0, _scale);
    _f.depth = 40;                                           // behind the characters (depth 0-10), in front of the background (100)
    if (irandom(1) == 0) _f.image_xscale = -_scale;          // a little variety
}
