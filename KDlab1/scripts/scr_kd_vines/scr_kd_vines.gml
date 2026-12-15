/// scr_kd_vines - hanging VINES in the generated rooms. They grow in CLUMPS of 2-5 that cross each other,
/// small and big (short thin ones, long thick ones), in different directions:
///   span     droops between two points under a ceiling (level, or slanting between ceilings at different heights)
///   wall     from a ceiling down to a side wall (a long diagonal)
///   dangle   hangs loose from ONE point (swings more freely)
/// Each vine is a small rope (verlet points + distance constraints) with short strands dangling off it:
///   - it sways a little on its own (a faint draught)
///   - you brush it aside when you move through it (your speed pushes the points near you), then it settles
/// Subtle on purpose: low push, strong damping.
///
/// obj_room_gen: Create -> vines = kd_vines_generate(...)   Step -> kd_vines_step(vines, t)   Draw -> kd_vines_draw(vines)

#macro KD_VINE_SEG      7         // px per rope segment (shorter = smoother curve, more work)
#macro KD_VINE_GRAV     0.12
#macro KD_VINE_DAMP     0.94      // 1 = never settles
#macro KD_VINE_PUSH     0.10      // how much your speed moves the vine (subtle)
#macro KD_VINE_REACH    16        // px round you that touch it
#macro KD_VINE_ITER     4         // constraint passes per step
#macro KD_VINE_COL      make_colour_rgb(20, 14, 34)       // dark silhouette (fits the purple Dark Future rooms)
#macro KD_VINE_COL2     make_colour_rgb(44, 30, 66)       // its lighter top edge
#macro KD_VINE_TIP      make_colour_rgb(200, 80, 200)     // a few pink buds (like the pink grass)

/// one vine from (_ax, _ay) to (_bx, _by). _sag = how much longer than straight (0.05 .. 0.5).
/// _free = true: only the first end is pinned, the rest hangs loose (a "dangle"; (_bx, _by) = where it starts out).
function kd_vine_make(_ax, _ay, _bx, _by, _sag, _thick, _free = false)
{
    var _d = max(4, point_distance(_ax, _ay, _bx, _by));
    var _n = max(2, ceil(_d * (1 + _sag) / KD_VINE_SEG));
    var _rest = _d * (1 + _sag) / _n;
    var _px = array_create(_n + 1), _py = array_create(_n + 1);
    for (var i = 0; i <= _n; i++)
    {
        var _k = i / _n;
        _px[i] = lerp(_ax, _bx, _k);
        _py[i] = lerp(_ay, _by, _k) + (_free ? 0 : sin(_k * pi) * _d * _sag * 0.9);   // start already drooping
    }
    // dangling strands on some points: a length (longer on thick vines) and whether it ends in a pink bud
    var _str = array_create(_n + 1, 0), _bud = array_create(_n + 1, false);
    for (var i = 1; i <= _n; i++)
    {
        if (i == _n && !_free) break;
        if (irandom(2) > 0) { _str[i] = irandom_range(2, 4 + _thick * 3); _bud[i] = (irandom(6) == 0); }
    }
    return { n : _n, rest : _rest, px : _px, py : _py, ox : array_concat([], _px), oy : array_concat([], _py),
             str : _str, bud : _bud, ph : random(100), thick : _thick, free : _free };
}

/// is the space under a vine from A to B (hanging _dep px at its middle) open - no wall in the way?
function kd_vine_clear(_ax, _ay, _bx, _by, _dep)
{
    for (var k = 1; k < 8; k++)
    {
        var _sx = lerp(_ax, _bx, k / 8), _sy = lerp(_ay, _by, k / 8) + 2;
        if (collision_line(_sx, _sy, _sx, _sy + max(2, _dep * sin(k / 8 * pi)), obj_solid, false, true) != noone) return false;
    }
    return collision_line(_ax, _ay + 2, _bx, _by + 2, obj_solid, false, true) == noone;
}

/// hang about _count vines in clumps. _grid: 0 = empty, 1 = solid, 2 = platform (cells of _cell px).
function kd_vines_generate(_grid, _cell, _x0, _x1, _y0, _y1, _count)
{
    // ceiling spots (the underside of a solid) and wall spots (the face of a solid beside open air)
    var _ceil = [], _wall = [];
    for (var i = _x0; i <= _x1; i++)
    for (var j = max(1, _y0); j <= _y1; j++)
    {
        if (_grid[# i, j] != 0) continue;
        if (_grid[# i, j - 1] == 1) array_push(_ceil, [i, j]);
        // (1 px out from the wall face, so the clear-path check doesn't hit the wall it hangs on)
        if (i > 0 && _grid[# i - 1, j] == 1)                       array_push(_wall, [i * _cell + 1, j]);          // wall on the left
        if (i + 1 < ds_grid_width(_grid) && _grid[# i + 1, j] == 1) array_push(_wall, [(i + 1) * _cell - 2, j]);    // wall on the right
    }
    var _out = [];
    if (array_length(_ceil) < 1) return _out;
    var _clumps = max(1, round(_count / 3));
    for (var c = 0; c < _clumps; c++)
    {
        var _seed = _ceil[irandom(array_length(_ceil) - 1)];
        var _members = irandom_range(2, 5);
        for (var m = 0; m < _members; m++)
        {
            repeat (20)                                                      // a few tries per member
            {
                // the first end: near the clump's seed (same or next cell), somewhere along that ceiling
                var _a = _seed;
                var _near = [];
                for (var q = 0; q < array_length(_ceil); q++) if (abs(_ceil[q][0] - _seed[0]) <= 2 && abs(_ceil[q][1] - _seed[1]) <= 1) array_push(_near, _ceil[q]);
                if (array_length(_near) > 0) _a = _near[irandom(array_length(_near) - 1)];
                var _ax = _a[0] * _cell + irandom_range(2, _cell - 2), _ay = _a[1] * _cell;
                var _roll = irandom(99);
                if (_roll < 25)
                {
                    // DANGLE: loose from one point, 10..48 px, a little to one side
                    var _len = irandom_range(10, 48);
                    var _bx = _ax + irandom_range(-6, 6), _by = _ay + _len;
                    if (collision_line(_ax, _ay + 2, _bx, _by, obj_solid, false, true) != noone) continue;
                    array_push(_out, kd_vine_make(_ax, _ay, _bx, _by, 0, choose(1, 1, 2), true));
                    break;
                }
                if (_roll < 45 && array_length(_wall) > 0)
                {
                    // WALL: from the ceiling down to a side wall, 1..7 cells away, lower than the ceiling
                    var _w = _wall[irandom(array_length(_wall) - 1)];
                    var _wx = _w[0], _wy = _w[1] * _cell + irandom_range(4, _cell - 4);
                    var _dx = abs(_wx - _ax);
                    if (_dx < _cell * 0.6 || _dx > _cell * 7 || _wy < _ay + 8 || _wy - _ay > _cell * 3) continue;
                    var _sag = random_range(0.05, 0.3);
                    if (!kd_vine_clear(_ax, _ay, _wx, _wy, point_distance(_ax, _ay, _wx, _wy) * _sag * 0.9)) continue;
                    array_push(_out, kd_vine_make(_ax, _ay, _wx, _wy, _sag, (_dx > _cell * 3) ? choose(2, 3) : choose(1, 2), false));
                    break;
                }
                // SPAN: to another ceiling spot - short (1 cell) to long (9 cells), level or slanting (up to 3 cells higher / lower)
                var _b = _ceil[irandom(array_length(_ceil) - 1)];
                var _dc = abs(_b[0] - _a[0]);
                if (_dc < 1 || _dc > 9 || abs(_b[1] - _a[1]) > 3) continue;
                var _bx2 = _b[0] * _cell + irandom_range(2, _cell - 2), _by2 = _b[1] * _cell;
                var _sag2 = random_range(0.05, 0.5) * ((_dc <= 2) ? 1.3 : 1);   // short ones droop more, like loops
                var _dep = point_distance(_ax, _ay, _bx2, _by2) * _sag2 * 0.9 + 8;
                if (!kd_vine_clear(_ax, _ay, _bx2, _by2, _dep)) continue;
                var _thick = (_dc >= 6) ? choose(2, 3, 3) : ((_dc >= 3) ? choose(1, 2, 2) : choose(1, 1, 2));
                array_push(_out, kd_vine_make(_ax, _ay, _bx2, _by2, _sag2, _thick, false));
                break;
            }
        }
    }
    return _out;
}

/// every step: gravity + a faint draught + your push, then keep the segments their length
function kd_vines_step(_vines, _t)
{
    var _p = instance_find(obj_player, 0);
    var _hx = 0, _hy = 0, _hvx = 0, _hvy = 0, _has = (_p != noone);
    if (_has) { _hx = _p.x; _hy = _p.y - 14; _hvx = _p.hsp; _hvy = _p.vsp; }
    for (var v = 0; v < array_length(_vines); v++)
    {
        var _vn = _vines[v];
        var _n = _vn.n;
        var _last = _vn.free ? _n : _n - 1;                                   // a dangle's last point moves too
        var _wind = sin((_t + _vn.ph) * 0.021) * 0.012 + sin((_t + _vn.ph * 3) * 0.057) * 0.006;
        if (_vn.free) _wind *= 1.6;                                           // loose ends drift a bit more
        // are you anywhere near this vine? (cheap box check first)
        var _lo = _vn.px[0], _hi = _vn.px[0];
        for (var i = 1; i <= _n; i++) { _lo = min(_lo, _vn.px[i]); _hi = max(_hi, _vn.px[i]); }
        var _near = _has && _hx > _lo - KD_VINE_REACH && _hx < _hi + KD_VINE_REACH;
        for (var i = 1; i <= _last; i++)
        {
            var _vx = (_vn.px[i] - _vn.ox[i]) * KD_VINE_DAMP;
            var _vy = (_vn.py[i] - _vn.oy[i]) * KD_VINE_DAMP;
            _vn.ox[i] = _vn.px[i];
            _vn.oy[i] = _vn.py[i];
            _vn.px[i] += _vx + _wind;
            _vn.py[i] += _vy + KD_VINE_GRAV;
            if (_near)
            {
                var _dx = _vn.px[i] - _hx, _dy = _vn.py[i] - _hy;
                if (abs(_dx) < KD_VINE_REACH && abs(_dy) < KD_VINE_REACH + 6)
                {
                    var _f = 1 - max(abs(_dx) / KD_VINE_REACH, abs(_dy) / (KD_VINE_REACH + 6));
                    _vn.px[i] += clamp(_hvx, -4, 4) * KD_VINE_PUSH * _f;
                    _vn.py[i] += clamp(_hvy, -5, 5) * KD_VINE_PUSH * 0.5 * _f;
                }
            }
        }
        // keep every segment its rest length (pinned ends stay put)
        repeat (KD_VINE_ITER)
        {
            for (var i = 0; i < _n; i++)
            {
                var _dx = _vn.px[i + 1] - _vn.px[i], _dy = _vn.py[i + 1] - _vn.py[i];
                var _d = max(0.001, sqrt(_dx * _dx + _dy * _dy));
                var _diff = (_d - _vn.rest) / _d;
                var _mv0 = (i > 0), _mv1 = (i + 1 <= _last);
                var _sh = (_mv0 && _mv1) ? 0.5 : 1;                           // one end pinned: the other takes it all
                if (_mv0) { _vn.px[i] += _dx * _diff * _sh;         _vn.py[i] += _dy * _diff * _sh; }
                if (_mv1) { _vn.px[i + 1] -= _dx * _diff * _sh;     _vn.py[i + 1] -= _dy * _diff * _sh; }
            }
        }
    }
}

/// a pixel line (whole pixels, no smoothing): _w = 1..3 px thick
function kd_vine_line(_x1, _y1, _x2, _y2, _w)
{
    _x1 = round(_x1); _y1 = round(_y1); _x2 = round(_x2); _y2 = round(_y2);
    var _steps = max(abs(_x2 - _x1), abs(_y2 - _y1), 1);
    var _o = (_w - 1) div 2;                                                  // keep thick lines centred
    for (var s = 0; s <= _steps; s++)
    {
        var _x = round(lerp(_x1, _x2, s / _steps)) - _o, _y = round(lerp(_y1, _y2, s / _steps)) - _o;
        draw_rectangle(_x, _y, _x + _w - 1, _y + _w - 1, false);
    }
}

/// draw them: the dangling strands, then the rope (dark, with a lighter top pixel on thick ones)
function kd_vines_draw(_vines)
{
    var _cam = view_camera[0];
    var _cx1 = camera_get_view_x(_cam) - 60, _cx2 = _cx1 + camera_get_view_width(_cam) + 120;
    for (var v = 0; v < array_length(_vines); v++)
    {
        var _vn = _vines[v];
        var _n = _vn.n;
        if (max(_vn.px[0], _vn.px[_n]) < _cx1 || min(_vn.px[0], _vn.px[_n]) > _cx2) continue;   // off screen
        // strands (behind the rope): hang down, trailing a little behind the way the rope moves
        for (var i = 1; i <= _n; i++)
        {
            if (_vn.str[i] <= 0) continue;
            var _sx = _vn.px[i], _sy = _vn.py[i];
            var _lag = clamp((_vn.px[i] - _vn.ox[i]) * -4, -3, 3);
            draw_set_colour(KD_VINE_COL);
            kd_vine_line(_sx, _sy, _sx + _lag, _sy + _vn.str[i], 1);
            if (_vn.bud[i]) { draw_set_colour(KD_VINE_TIP); draw_rectangle(round(_sx + _lag), round(_sy + _vn.str[i]) + 1, round(_sx + _lag), round(_sy + _vn.str[i]) + 1, false); }
        }
        // the rope
        if (_vn.thick > 1)
        {
            draw_set_colour(KD_VINE_COL2);
            for (var i = 0; i < _n; i++) kd_vine_line(_vn.px[i], _vn.py[i] - (_vn.thick div 2) - 1, _vn.px[i + 1], _vn.py[i + 1] - (_vn.thick div 2) - 1, 1);
        }
        draw_set_colour(KD_VINE_COL);
        for (var i = 0; i < _n; i++) kd_vine_line(_vn.px[i], _vn.py[i], _vn.px[i + 1], _vn.py[i + 1], _vn.thick);
    }
    draw_set_colour(c_white);
}

// ================================================================ GRASS that you walk through
// The pink grass tufts (obj_room_gen.grass: [x, y feet, frame, flip, bend, bend speed, phase]) lean with a faint
// breeze, get pushed aside by the player and robots walking through them, then spring back and wobble.
#macro KD_GRASS_REACH  13      // px either side of a tuft's centre a body pushes it
#macro KD_GRASS_BEND   10      // most the tip can lean (px)
#macro KD_GRASS_STIFF  0.16    // spring back to upright
#macro KD_GRASS_DAMP   0.82    // how fast the wobble dies away

function kd_grass_step(_grass, _t)
{
    var _n = array_length(_grass);
    if (_n == 0) return;
    // everything that walks: [x, feet y, speed x]
    var _movers = [];
    with (obj_player) array_push(_movers, [x, y, x - xprevious]);
    with (obj_enemy)  array_push(_movers, [x, bbox_bottom + 1, x - xprevious]);
    var _m = array_length(_movers);
    for (var i = 0; i < _n; i++)
    {
        var _g = _grass[i];
        if (array_length(_g) < 7) { _g[@ 4] = 0; _g[@ 5] = 0; _g[@ 6] = random(100); }
        // breeze: two slow waves, so neighbours don't all move together
        var _target = sin((_t + _g[6]) * 0.03) * 1.4 + sin((_t + _g[6] * 2.3) * 0.071) * 0.6;
        for (var k = 0; k < _m; k++)
        {
            var _mv = _movers[k];
            var _dx = _g[0] - _mv[0];
            if (abs(_dx) >= KD_GRASS_REACH || abs(_mv[1] - _g[1]) > 10) continue;   // not in this tuft
            var _f = 1 - abs(_dx) / KD_GRASS_REACH;
            // pushed away from the body, harder the closer it is
            _target += ((_dx == 0) ? sign(_mv[2]) : sign(_dx)) * KD_GRASS_BEND * _f;
            // and a kick in the direction you're walking (so running through swishes it)
            _g[@ 5] += clamp(_mv[2], -4, 4) * 0.35 * _f;
        }
        _target = clamp(_target, -KD_GRASS_BEND, KD_GRASS_BEND);
        _g[@ 5] = (_g[5] + (_target - _g[4]) * KD_GRASS_STIFF) * KD_GRASS_DAMP;
        _g[@ 4] = clamp(_g[4] + _g[5], -KD_GRASS_BEND - 3, KD_GRASS_BEND + 3);
    }
}

function kd_grass_draw(_grass)
{
    var _piv = sprite_get_bbox_bottom(spr_df_grass);          // the root row stays on the ground
    for (var i = 0; i < array_length(_grass); i++)
    {
        var _g = _grass[i];
        var _b = (array_length(_g) > 4) ? _g[4] : 0;
        kd_draw_skew_up(spr_df_grass, _g[2], _g[0], _g[1], _g[3], 1, c_white, 1, _piv, _b);
    }
}
