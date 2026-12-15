/// KD Character - layered (paper-doll) drawing helpers
/// Draw order: hair_back -> legs -> skirt -> body -> cloth -> head -> hair
/// hair_back and skirt are optional (set to -1 when a character has none).
/// Swap any part for a new outfit/hairstyle, as long as it is 32x32 with origin (16,32).

/// @function kd_parts_default()
/// @desc Returns a struct with the default KD part sprites
function kd_parts_default()
{
    return {
        hair_back : -1,
        legs  : spr_kd_legs,
        skirt : -1,
        body  : spr_kd_body,
        cloth : spr_kd_cloth,
        head  : spr_kd_head,
        hair  : spr_kd_hair
    };
}

/// @function kd_parts_girl()
/// @desc Girl variant: long hair (front + back layer), baju kurung top, songket skirt.
///       Uses the same legs sprite as the boy, so the walk cycle is shared.
function kd_parts_girl()
{
    return {
        hair_back : spr_kd_girl_hair_back,
        legs  : spr_kd_legs,
        skirt : spr_kd_girl_skirt,
        body  : spr_kd_girl_body,
        cloth : spr_kd_girl_cloth,
        head  : spr_kd_girl_head,
        hair  : spr_kd_girl_hair
    };
}

/// @function kd_anim_length(_state)
/// @desc Number of frames in an animation state ("idle" = 4, "walk" = 6)
function kd_anim_length(_state)
{
    if (_state == "walk") return 6;
    return 4;
}

/// @function kd_anim_fps(_state)
function kd_anim_fps(_state)
{
    if (_state == "walk") return 10;
    return 4;
}

/// @function kd_draw(_x, _y, _xscale, _state, _frame, _look, _scale, _col, _alpha, [_shadow])
/// @param _x       feet x
/// @param _y       feet y
/// @param _xscale  1 = face right, -1 = face left
/// @param _state   "idle" or "walk"
/// @param _frame   current animation frame
/// @param _look    look struct (scr_kd_custom -> kd_look_make)
/// @param _scale   draw scale (1 = pixel size)
/// @param _col     blend colour (c_white = normal)
/// @param _alpha   alpha
/// @param _shadow  (optional) draw the soft shadow under the feet, default true
/// @param _arm     (optional) front arm swing in degrees; undefined = automatic swing from the animation,
///                 KD_ARM_NONE = don't draw the arms (obj_hand draws both arms for the player)
///                 The back arm always swings the opposite way.
/// Draw order: hair back -> BACK ARM -> legs -> skirt -> body -> top -> face -> hair -> FRONT ARM
#macro KD_ARM_NONE -999
function kd_draw(_x, _y, _xscale, _state, _frame, _look, _scale, _col, _alpha, _shadow, _arm)
{
    static idle_bob = [0, 0, 1, 1];
    static walk_bob = [0, 1, 0, 0, 1, 0];
    if (is_undefined(_shadow)) _shadow = true;
    var _d = kd_custom_data();

    var _len = kd_anim_length(_state);
    var _f   = ((_frame mod _len) + _len) mod _len;
    var _prev = (_f + _len - 1) mod _len;

    var _bob, _prev_bob, _leg_img;
    if (_state == "walk")
    {
        _bob      = walk_bob[_f];
        _prev_bob = walk_bob[_prev];
        _leg_img  = 1 + _f;            // leg frames 1..6 = walk cycle
    }
    else
    {
        _bob      = idle_bob[_f];
        _prev_bob = idle_bob[_prev];
        _leg_img  = 0;                 // leg frame 0 = standing
    }
    // long hair: only the tips trail 1px on the frame the body drops
    var _tips = 0;
    if (_bob > _prev_bob) _tips = 1;

    var _xs = _xscale * _scale;
    var _by = _y + _bob * _scale;

    if (_shadow && !global.kd_tumble_no_shadow)
    {
        draw_set_alpha(0.25 * _alpha);
        draw_set_colour(c_black);
        draw_ellipse(_x - 7 * _scale, _y - 2 * _scale, _x + 7 * _scale, _y + 1 * _scale, false);
        draw_set_alpha(1);
        draw_set_colour(c_white);
    }

    if (is_undefined(_arm)) _arm = kd_arm_swing(_state, _f, 0);

    // the BACK item (tail / wings / backpack / cape ...) behind everything
    kd_draw_back(_x, _by, _xs, _scale, _look, _col, _alpha);

    // back arm (behind the body, darker, opposite swing)
    if (_arm != KD_ARM_NONE) kd_draw_arm(_x, _by, _xscale, -_arm * KD_BACK_SWING, _look, _scale, true);

    // cloth physics: the loose parts (long hair, the hanging end of a tudung / hijab, skirts, samping, sarong)
    // swing with this character's movement (kd_cloth_amount). UI previews have no spring = they hang still.
    var _cl = kd_cloth_amount();

    var _hb = _d.hair_back_spr[_look.hair];
    if (_hb != -1) kd_draw_skew(_hb, _look.hair_col * 2 + _tips, _x, _by, _xs, _scale, _col, _alpha, _d.hair_back_swing[_look.hair], _cl);
    // some hairstyles have a part that belongs BEHIND the head (the right pigtail): those columns are drawn here
    var _hback = (_look.hair < array_length(_d.hair_back_cols)) ? _d.hair_back_cols[_look.hair] : -1;
    var _hamp0 = (_look.hair < array_length(_d.hair_swing_amp)) ? _d.hair_swing_amp[_look.hair] : 1;
    if (is_array(_hback)) kd_draw_skew(_d.hair_spr[_look.hair], _look.hair_col, _x, _by, _xs, _scale, _col, _alpha, max(0, _d.hair_swing[_look.hair]), _cl * _hamp0, undefined, _hback);
    draw_sprite_ext(spr_cz_legs, _look.bottom_col * 7 + _leg_img, _x, _y, _xs, _scale, 0, _col, _alpha);
    // styles that follow the walk cycle (shorts, sneakers, boots...): the same frame as the legs.
    // bare legs take your skin tone; flashes / fog passes keep their colour
    var _lsk = _d.leg_skin_spr[_look.bottom], _lfx = _d.leg_fx_spr[_look.bottom];
    if (_lsk != -1) draw_sprite_ext(_lsk, _leg_img, _x, _y, _xs, _scale, 0, (_col == c_white) ? _d.skin_cols[_look.skin] : _col, _alpha);
    if (_lfx != -1) draw_sprite_ext(_lfx, _leg_img, _x, _y, _xs, _scale, 0, _col, _alpha);
    var _sk = _d.skirt_spr[_look.bottom];
    var _over = _d.skirt_over_top[_look.bottom];          // samping: wrapped over the baju
    var _skw = _d.skirt_swing[_look.bottom];
    if (_sk != -1 && !_over) kd_draw_skew(_sk, _look.bottom_col, _x, _by, _xs, _scale, _col, _alpha, _skw, _cl * KD_CLOTH_SKIRT);
    draw_sprite_ext(spr_cz_body, _look.skin, _x, _by, _xs, _scale, 0, _col, _alpha);
    draw_sprite_ext(_d.top_spr[_look.top], _look.top_col, _x, _by, _xs, _scale, 0, _col, _alpha);
    if (_sk != -1 && _over) kd_draw_skew(_sk, _look.bottom_col, _x, _by, _xs, _scale, _col, _alpha, _skw, _cl * KD_CLOTH_SKIRT);
    draw_sprite_ext(_d.face_spr[_look.face], _look.skin, _x, _by, _xs, _scale, 0, _col, _alpha);
    // (some styles swing only part of the hair - the pigtails - and swing harder: hair_swing_cols / hair_swing_amp)
    var _hcols = (_look.hair < array_length(_d.hair_swing_cols)) ? _d.hair_swing_cols[_look.hair] : -1;
    var _hamp  = (_look.hair < array_length(_d.hair_swing_amp))  ? _d.hair_swing_amp[_look.hair]  : 1;
    // (the front part: everything except the columns already drawn behind the head)
    var _hfront = is_array(_hback) ? [0, _hback[0] - 1] : undefined;
    kd_draw_skew(_d.hair_spr[_look.hair], _look.hair_col, _x, _by, _xs, _scale, _col, _alpha, _d.hair_swing[_look.hair], _cl * _hamp, is_array(_hcols) ? _hcols : undefined, _hfront);
    // a separate bang over the forehead with its OWN swing (hair_bang_spr / hair_bang_swing): hangs from the hairline,
    // the tip moves the most - a little livelier than the hair
    var _hbg = (_look.hair < array_length(_d.hair_bang_spr)) ? _d.hair_bang_spr[_look.hair] : -1;
    if (_hbg != -1) kd_draw_skew(_hbg, _look.hair_col, _x, _by, _xs, _scale, _col, _alpha, _d.hair_bang_swing[_look.hair], _cl * 1.3);
    // face accessory (a mask...), over the face and hair, tinted
    // (two gear slots: face = look.acc, head = look.acc2 - scr_kd_gear)
    for (var _gs = 0; _gs < 2; _gs++)
    {
        var _ak = (_gs == 0) ? "acc" : "acc2", _ck = (_gs == 0) ? "acc_col" : "acc2_col";
        var _acc = variable_struct_exists(_look, _ak) ? variable_struct_get(_look, _ak) : 0;
        if (_acc > 0 && _acc < array_length(_d.acc_spr) && _d.acc_spr[_acc] != -1)
        {
            var _ac  = variable_struct_exists(_look, _ck) ? variable_struct_get(_look, _ck) : 0;
            var _tnt = _d.acc_cols[clamp(_ac, 0, array_length(_d.acc_cols) - 1)];
            if (_col != c_white) _tnt = _col;                     // flashes / fog passes keep their colour
            // floppy ones (bunny ears) sway with the same cloth physics as hair - the tips move, the base stays
            var _asw = (_acc < array_length(_d.acc_swing)) ? _d.acc_swing[_acc] : -1;
            if (_asw >= 0) kd_draw_skew_up(_d.acc_spr[_acc], 0, _x, _by, _xs, _scale, _tnt, _alpha, _asw, _cl * _d.acc_swing_amp[_acc]);
            else draw_sprite_ext(_d.acc_spr[_acc], 0, _x, _by, _xs, _scale, 0, _tnt, _alpha);
        }
    }

    // front arm (same hand sprite as obj_hand), swinging from the shoulder
    if (_arm != KD_ARM_NONE) kd_draw_arm(_x, _by, _xscale, _arm, _look, _scale, false);
}

// ---------------------------------------------------------------- CLOTH PHYSICS
// The loose parts of an outfit swing like cloth. Pixel art can't be rotated cleanly, so instead every row of
// the part BELOW its attach row slides sideways by a whole number of pixels - the lowest row the most. That
// reads as swinging cloth and stays crisp. One damped spring per character drives it from how it moves:
// running makes the cloth trail behind, stopping swings it forward, landing / turning flicks it.
// The attach rows live in kd_custom_data: hair_swing, hair_back_swing, skirt_swing (-1 = that part never swings).
#macro KD_CLOTH_LAG      2.2     // how far the cloth trails per pixel-per-step of speed (art pixels at the tip)
#macro KD_CLOTH_MAX      5       // the most it can swing (art pixels at the tip)
#macro KD_CLOTH_STIFF    0.13    // spring strength (higher = snaps back faster)
#macro KD_CLOTH_DAMP     0.84    // damping (lower = settles quicker, higher = floppier)
#macro KD_CLOTH_SKIRT    0.6     // skirts / samping swing less than long hair and tudung ends
global.kd_frame = 0;            // counts steps (obj_game Step), so a spring only moves once per step

/// (inside a character, while drawing) this character's swing in art pixels at the tip. 0 for UI previews.
function kd_cloth_amount()
{
    // menus / creator (obj_game) and the title screen walkers (obj_title) are previews: they hang still
    if (!instance_exists(id) || object_index == obj_game || object_index == obj_title) return 0;
    if (!variable_instance_exists(id, "cloth_a")) { cloth_a = 0; cloth_v = 0; cloth_t = -1; cloth_ph = random(100); }
    if (cloth_t != global.kd_frame)
    {
        cloth_t = global.kd_frame;
        var _dx = x - xprevious;
        if (abs(_dx) > 12) _dx = 0;                                  // teleports / room changes: no whip
        var _target = clamp(-_dx * KD_CLOTH_LAG, -KD_CLOTH_MAX, KD_CLOTH_MAX);
        _target += sin(global.kd_frame * 0.035 + cloth_ph) * 0.35;   // a faint breeze so it is never dead still
        cloth_v += (_target - cloth_a) * KD_CLOTH_STIFF;
        cloth_v *= KD_CLOTH_DAMP;
        cloth_a = clamp(cloth_a + cloth_v, -KD_CLOTH_MAX - 1, KD_CLOTH_MAX + 1);
    }
    return cloth_a;
}

/// draw_sprite_ext, but the rows from _row down slide sideways (whole pixels) by up to _swing at the bottom.
/// _row = -1 or a tiny swing: drawn normally. Works mirrored (_xs < 0) and scaled.
/// _cols (optional): only these column ranges move, e.g. [[0, 9], [19, 31]] = the two pigtails; the rest stays put
/// _crange (optional): draw ONLY columns [c0, c1] of the sprite (to split a hairstyle into a back part and a front part)
/// like kd_draw_skew but UPWARDS, for things fixed at their base that sway at the TOP (bunny ears): rows at and below
/// _pivot stay put, rows above it shift sideways by _swing, more the higher they are (the tips swing the most)
function kd_draw_skew_up(_spr, _img, _x, _y, _xs, _ys, _col, _alpha, _pivot, _swing)
{
    if (abs(_swing) < 0.5) { draw_sprite_ext(_spr, _img, _x, _y, _xs, _ys, 0, _col, _alpha); return; }
    var _w = sprite_get_width(_spr), _h = sprite_get_height(_spr);
    var _xo = sprite_get_xoffset(_spr), _yo = sprite_get_yoffset(_spr);
    var _top = sprite_get_bbox_top(_spr);
    var _len = max(1, _pivot - _top + 1);
    var _left = _x - _xo * _xs;
    var _sc = abs(_ys);
    // the base (pivot and below) in one piece
    draw_sprite_part_ext(_spr, _img, 0, _pivot, _w, _h - _pivot, _left, _y + (_pivot - _yo) * _ys, _xs, _ys, _col, _alpha);
    // each row above, shifted more the further it is from the base
    for (var r = _top; r < _pivot; r++)
    {
        var _off = round(_swing * (_pivot - r) / _len) * _sc;
        draw_sprite_part_ext(_spr, _img, 0, r, _w, 1, _left + _off, _y + (r - _yo) * _ys, _xs, _ys, _col, _alpha);
    }
}

function kd_draw_skew(_spr, _img, _x, _y, _xs, _ys, _col, _alpha, _row, _swing, _cols = undefined, _crange = undefined)
{
    if ((is_array(_cols) || is_array(_crange)) && _row >= 0)
    {
        var _w2  = sprite_get_width(_spr);
        var _ca = is_array(_crange) ? _crange[0] : 0, _cb = is_array(_crange) ? min(_crange[1], _w2 - 1) : _w2 - 1;
        var _xo2 = sprite_get_xoffset(_spr), _yo2 = sprite_get_yoffset(_spr);
        var _bot2 = sprite_get_bbox_bottom(_spr);
        var _len2 = max(1, _bot2 - _row + 1);
        var _left2 = _x - _xo2 * _xs;
        if (_row > 0) draw_sprite_part_ext(_spr, _img, _ca, 0, _cb - _ca + 1, _row, _left2 + _ca * _xs, _y - _yo2 * _ys, _xs, _ys, _col, _alpha);
        // split the width into runs of "moves" / "stays" (no _cols = everything in the range moves)
        var _runs = [], _c = _ca;
        while (_c <= _cb)
        {
            var _mv = !is_array(_cols);
            if (is_array(_cols)) for (var k = 0; k < array_length(_cols); k++) if (_c >= _cols[k][0] && _c <= _cols[k][1]) _mv = true;
            var _c0 = _c;
            while (_c <= _cb)
            {
                var _mv2 = !is_array(_cols);
                if (is_array(_cols)) for (var k = 0; k < array_length(_cols); k++) if (_c >= _cols[k][0] && _c <= _cols[k][1]) _mv2 = true;
                if (_mv2 != _mv) break;
                _c += 1;
            }
            array_push(_runs, [_c0, _c - _c0, _mv]);
        }
        var _sc2 = abs(_ys);
        for (var r = _row; r <= _bot2; r++)
        {
            var _off2 = round(_swing * (r - _row + 1) / _len2) * _sc2;
            for (var q = 0; q < array_length(_runs); q++)
            {
                var _rn = _runs[q];
                draw_sprite_part_ext(_spr, _img, _rn[0], r, _rn[1], 1, _left2 + _rn[0] * _xs + (_rn[2] ? _off2 : 0), _y + (r - _yo2) * _ys, _xs, _ys, _col, _alpha);
            }
        }
        return;
    }
    if (_row < 0 || abs(_swing) < 0.5)
    {
        draw_sprite_ext(_spr, _img, _x, _y, _xs, _ys, 0, _col, _alpha);
        return;
    }
    var _w  = sprite_get_width(_spr);
    var _xo = sprite_get_xoffset(_spr), _yo = sprite_get_yoffset(_spr);
    var _bot = sprite_get_bbox_bottom(_spr);
    var _len = max(1, _bot - _row + 1);
    var _left = _x - _xo * _xs;                                        // where column 0 lands (mirrored too)
    // the fixed part above the attach row
    if (_row > 0) draw_sprite_part_ext(_spr, _img, 0, 0, _w, _row, _left, _y - _yo * _ys, _xs, _ys, _col, _alpha);
    // the loose rows: each one shifted a little more than the one above
    var _sc = abs(_ys);
    for (var r = _row; r <= _bot; r++)
    {
        var _off = round(_swing * (r - _row + 1) / _len) * _sc;
        draw_sprite_part_ext(_spr, _img, 0, r, _w, 1, _left + _off, _y + (r - _yo) * _ys, _xs, _ys, _col, _alpha);
    }
}

// ---------------------------------------------------------------- BACK ITEMS: tails + wings with physics
// A tail is 3 pieces on a chain of damped springs: the root follows how you move (running streams it out behind
// and lifts it, falling lifts it, jumping lets it droop, plus a lazy wag), and each next piece chases the one
// before it - so the tip lags and whips. Wings flap gently, hard while you're in the air, and sweep back as you run.
#macro KD_TAIL_MAX    38        // the most a tail piece turns (degrees)
#macro KD_TAIL_DAMP   0.78
#macro KD_WING_X      -6        // the wing roots on the upper back (feet-relative, facing right)
#macro KD_WING_Y      -17

/// (inside a character, while drawing) step its tail / wing springs once a game step.
/// returns [root, middle, tip, wing] in degrees (+ = the tip drops, for a character facing right)
function kd_back_motion(_amp, _face)
{
    // menus / creator / title screen: no movement to follow - a lazy wag and a slow flap so it looks alive
    if (!instance_exists(id) || object_index == obj_game || object_index == obj_title)
    {
        var _t = current_time / 1000;
        var _w = sin(_t * 2.2) * 6 * _amp;
        return [_w * 0.6, _w + sin(_t * 2.2 - 0.9) * 5 * _amp, _w + sin(_t * 2.2 - 1.8) * 9 * _amp, sin(_t * 3) * 10];
    }
    if (!variable_instance_exists(id, "bk_a")) { bk_a = [0, 0, 0]; bk_v = [0, 0, 0]; bk_t = -1; bk_w = 0; bk_wv = 0; bk_ph = random(100); }
    if (bk_t != global.kd_frame)
    {
        bk_t = global.kd_frame;
        var _dx = x - xprevious, _dy = y - yprevious;
        if (abs(_dx) > 12 || abs(_dy) > 24) { _dx = 0; _dy = 0; }               // teleports / room changes: no whip
        var _fw = _dx * _face;                                                  // forward speed
        var _tg = clamp((-abs(_fw) * 7 - _dy * 5) * _amp, -KD_TAIL_MAX, KD_TAIL_MAX)
                + sin(global.kd_frame * 0.07 + bk_ph) * 5 * _amp * (1 - min(1, abs(_fw) / 2));   // wag (less while running)
        var _k = [0.16, 0.12, 0.1];
        for (var i = 0; i < 3; i++)
        {
            var _goal = (i == 0) ? _tg : bk_a[i - 1];                          // each piece chases the one before it
            bk_v[i] = (bk_v[i] + (_goal - bk_a[i]) * _k[i]) * KD_TAIL_DAMP;
            bk_a[i] = clamp(bk_a[i] + bk_v[i], -KD_TAIL_MAX * 1.4, KD_TAIL_MAX * 1.4);
        }
        // wings: a slow breath on the ground, big flaps in the air, swept back while running
        var _air = abs(_dy) > 0.4;
        var _wt = _air ? sin(global.kd_frame * 0.45) * 28 : sin(global.kd_frame * 0.06 + bk_ph) * 5;
        _wt += min(abs(_fw), 3) * 5;
        bk_wv = (bk_wv + (_wt - bk_w) * 0.3) * 0.7;
        bk_w += bk_wv;
    }
    return [bk_a[0], bk_a[1], bk_a[2], bk_w];
}

/// the BACK item of a look (look.back - scr_kd_custom back_*), drawn behind the body. _by = the body's y (with bob)
function kd_draw_back(_x, _by, _xs, _scale, _look, _col, _alpha)
{
    var _d = kd_custom_data();
    var _bi = variable_struct_exists(_look, "back") ? _look.back : 0;
    if (_bi <= 0 || _bi >= array_length(_d.back_spr)) return;
    var _spr = _d.back_spr[_bi];
    var _bc = variable_struct_exists(_look, "back_col") ? _look.back_col : 0;
    var _tnt = _d.back_cols[clamp(_bc, 0, array_length(_d.back_cols) - 1)];
    if (_col != c_white) _tnt = _col;                                          // flashes / fog passes keep their colour
    var _face = (_xs < 0) ? -1 : 1;
    var _ys = _scale;
    switch (_d.back_kind[_bi])
    {
        case "tail":
            // 3 pieces, each turned round its own joint; the next joint rides on the end of the piece before it
            var _m = kd_back_motion(_d.back_amp[_bi], _face);
            var _j = _d.back_joints[_bi];
            var _ox = sprite_get_xoffset(_spr), _oy = sprite_get_yoffset(_spr);
            var _jx = _x + (_j[0][0] - _ox) * _xs, _jy = _by + (_j[0][1] - _oy) * _ys;   // the root, at the hip
            for (var i = 0; i < 3; i++)
            {
                var _ang = _m[i] * _face;                                      // (+ = the tip drops: anticlockwise facing right, the tip is on the left)
                var _c = dcos(_ang), _s = dsin(_ang);
                var _vx = (_j[i][0] - _ox) * _xs, _vy = (_j[i][1] - _oy) * _ys;   // joint i, from the sprite's origin
                // put the origin where it has to be for this piece to turn round joint i
                draw_sprite_ext(_spr, i, _jx - (_vx * _c + _vy * _s), _jy - (-_vx * _s + _vy * _c), _xs, _ys, _ang, _tnt, _alpha);
                if (i < 2)
                {
                    var _ex = (_j[i + 1][0] - _j[i][0]) * _xs, _ey = (_j[i + 1][1] - _j[i][1]) * _ys;
                    _jx += _ex * _c + _ey * _s;
                    _jy += -_ex * _s + _ey * _c;
                }
            }
            break;
        case "wings":
            // the far wing (darker, a bit higher and further forward), then the near one; both flap from the upper back
            var _m2 = kd_back_motion(_d.back_amp[_bi], _face);
            var _wx = _x + KD_WING_X * _xs, _wy = _by + KD_WING_Y * _ys;
            var _wa = -_m2[3] * _d.back_amp[_bi] * _face;
            draw_sprite_ext(_spr, 0, _wx + 3 * _xs, _wy - 1 * _ys, _xs, _ys, _wa * 0.85 - 10 * _face, merge_colour(_tnt, c_black, 0.35), _alpha);
            draw_sprite_ext(_spr, 0, _wx, _wy, _xs, _ys, _wa, _tnt, _alpha);
            break;
        case "cape":
            kd_draw_skew(_spr, 0, _x, _by, _xs, _ys, _tnt, _alpha, _d.back_row[_bi], kd_cloth_amount() * _d.back_amp[_bi]);
            break;
        default:
            draw_sprite_ext(_spr, 0, _x, _by, _xs, _ys, 0, _tnt, _alpha);
            break;
    }
}

/// automatic arm swing for a frame: forward / back while walking, still when idle
function kd_arm_swing(_state, _frame, _sub)
{
    if (_state == "walk") return sin(((_frame + _sub) / 6) * 2 * pi) * 28;
    return 0;
}

/// shoulder pivot relative to the feet (x is mirrored by facing)
#macro KD_SHOULDER_X -4
#macro KD_SHOULDER_Y -14
#macro KD_ARM_LEN 6
#macro KD_BACK_SHOULDER_X 1        // back shoulder (behind the body)
#macro KD_BACK_SWING 1.4           // back arm swings a bit wider so it peeks out past the body
#macro KD_BACK_SHADE 0.78          // back hand is a bit darker
/// gun aim pivot (chest) - the gun rotates around this point
#macro KD_AIM_X 3
#macro KD_AIM_Y -11

/// draws an arm hanging from the shoulder, rotated by _swing degrees (0 = straight down, + = forward)
/// _back = true: the back arm (back shoulder, darker)
function kd_draw_arm(_x, _body_y, _facing, _swing, _look, _scale, _back)
{
    var _shx = KD_SHOULDER_X;
    var _shade = 1;
    if (!is_undefined(_back) && _back) { _shx = KD_BACK_SHOULDER_X; _shade = KD_BACK_SHADE; }
    var _sx = _x + _facing * _shx * _scale;
    var _sy = _body_y + KD_SHOULDER_Y * _scale;
    var _hx = _sx + lengthdir_x(KD_ARM_LEN * _scale, 270 + _swing * _facing);
    var _hy = _sy + lengthdir_y(KD_ARM_LEN * _scale, 270 + _swing * _facing);
    kd_draw_hand(_hx, _hy, _facing, 1, _swing * _facing, _look, _scale, _shade);
}

/// two-handed hold: where the back hand grabs the gun, and its angle (sleeve towards the back shoulder)
/// returns [x, y, angle]
function kd_support_hand(_gx, _gy, _aim, _ys, _wp, _owner_x, _body_y, _facing, _scale)
{
    var _hx = _gx + lengthdir_x(_wp.support_x * _scale, _aim) + lengthdir_x(_wp.support_y * _ys * _scale, _aim - 90);
    var _hy = _gy + lengthdir_y(_wp.support_x * _scale, _aim) + lengthdir_y(_wp.support_y * _ys * _scale, _aim - 90);
    var _bsx = _owner_x + _facing * KD_BACK_SHOULDER_X * _scale;
    var _bsy = _body_y + KD_SHOULDER_Y * _scale;
    var _ang = point_direction(_hx, _hy, _bsx, _bsy) - 90;
    return [_hx, _hy, _ang];
}

/// @function kd_anim_bob(_state, _frame)
/// @desc body bob (0 or 1 px) for a frame - lets hands / guns move with the body
function kd_anim_bob(_state, _frame)
{
    static idle_bob = [0, 0, 1, 1];
    static walk_bob = [0, 1, 0, 0, 1, 0];
    var _len = kd_anim_length(_state);
    var _f = ((_frame mod _len) + _len) mod _len;
    if (_state == "walk") return walk_bob[_f];
    return idle_bob[_f];
}
