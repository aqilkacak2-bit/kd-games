/// obj_room_gen - Create: builds a random CHAMBER out of the Dark Future tileset (ts_df) in rm_gen_test
//   F5 = a new random room    F9 (obj_game) = to / from this test room
// Layout: a closed room with thick, uneven walls, a flat floor, raised side ledges, short floating
// platforms, orb lamps and spotlights. The player only jumps about 26px (less than one 32px tile), so
// every raised surface is reached with a grapple hook holder or a jump pad.

#macro KD_GEN_BOSS_CHANCE 25     // % of generated rooms where the TITAN STEEL boss turns up
#macro KD_GEN_SPAWN_EVERY  240    // (unused now: robots come in waves - KD_GEN_WAVE_GAP)
#macro KD_GEN_SPAWN_FIRST  120    // the first wave comes after 2 s
#macro KD_GEN_MAX_ALIVE    6      // never more than this many monsters at once
#macro KD_GEN_WAVE_GAP     90     // steps of quiet between one wave being destroyed and the next one's warnings
#macro KD_GEN_KILL_BASE    8      // robots to destroy in room 1 before the portal opens (+2 every room after)
if (!variable_global_exists("kd_gen_rooms")) global.kd_gen_rooms = 1;     // how many rooms deep you are (portals)

// ---------- the tileset: Dark Future (city-tile.png, cut into ts_df) - the only one ----------
tileset = ts_df;
neon    = true;                     // (the code below still checks "neon"; it is always the Dark Future look now)
// how dark the room is away from the lights (scr_kd_light)
ambient = make_colour_rgb(178, 172, 206);

// ---------- tile numbers in the tileset ----------
// every edge is a LIST: one is picked at random per tile (repeats = more common)
T_TOP_L   = [1];               // top-left corner of a block
T_TOP     = [2, 2, 2, 4];      // top edge
T_TOP_R   = [3];               // top-right corner
T_FILL    = [5, 5, 5, 6];      // inside of a block
T_WALL_L  = [8];               // left side
T_WALL_R  = [9];               // right side
T_BOT_L   = [10];
T_BOT     = [11];              // underside (ceiling)
T_BOT_R   = [12];
if (neon)
{
    // Dark Future (like the pack's example rooms): tech blocks, pink-framed blocks and rubble rocks on the
    // surfaces; the inside of thick walls is the dark void, so only the outer layer of blocks shows
    T_TOP_L  = [1, 16, 21];
    T_TOP    = [2, 4, 16, 17, 26, 21, 22, 25];      // (not 24: that rubble tile is mostly empty and looked like air)
    T_TOP_R  = [3, 18, 22];
    T_FILL   = [5];
    T_WALL_L = [8, 19, 25, 27];
    T_WALL_R = [9, 20, 25, 28];
    T_BOT_L  = [10, 16, 29];
    T_BOT    = [11, 7, 17, 23, 30];
    T_BOT_R  = [12, 18, 31];
}
T_PLAT_L  = 13;                // platform: left end, middle, right end
T_PLAT_M  = 14;
T_PLAT_R  = 15;
T_BACK    = [16, 16, 16, 16, 17, 17, 18];   // background wall
T_WINDOW  = 19;
T_BASE    = 20;                // baseboard (row just above the floor)
T_TRIM    = 21;                // trim under the ceiling
T_PILLAR  = 22;
T_PIPE    = 23;

// ---------- the seed: on a floor every room keeps its own (it looks the same when you come back); otherwise new ----------
my_node = kd_floor_node();                                     // this room on the floor (scr_kd_gen), undefined = none
randomise();
seed = is_struct(my_node) ? my_node.seed : irandom(999999);
random_set_seed(seed);

cell    = 32;
gw      = room_width  div cell;
gh      = room_height div cell;
ladders = [];                  // [x, top, bottom] for drawing
torches = [];                  // [x, y, phase]

// 0 = empty, 1 = solid block, 2 = platform
var _g = ds_grid_create(gw, gh);
ds_grid_clear(_g, 1);                                   // start fully solid, then carve the chamber

/// fill a rectangle of cells (clamped to the grid)
var _rect = function(_grid, _x0, _y0, _x1, _y1, _v)
{
    _x0 = max(0, _x0); _y0 = max(0, _y0);
    _x1 = min(ds_grid_width(_grid) - 1, _x1); _y1 = min(ds_grid_height(_grid) - 1, _y1);
    if (_x1 >= _x0 && _y1 >= _y0) ds_grid_set_region(_grid, _x0, _y0, _x1, _y1, _v);
};
/// true if every cell in the rectangle is empty (outside the grid = not empty)
var _empty = function(_grid, _x0, _y0, _x1, _y1)
{
    if (_x0 < 0 || _y0 < 0 || _x1 >= ds_grid_width(_grid) || _y1 >= ds_grid_height(_grid)) return false;
    return ds_grid_get_max(_grid, _x0, _y0, _x1, _y1) == 0;
};

// ---------- 1) carve the chamber: random size, random wall thickness ----------
var _wl = irandom_range(2, 3);                           // wall thickness left / right / top (thick: a tight cave)
var _wr = irandom_range(2, 3);
var _wt = irandom_range(1, 3);
// two layouts: "chamber" = one open hall with floating platforms and side ledges;
// "tiers" = three stacked levels split by internal floors with openings, the middle level narrowed by solid
// masses on both sides (with a little alcove), like a tower of rooms. You go up through the openings.
// "hall" = an ENCLOSED dungeon hall: thick walls and ceiling, a long ONE-WAY walkway (obj_oneway) across the
// middle that you jump up through (jump pads under it) and drop down through with S / DOWN.
#macro KD_GEN_TIERS_CHANCE 40     // % of normal / wide rooms built as stacked tiers (tall rooms are always tiers)
#macro KD_GEN_HALL_CHANCE  35     // % of normal / wide rooms built as an enclosed hall with a one-way walkway
shape  = variable_global_exists("kd_gen_shape") ? global.kd_gen_shape : "normal";   // scr_kd_gen: wide / normal / tall
var _lr = irandom(99);
layout = (shape == "tall" || _lr < KD_GEN_TIERS_CHANCE) ? "tiers" : ((_lr < KD_GEN_TIERS_CHANCE + KD_GEN_HALL_CHANCE) ? "hall" : "chamber");
// the floor's BOSS ARENA (the exit room - scr_kd_gen): one big rectangle, flat walls, a fixed set of floating
// platforms (2b below), no robot waves. The doors stay sealed until TITAN STEEL is down, then the portal appears.
if (shape == "boss") layout = "arena";
if (layout == "arena") { _wl = 2; _wr = 2; _wt = 2; }
if (layout == "tiers") { _wt = 1; }                      // tiers need the full height
if (layout == "hall")  { _wl = irandom_range(2, 3); _wr = irandom_range(2, 3); _wt = 2; }   // thick, closed-in walls
cx0       = _wl;                                         // inside of the chamber, in cells
cx1       = gw - 1 - _wr;
cy0       = _wt;
floor_row = (layout != "chamber") ? gh - 2 : gh - irandom_range(2, 3);   // top row of the floor
_rect(_g, cx0, cy0, cx1, floor_row - 1, 0);

// ---------- 1a) HALL: one long one-way walkway (grid 2) across the middle, wall to wall, with a heavy solid
//      block it runs into and 1-2 gaps to drop / bounce through. 4 open rows under it, 3+ over it. ----------
hall_row  = -1;                                          // the walkway's row (-1 = no walkway)
hall_pads = [];                                          // columns of the strong pads that bounce you up onto it
if (layout == "hall")
{
    hall_row = floor_row - 5;
    _rect(_g, cx0, hall_row, cx1, hall_row, 2);
    var _bw = irandom_range(3, 4);                       // the block: 2 rows deep, hanging under the walkway
    var _bx = irandom_range(cx0 + 5, cx1 - 4 - _bw);
    _rect(_g, _bx, hall_row, _bx + _bw - 1, hall_row + 1, 1);
    repeat (irandom_range(1, 2))                         // gaps (never next to the block or another gap)
    {
        repeat (20)
        {
            var _gw2 = irandom_range(2, 3);
            var _gx2 = irandom_range(cx0 + 2, cx1 - 1 - _gw2);
            var _ok = true;
            for (var c = _gx2 - 1; c <= _gx2 + _gw2; c++) if (_g[# c, hall_row] != 2) _ok = false;
            if (!_ok) continue;
            _rect(_g, _gx2, hall_row, _gx2 + _gw2 - 1, hall_row, 0);
            break;
        }
    }
}

// ---------- 1b) TIERS: levels of 3 open rows split by 1-row floors (as many as fit: 3 in a short room,
//      ~5 in a tall tower). Middle levels are narrowed by solid masses from the walls (with an alcove);
//      every floor has 1-2 openings that line up with the open part of the levels above and below. ----------
tier_gaps   = [];                                        // [column at the middle of an opening, its floor row]
tier_floors = [];                                        // the internal floor rows, top to bottom
if (layout == "tiers")
{
    var _H = floor_row - cy0;
    var _nf = max(1, floor((_H - 3) / 4));               // internal floors
    var _tier_h = floor((_H - _nf) / (_nf + 1));         // open rows per level
    var _extra = (_H - _nf) - _tier_h * (_nf + 1);       // leftover rows go to the bottom level
    // each level's open span [left, right]: top + bottom levels are full width, the others narrowed
    var _span = [];
    for (var k = 0; k <= _nf; k++) array_push(_span, [cx0, cx1]);
    for (var k = 0; k < _nf; k++)
    {
        var _fr = cy0 + (k + 1) * _tier_h + k;
        array_push(tier_floors, _fr);
        _rect(_g, cx0, _fr, cx1, _fr, 1);
    }
    for (var k = 1; k < _nf; k++)                        // the middle levels
    {
        var _top = tier_floors[k - 1] + 1, _bot = tier_floors[k] - 1;
        var _L = cx0 + irandom_range(2, 6), _R = cx1 - irandom_range(2, 6);
        if (_R - _L < 9) { _L = cx0 + 2; _R = cx1 - 2; }
        _rect(_g, cx0, _top, _L, _bot, 1);
        _rect(_g, _R, _top, cx1, _bot, 1);
        // an alcove cut into one of the masses, on the level's floor (a pocket for a crate)
        if (irandom(1) == 0) _rect(_g, max(cx0, _L - irandom_range(2, 3)), _bot - 1, _L, _bot, 0);
        else                 _rect(_g, _R, _bot - 1, min(cx1, _R + irandom_range(2, 3)), _bot, 0);
        _span[k] = [_L + 1, _R - 1];
    }
    // openings: inside the open part of BOTH levels a floor sits between
    for (var k = 0; k < _nf; k++)
    {
        var _fr2 = tier_floors[k];
        var _a = max(_span[k][0], _span[k + 1][0]) + 1, _b = min(_span[k][1], _span[k + 1][1]) - 1;
        var _n = irandom_range(1, 2), _tries = 0;
        while (_n > 0 && _tries < 30)
        {
            _tries += 1;
            var _gwid = irandom_range(2, 3);
            if (_b - _gwid < _a) break;
            var _gx0 = irandom_range(_a, _b - _gwid + 1);
            if (_g[# _gx0 - 1, _fr2] != 1 || _g[# _gx0 + _gwid, _fr2] != 1) continue;   // keep openings apart
            _rect(_g, _gx0, _fr2, _gx0 + _gwid - 1, _fr2, 2);   // bridged by a ONE-WAY platform: jump / bounce up through it, S drops you back down
            array_push(tier_gaps, [_gx0 + _gwid div 2, _fr2]);
            _n -= 1;
        }
    }
}
// ---------- 1c) the WAYS OUT to the rooms next to this one on the floor (scr_kd_gen). Most are plain OPENINGS:
//      west / east = a tunnel through the side wall at floor level (walk out), north = a shaft up through the ceiling
//      (a strong jump pad under it throws you up), south = a hole in the floor (drop down). Only the TREASURE room
//      is behind a door that needs a KEY (obj_room_door). Openings are blocked by an energy barrier
//      (obj_room_barrier) until this room's robots are destroyed. They're carved for real just before the tiles. ----------
openings  = [];                   // { dir, to, col } - col = the shaft / hole's first column (north / south)
key_links = [];                   // links through a key door (to or from the treasure room)
if (is_struct(my_node))
{
    for (var k = 0; k < array_length(my_node.links); k++)
    {
        var _lk = my_node.links[k];
        if (my_node.kind == "vault" || global.kd_floor.nodes[_lk.to].kind == "vault") { array_push(key_links, _lk); continue; }
        var _oc = -1;
        if (_lk.dir == "north") _oc = round(lerp(cx0 + 3, cx1 - 5, 0.32));
        if (_lk.dir == "south") _oc = round(lerp(cx0 + 3, cx1 - 5, 0.70));
        array_push(openings, { dir : _lk.dir, to : _lk.to, col : _oc });
    }
}
var _open_side = function(_list, _d) { for (var k = 0; k < array_length(_list); k++) if (_list[k].dir == _d) return true; return false; };

// ---------- 2) uneven walls: ceiling bumps, side outcrops, alcoves ----------
if (layout != "tiers" && layout != "arena") repeat (irandom_range(2, 5))   // blocks hanging from the ceiling (not in tiers: too low)
{
    var _bx = irandom_range(cx0 + 2, cx1 - 6);
    _rect(_g, _bx, cy0, _bx + irandom_range(1, 4), cy0 + irandom_range(0, 1), 1);
}
if (layout != "arena") repeat (irandom_range(1, 3))      // alcoves cut up into the ceiling
{
    var _ax = irandom_range(cx0 + 1, cx1 - 4);
    if (cy0 > 0) _rect(_g, _ax, cy0 - 1, _ax + irandom_range(1, 3), cy0 - 1, 0);
}
if (layout != "tiers" && layout != "arena") for (var _side = 0; _side < 2; _side++)   // outcrops on the side walls, high up
{
    repeat (irandom_range(0, 2))
    {
        var _oy = irandom_range(cy0 + 1, (layout == "hall") ? hall_row - 3 : floor_row - 6);   // (hall: above the walkway)
        var _ox = (_side == 0) ? cx0 : cx1;
        _rect(_g, _ox, _oy, _ox, _oy + irandom_range(1, 2), 1);
    }
}

// ---------- 2a) TIGHT SPACE: a low, STEPPED cave ceiling (it drops in chunks of a few columns) and heavy rock
//      masses jutting out of the side walls, so the room feels cramped like a cave. Always leaves enough
//      headroom over the floor (chamber) / the walkway (hall) to walk, jump and land. ----------
#macro KD_GEN_TIGHT_DROP 3        // the ceiling drops by up to this many rows in places
if (layout != "tiers" && layout != "arena")
{
    var _lim = (layout == "hall") ? hall_row - 3 : floor_row - 5;     // the ceiling never comes lower than this row
    var _cc = cx0;
    while (_cc <= cx1)
    {
        var _run = irandom_range(3, 7);
        var _dr  = irandom(KD_GEN_TIGHT_DROP);
        var _bot = min(_lim, cy0 + _dr - 1);                         // the lowest solid row of this chunk
        if (_dr > 0 && _bot >= cy0) _rect(_g, _cc, cy0, min(cx1, _cc + _run - 1), _bot, 1);
        _cc += _run;
    }
    // rock masses out of the side walls (mid height, above the tunnels at the floor)
    for (var _side = 0; _side < 2; _side++)
    {
        if (irandom(99) >= 70) continue;
        var _mw = irandom_range(2, 4), _mh = irandom_range(2, 3);
        var _my = irandom_range(cy0 + 2, max(cy0 + 2, _lim + 1 - _mh + 1));
        if (_my + _mh - 1 > floor_row - 4) continue;                  // (never down at the floor: the doors / tunnels are there)
        if (_side == 0) _rect(_g, cx0, _my, cx0 + _mw - 1, _my + _mh - 1, 1);
        else            _rect(_g, cx1 - _mw + 1, _my, cx1, _my + _mh - 1, 1);
    }
    // a chunky rock pillar hanging down from the ceiling in a chamber (you walk under it)
    if (layout == "chamber" && irandom(1) == 0)
    {
        var _pw = irandom_range(2, 3);
        var _px2 = irandom_range(cx0 + 5, cx1 - 5 - _pw);
        _rect(_g, _px2, cy0, _px2 + _pw - 1, min(_lim, cy0 + irandom_range(3, 5)), 1);
    }
}

// ---------- 2b) a SEALED VAULT (some rooms): a small room at floor level against one side wall, 3 cells wide and
//      2 high under a solid roof, closed by a key door (obj_key_door). Inside: gear that is at least Rare.
//      The key is somewhere in the room - floating up on a level, or a room NPC gives it to you. ----------
#macro KD_GEN_VAULT_CHANCE 50     // % of rooms with a sealed vault
#macro KD_GEN_NPC_CHANCE   55     // % of rooms (without a vault key to hand out) with someone to talk to
vault      = undefined;           // [first inside column, last inside column, door column, side 0 = left / 1 = right]
var _vault_cols = [];             // every column the vault + its door use (kept clear of the start, crates, spawns)
var _force_vault = is_struct(my_node) && my_node.kind == "vault";          // the floor's treasure room always has one
if ((_force_vault || irandom(99) < KD_GEN_VAULT_CHANCE) && cx1 - cx0 >= 14 && layout != "arena")
{
    var _sides = array_shuffle([0, 1]);
    for (var _vi = 0; _vi < 2 && !is_array(vault); _vi++)
    {
        var _vs  = _sides[_vi];
        if (_open_side(openings, (_vs == 0) ? "west" : "east")) continue;    // a tunnel comes in on that side
        var _vx0 = (_vs == 0) ? cx0 : cx1 - 2;
        var _vx1 = _vx0 + 2;
        var _vd  = (_vs == 0) ? _vx1 + 1 : _vx0 - 1;
        var _va  = min(_vx0, _vd), _vb = max(_vx1, _vd);
        // in a tower, the roof can be a level's floor: never cover one of its openings (that would cut the way up)
        var _clash = false;
        for (var k = 0; k < array_length(tier_gaps); k++) if (tier_gaps[k][1] == floor_row - 3 && tier_gaps[k][0] >= _va - 2 && tier_gaps[k][0] <= _vb + 2) _clash = true;
        if (_clash) continue;
        _rect(_g, _va, floor_row - 3, _vb, floor_row - 3, 1);       // the roof (over the door too)
        _rect(_g, _va, floor_row - 2, _vb, floor_row - 1, 0);       // inside + the door's space (the door is an object)
        vault = [_vx0, _vx1, _vd, _vs];
        for (var c = _va; c <= _vb; c++) array_push(_vault_cols, c);
    }
}
var _in_vault = function(_c, _cols) { for (var k = 0; k < array_length(_cols); k++) if (_cols[k] == _c) return true; return false; };

// ---------- 3) raised side ledges, reached by a ladder onto a lip ----------
var _ledge_lips = [];
for (var _side = 0; _side < 2; _side++)
{
    if (layout != "chamber" || irandom(2) == 0) continue;  // sometimes no ledge on this side (tiers / hall: never)
    if (_open_side(openings, (_side == 0) ? "west" : "east")) continue;     // a tunnel comes in on that side
    if (is_array(vault) && vault[3] == _side) continue;  // the vault is on this side
    var _lw = irandom_range(3, 6);
    var _lh = irandom_range(2, 3);                       // rows high
    var _top = floor_row - _lh;
    if (_side == 0)
    {
        _rect(_g, cx0, _top, cx0 + _lw - 1, floor_row - 1, 1);
        var _lip = cx0 + _lw;                            // one platform tile sticks out past the edge
    }
    else
    {
        _rect(_g, cx1 - _lw + 1, _top, cx1, floor_row - 1, 1);
        var _lip = cx1 - _lw;
    }
    _g[# _lip, _top] = 2;
    array_push(_ledge_lips, [_lip, _top]);
}

// ---------- 4) short floating platforms with room above and below ----------
var _plats = [];
var _want  = (layout == "arena") ? 0 : ((layout == "hall") ? irandom_range(0, 2) : irandom_range(3, 6));
repeat (60)
{
    if (array_length(_plats) >= _want) break;
    var _len = irandom_range(2, 4);
    var _px  = irandom_range(cx0 + 1, cx1 - _len);
    var _py  = irandom_range(cy0 + 3, floor_row - 3);    // 2 free rows above, at least 2 below
    // keep clear: one cell around it sideways, 2 rows above, 2 rows below
    if (!_empty(_g, _px - 1, _py - 2, _px + _len, _py + 2)) continue;
    for (var k = 0; k < _len; k++) _g[# _px + k, _py] = 2;
    array_push(_plats, [_px, _px + _len - 1, _py]);
}

// ---------- 4b) the BOSS ARENA's platforms: the same every time, mirrored - one low in the middle, two at middle
//      height to the left / right, and two high ones against the side walls. Strong jump pads under the middle ones. ----------
arena_pads = [];
if (layout == "arena")
{
    var _mid = (cx0 + cx1) div 2, _qx = round((cx1 - cx0 + 1) * 0.22);
    var _ap = [[_mid - 3, _mid + 2, floor_row - 3],                    // (3 rows apart: the arena is only 16 rows tall)
               [cx0 + _qx - 3, cx0 + _qx + 2, floor_row - 6], [cx1 - _qx - 2, cx1 - _qx + 3, floor_row - 6],
               [cx0, cx0 + 4, floor_row - 9], [cx1 - 4, cx1, floor_row - 9]];
    for (var k = 0; k < array_length(_ap); k++)
    {
        var _a = _ap[k];
        if (_a[2] < cy0 + 2) continue;                                  // (no room under a low ceiling)
        for (var c = _a[0]; c <= _a[1]; c++) _g[# c, _a[2]] = 2;
        array_push(_plats, _a);
    }
    // a strong pad on the floor under each middle-height platform: it throws you up THROUGH it (one-way) onto it
    for (var k = 1; k <= 2; k++)
    {
        var _pcx = (_ap[k][0] + _ap[k][1]) div 2;
        var _jp2 = instance_create_depth(_pcx * cell + cell / 2, floor_row * cell, 5, obj_jump_pad);
        _jp2.bounce_power = sqrt(2 * 0.25 * ((floor_row - _ap[k][2]) * cell + 18));
        array_push(arena_pads, _pcx);
    }
}

// ---------- 5) a way up onto every platform / ledge ----------
// (no ladders any more: grapple hook holders get you up instead - the grapple gun is the C key)
// A holder hangs in the open air just past one end of a platform / ledge lip, one cell above its top:
// from below you have a clear line to it, grapple, swing up and let go over the platform.
hooks = [];                                              // [x, y] of every holder (kept clear of crates etc.)
var _add_hook = function(_grid, _cx, _row, _cell, _list)
{
    if (_cx < 0 || _row < 1 || _cx >= ds_grid_width(_grid)) return false;
    if (_grid[# _cx, _row] != 0 || _grid[# _cx, _row - 1] != 0) return false;   // needs open air there
    var _hx = _cx * _cell + _cell / 2, _hy = _row * _cell - 4;
    instance_create_depth(_hx, _hy, 5, obj_grapple_point);
    array_push(_list, [_hx, _hy]);
    return true;
};
for (var i = 0; i < array_length(_ledge_lips); i++)
{
    var _lp = _ledge_lips[i];
    if (!_add_hook(_g, _lp[0] + 1, _lp[1], cell, hooks)) _add_hook(_g, _lp[0] - 1, _lp[1], cell, hooks);
}
for (var i = 0; i < array_length(_plats); i++)
{
    var _pl = _plats[i];
    var _first = choose(-1, 1);
    var _c1 = (_first < 0) ? _pl[0] - 1 : _pl[1] + 1;
    var _c2 = (_first < 0) ? _pl[1] + 1 : _pl[0] - 1;
    if (!_add_hook(_g, _c1, _pl[2], cell, hooks)) _add_hook(_g, _c2, _pl[2], cell, hooks);
}
// TIERS: every opening in a floor gets a holder just above it (grapple straight up through) and a strong
// jump pad on the surface below it (a normal pad only lifts ~3 cells; a level is ~4)
for (var i = 0; i < array_length(tier_gaps); i++)
{
    var _gc = tier_gaps[i][0], _gr = tier_gaps[i][1];
    _add_hook(_g, _gc, _gr - 1, cell, hooks);
    var _sr = _gr + 1;
    while (_sr < gh && _g[# _gc, _sr] == 0) _sr += 1;            // down to the surface under the opening
    if (_sr < gh && _sr - _gr >= 2)
    {
        var _jp = instance_create_depth(_gc * cell + cell / 2, _sr * cell, 5, obj_jump_pad);
        _jp.bounce_power = sqrt(2 * 0.25 * ((_sr - _gr) * cell + 14));   // just enough to clear the opening onto the next level
    }
}

// HALL: 2 strong jump pads on the floor right under the walkway - they throw you up THROUGH it (it is one-way)
// and you land on top. Kept clear of crates (their columns count as holders below).
if (layout == "hall")
{
    var _cols = [];
    for (var c = cx0 + 1; c < cx1; c++)
    {
        if (_g[# c, hall_row] != 2) continue;
        var _clear = true;
        for (var r = hall_row + 1; r < floor_row; r++) if (_g[# c, r] != 0) _clear = false;
        if (_clear && _g[# c, floor_row] == 1) array_push(_cols, c);
    }
    _cols = array_shuffle(_cols);
    for (var k = 0; k < array_length(_cols) && array_length(hall_pads) < 2; k++)
    {
        var _pc2 = _cols[k], _far = true;
        for (var q = 0; q < array_length(hall_pads); q++) if (abs(hall_pads[q] - _pc2) < 6) _far = false;
        if (!_far || _pc2 <= cx0 + 2) continue;                       // (not right on top of the start)
        var _hp = instance_create_depth(_pc2 * cell + cell / 2, floor_row * cell, 5, obj_jump_pad);
        _hp.bounce_power = sqrt(2 * 0.25 * ((floor_row - hall_row) * cell + 18));
        array_push(hall_pads, _pc2);
        array_push(hooks, [_pc2 * cell + cell / 2, floor_row * cell]);   // not a holder: just keeps crates off it
    }
}

// ---------- 5b) carve the OPENINGS (after everything else, so nothing fills them in again) + a pad under each shaft ----------
for (var k = 0; k < array_length(openings); k++)
{
    var _o = openings[k];
    switch (_o.dir)
    {
        case "west":  _rect(_g, 0, floor_row - 2, cx0 + 1, floor_row - 1, 0); break;   // 2 cells tall: a door fits
        case "east":  _rect(_g, cx1 - 1, floor_row - 2, gw - 1, floor_row - 1, 0); break;
        case "south": _rect(_g, _o.col, floor_row, _o.col + 1, gh - 1, 0); break;
        case "north":
            _rect(_g, _o.col, 0, _o.col + 2, cy0 - 1, 0);                       // through the ceiling
            for (var c = _o.col; c <= _o.col + 2; c++)                          // and a clear way up inside:
            for (var r = cy0; r < floor_row; r++)                               // level floors become one-way, blocks go
            {
                if (_g[# c, r] != 1) continue;
                var _is_floor = false;
                for (var q = 0; q < array_length(tier_floors); q++) if (tier_floors[q] == r) _is_floor = true;
                _g[# c, r] = _is_floor ? 2 : 0;
            }
            if (_g[# _o.col, floor_row] == 0) _g[# _o.col, floor_row] = 1;      // something to stand the pad on
            var _np = instance_create_depth(_o.col * cell + cell / 2, floor_row * cell, 5, obj_jump_pad);
            _np.bounce_power = sqrt(2 * 0.25 * (floor_row * cell + 70));       // right out through the top of the room
            array_push(hooks, [_o.col * cell + cell / 2, floor_row * cell]);   // (keeps crates off it)
            break;
    }
}

// ---------- 6) tile layers, made in code (back = walls, front = solid tiles) ----------
var _lb = layer_create(95, "GenBack");
var _lf = layer_create(90, "GenFront");
tm_back  = layer_tilemap_create(_lb, 0, 0, tileset, gw, gh);
tm_front = layer_tilemap_create(_lf, 0, 0, tileset, gw, gh);

// Dark Future: no back-wall tiles - the purple city skyline shows behind the chamber (tiled across, its
// bottom on the room's floor). The old tileset keeps its tiled back wall.
// Some rooms show the neon KL CITY at night instead (spr_bg_kl_city): scaled to the room's height, its bottom on
// the floor, tiled sideways, a touch darker so the play area reads, and moving at half the camera's speed (parallax).
// PARALLAX: every background layer moves slower than the camera, sideways AND up/down - the further away, the
// slower (par 1 = stuck to the screen = infinitely far, 0 = stuck to the room). They sit on the floor when the
// camera is at the bottom. KL city rooms get two depths: the city far back + a near skyline of silhouettes.
#macro KD_GEN_CITY_CHANCE 50      // % of rooms with the KL city background
bg_layers = [];                   // [layer, its y when the camera is at the bottom, parallax x, parallax y]
if (neon)
{
    var _lfill = layer_create(100, "GenSkyFill");                          // the sky colour behind it all (no gap above in tall rooms)
    var _fb = layer_background_create(_lfill, -1);
    layer_background_blend(_fb, make_colour_rgb(51, 28, 98));
    var _lsky = layer_create(99, "GenSky");
    if (irandom(99) < KD_GEN_CITY_CHANCE)
    {
        // far: the KL city (scaled to the room's height), a touch darker so the play area reads
        var _cbg = layer_background_create(_lsky, spr_bg_kl_city);
        var _cs = clamp(room_height / sprite_get_height(spr_bg_kl_city), 0.5, 1);
        layer_background_xscale(_cbg, _cs);
        layer_background_yscale(_cbg, _cs);
        layer_background_htiled(_cbg, true);
        layer_background_blend(_cbg, make_colour_rgb(190, 180, 210));
        array_push(bg_layers, [_lsky, room_height - sprite_get_height(spr_bg_kl_city) * _cs, 0.75, 0.6]);
        // near: dark rooftops with neon windows, in front of the city, moving faster (closer)
        var _lnear = layer_create(97, "GenSkyNear");
        var _nb = layer_background_create(_lnear, spr_bg_kl_near);
        layer_background_htiled(_nb, true);
        array_push(bg_layers, [_lnear, room_height - sprite_get_height(spr_bg_kl_near), 0.35, 0.25]);
    }
    else
    {
        var _bg = layer_background_create(_lsky, spr_df_city_bg);
        layer_background_htiled(_bg, true);
        array_push(bg_layers, [_lsky, room_height - sprite_get_height(spr_df_city_bg), 0.6, 0.45]);
    }
}
// background wall inside the chamber: panels, then pillars, pipes, windows, trim, baseboard
if (!neon) for (var i = 0; i < gw; i++)
for (var j = 0; j < gh; j++) tilemap_set(tm_back, T_BACK[irandom(array_length(T_BACK) - 1)], i, j);
if (!neon) repeat (irandom_range(1, 2))
{
    var _px = irandom_range(cx0 + 2, cx1 - 2);
    for (var j = cy0; j < floor_row; j++) tilemap_set(tm_back, T_PILLAR, _px, j);
}
if (!neon) repeat (irandom_range(0, 2))
{
    var _py = irandom_range(cy0 + 1, floor_row - 3);
    var _px = irandom_range(cx0, cx1 - 5);
    var _pl = irandom_range(3, 7);
    for (var k = 0; k < _pl; k++) tilemap_set(tm_back, T_PIPE, _px + k, _py);
}
if (!neon) repeat (irandom_range(1, 3))
{
    tilemap_set(tm_back, T_WINDOW, irandom_range(cx0 + 1, cx1 - 1), irandom_range(cy0 + 1, floor_row - 3));
}
if (!neon) for (var i = cx0; i <= cx1; i++)
{
    tilemap_set(tm_back, T_TRIM, i, cy0);
    tilemap_set(tm_back, T_BASE, i, floor_row - 1);
}

// front tiles: pick each solid tile from its neighbours
var _solid = function(_grid, _x, _y)
{
    if (_x < 0 || _y < 0 || _x >= ds_grid_width(_grid) || _y >= ds_grid_height(_grid)) return true;
    return _grid[# _x, _y] == 1;
};
for (var i = 0; i < gw; i++)
for (var j = 0; j < gh; j++)
{
    var _v = _g[# i, j];
    if (_v == 0 || _v == 2) continue;                   // (one-way platforms draw themselves: obj_oneway)
    var _t;
    if (_v == 2)
    {
        var _pl_l = (i > 0 && _g[# i - 1, j] != 0);
        var _pl_r = (i < gw - 1 && _g[# i + 1, j] != 0);
        _t = (_pl_l && _pl_r) ? T_PLAT_M : ((!_pl_l && !_pl_r) ? T_PLAT_M : ((!_pl_l) ? T_PLAT_L : T_PLAT_R));
    }
    else
    {
        var _up = _solid(_g, i, j - 1), _dn = _solid(_g, i, j + 1);
        var _lt = _solid(_g, i - 1, j), _rt = _solid(_g, i + 1, j);
        var _list;
        if (!_up)      _list = (!_lt) ? T_TOP_L : ((!_rt) ? T_TOP_R : T_TOP);
        else if (!_dn) _list = (!_lt) ? T_BOT_L : ((!_rt) ? T_BOT_R : T_BOT);
        else if (!_lt) _list = T_WALL_L;
        else if (!_rt) _list = T_WALL_R;
        else           _list = T_FILL;
        _t = _list[irandom(array_length(_list) - 1)];
    }
    tilemap_set(tm_front, _t, i, j);
}

// ---------- 7) Dark Future: orb lamps standing on the floor + pink grass tufts on surfaces ----------
orbs  = [];                    // [x, y (feet), phase, lit, its obj_light, glow 0..1] - dark until you press E by one
#macro KD_GEN_ORB_LIT 40          // % of orb lamps that are already lit when you arrive
orb_near  = -1;                // the orb you're standing by (E lights it; its tag shows in Draw GUI)
orb_tag_a = 0;
orb_tag_i = 0;                 // (which orb the fading tag belongs to)
spots = [];                    // [x, y, colour] ceiling spotlight fittings (drawn in Draw)
grass = [];                    // [x, y (feet), frame, flip, bend, bend speed, phase] (kd_grass_step)
if (neon)
{
    // a free cell with a surface right under it
    var _surface = function(_grid, _x, _y) { return _grid[# _x, _y] == 0 && _y + 1 < ds_grid_height(_grid) && _grid[# _x, _y + 1] != 0; };
    repeat (irandom_range(2, 4))
    {
        repeat (30)
        {
            var _ox2 = irandom_range(cx0, cx1), _oy2 = irandom_range(cy0 + 1, floor_row - 1);
            if (_surface(_g, _ox2, _oy2)) { array_push(orbs, [_ox2 * cell + cell / 2, (_oy2 + 1) * cell, random(100), false, noone, 0]); break; }
        }
    }
    for (var i = cx0; i <= cx1; i++)
    for (var j = cy0; j < floor_row; j++)
    {
        if (_surface(_g, i, j) && irandom(2) == 0)
            array_push(grass, [i * cell + irandom_range(6, 26), (j + 1) * cell, irandom(sprite_get_number(spr_df_grass) - 1), choose(-1, 1), 0, 0, random(100)]);
    }
}
// ---------- 7b) torches on the back wall, about head height above a surface (old tileset) ----------
if (!neon) repeat (irandom_range(3, 6))
{
    repeat (20)
    {
        var _tx = irandom_range(cx0, cx1);
        var _ty = irandom_range(cy0 + 1, floor_row - 1);
        // free cell with a surface two cells below it
        if (_g[# _tx, _ty] == 0 && _ty + 2 < gh && _g[# _tx, _ty + 1] == 0 && _g[# _tx, _ty + 2] != 0)
        {
            array_push(torches, [_tx * cell + cell / 2, _ty * cell + 12, random(100)]);
            // each torch is a real light: a warm pool of light round it in the dark (scr_kd_light)
            var _tl = instance_create_depth(_tx * cell + cell / 2, _ty * cell + 8, 0, obj_light);
            _tl.light_colour = make_colour_rgb(255, 160, 70); _tl.light_dir = 90; _tl.light_cone = 360;
            _tl.light_range = 120; _tl.light_intensity = 1.15;
            break;
        }
    }
}

// ---------- 8) collisions: one stretched obj_solid per run of solid cells in a row; every run of platform
//      cells is ONE-WAY (obj_oneway, scr_kd_oneway): jump up through it, land on it, S / DOWN drops you through ----------
#macro KD_ONEWAY_THICK 8          // px of the one-way platform's mask (its art is 12 px; you land on the top edge)
for (var j = 0; j < gh; j++)
{
    var i = 0;
    while (i < gw)
    {
        var _v = _g[# i, j];
        if (_v == 0) { i += 1; continue; }
        var _s0 = i;
        while (i < gw && _g[# i, j] == _v) i += 1;
        var _s = instance_create_depth(_s0 * cell, j * cell, (_v == 2) ? 1 : 0, (_v == 2) ? obj_oneway : obj_solid);
        _s.image_xscale = (i - _s0) * cell;
        _s.image_yscale = (_v == 2) ? KD_ONEWAY_THICK : cell;
    }
}

// ---------- 8a) energy BARRIERS across the openings while this room still has robots (obj_room_barrier) ----------
if (!(is_struct(my_node) && my_node.cleared))
{
    for (var k = 0; k < array_length(openings); k++)
    {
        var _o = openings[k], _bx = 0, _by = 0, _bw = cell, _bh = cell;
        switch (_o.dir)
        {
            case "west":  _bx = (cx0 - 1) * cell; _by = (floor_row - 2) * cell; _bh = cell * 2; break;
            case "east":  _bx = (cx1 + 1) * cell; _by = (floor_row - 2) * cell; _bh = cell * 2; break;
            case "north": _bx = _o.col * cell;    _by = (cy0 - 1) * cell;      _bw = cell * 3; break;
            case "south": _bx = _o.col * cell;    _by = floor_row * cell;      _bw = cell * 2; break;
        }
        var _bar = instance_create_depth(_bx, _by, 70, obj_room_barrier);
        _bar.image_xscale = _bw;
        _bar.image_yscale = _bh;
        _bar.dir = _o.dir;
        _bar.spr = kd_door_spr(_o.to);                                    // (the red boss gate into / inside the arena)
    }
}

// ---------- 8b) hanging VINES under the ceilings (scr_kd_vines): droop between two points, sway a little,
//      and you brush them aside when you move through them. More in wider rooms. ----------
#macro KD_GEN_VINES_PER_10 3      // about this many vines per 10 cells of room width (they grow in clumps of 2-5)
vines = kd_vines_generate(_g, cell, cx0, cx1, cy0, floor_row - 3, max(3, round((cx1 - cx0) / 10 * KD_GEN_VINES_PER_10) + irandom(2)));

// ---------- 9) start the player on the floor, on the first free column from the left ----------
var _start = cx0;
while (_start < cx1 && (_g[# _start, floor_row - 1] != 0 || _in_vault(_start, _vault_cols) || _in_vault(_start - 1, _vault_cols))) _start += 1;   // (never inside the vault)
// ---------- 9a) DOORS to the rooms next to this one (obj_room_door): west at the left end of the floor, east at the
//      right end, north / south on the floor a third and two thirds across. You arrive at the door you came through.
door_cols = [];
var _arrive_col = _start, _arrive_y = floor_row * cell, _arrive_vsp = 0;
if (is_struct(my_node))
{
    var _east = cx1;
    while (_east > cx0 && (_g[# _east, floor_row - 1] != 0 || _in_vault(_east, _vault_cols) || _in_vault(_east + 1, _vault_cols))) _east -= 1;
    for (var k = 0; k < array_length(key_links); k++)
    {
        var _lk = key_links[k];
        var _dc = _start;
        if (_lk.dir == "east") _dc = _east;
        else if (_lk.dir == "north" || _lk.dir == "south")
        {
            var _want_c = round(lerp(cx0, cx1, (_lk.dir == "north") ? 0.36 : 0.64));
            _dc = -1;
            for (var o = 0; o < (cx1 - cx0) && _dc < 0; o++)                  // the nearest clear floor column to it
            {
                var _c1 = _want_c + ((o mod 2 == 0) ? o div 2 : -(o div 2 + 1));
                if (_c1 <= cx0 || _c1 >= cx1 || _in_vault(_c1, _vault_cols) || abs(_c1 - _start) < 2 || abs(_c1 - _east) < 2) continue;
                var _clash2 = false;
                for (var q = 0; q < array_length(door_cols); q++) if (abs(door_cols[q] - _c1) < 3) _clash2 = true;
                if (!_clash2 && _g[# _c1, floor_row] != 0 && _g[# _c1, floor_row - 1] == 0 && _g[# _c1, floor_row - 2] == 0) _dc = _c1;
            }
            if (_dc < 0) _dc = (_lk.dir == "north") ? _start + 1 : _east - 1;
        }
        var _dr = instance_create_depth(_dc * cell + cell / 2, floor_row * cell, 80, obj_room_door);
        _dr.dir = _lk.dir;
        _dr.target = _lk.to;
        _dr.spr = kd_door_spr(_lk.to);
        _dr.needs_key = (global.kd_floor.nodes[_lk.to].kind == "vault") && !kd_floor_link_open(global.kd_floor.cur, _lk.to);
        array_push(door_cols, _dc);
        if (_lk.dir == global.kd_arrive_dir) _arrive_col = _dc;
    }
    // came in through an OPENING: west / east = just inside the tunnel, north = dropping in under the shaft
    // (beside its pad), south = popping up out of the hole in the floor (beside it)
    for (var k = 0; k < array_length(openings); k++)
    {
        var _o = openings[k];
        if (_o.dir != global.kd_arrive_dir) continue;
        switch (_o.dir)
        {
            case "west":  _arrive_col = cx0; break;
            case "east":  _arrive_col = cx1; break;
            case "north": _arrive_col = _o.col + 2; _arrive_y = cy0 * cell + 28; break;
            case "south": _arrive_col = (_g[# _o.col + 2, floor_row] != 0) ? _o.col + 2 : _o.col - 1; _arrive_vsp = -4.5; break;
        }
    }
}
with (obj_player)
{
    x = _arrive_col * other.cell + other.cell / 2;
    y = _arrive_y;
    xstart = x;
    ystart = other.floor_row * other.cell;
    hsp = 0;
    vsp = _arrive_vsp;
    arrive_vsp = _arrive_vsp;              // (web build: its Create may run after this and reset vsp - it re-applies this)
}
// ---------- 10) robots come in WAVES through spawn WARNINGS (obj_room_gen Step) ----------
#macro KD_SPAWN_WARN 90           // steps (1.5 s) a spawn WARNING shows before the robot appears there
spawn_warn = [];                  // { x, y (where it appears), fy (the floor under it), kind, t } - drawn in Draw / Draw GUI
// (the first wave comes from obj_room_gen Step, all together - KD_GEN_SPAWN_FIRST)

// ---------- 11) crates (stacks of 1-2) and bouncy jump pads on the main floor ----------
// only on clear floor: nothing in the two cells above, and not next to the start point or a ladder
var _used = [_start];
for (var i = 0; i < array_length(door_cols); i++) array_push(_used, door_cols[i]);           // keep the doors clear
for (var i = 0; i < array_length(hooks); i++) array_push(_used, floor(hooks[i][0] / cell));   // keep the floor under a holder clear
for (var i = 0; i < array_length(_vault_cols); i++) array_push(_used, _vault_cols[i]);       // ...and the vault + its door
var _free_col = function(_grid, _c, _fr, _used)
{
    if (_grid[# _c, _fr] == 0 || _grid[# _c, _fr - 1] != 0 || _grid[# _c, _fr - 2] != 0) return false;
    for (var k = 0; k < array_length(_used); k++) if (abs(_used[k] - _c) <= 1) return false;
    return true;
};
repeat (irandom_range(4, 7))                                       // crate stacks (obj_crate: y = floor - 21, +26 per crate)
{
    repeat (30)
    {
        var _cc = irandom_range(cx0, cx1);
        if (!_free_col(_g, _cc, floor_row, _used)) continue;
        var _hgt = irandom_range(1, 2);
        for (var s = 0; s < _hgt; s++) instance_create_depth(_cc * cell + 4, floor_row * cell - 21 - s * 26, 0, obj_crate);
        array_push(_used, _cc);
        break;
    }
}
/// room for a (floating) jump pad on top of cell row _r at column _c: 4 open cells straight up (it launches you -
/// a low ceiling right over it would just bonk you, and it would overlap the rock) and no wall right beside it
var _pad_ok = function(_grid, _c, _r)
{
    if (_r < 5 || _c < 1 || _c >= ds_grid_width(_grid) - 1) return false;
    for (var k = 1; k <= 4; k++) if (_grid[# _c, _r - k] != 0) return false;
    if (_grid[# _c - 1, _r - 1] == 1 || _grid[# _c + 1, _r - 1] == 1) return false;
    return true;
};
repeat (irandom_range(1, 2))                                       // jump pads (origin = the bottom of the pad)
{
    repeat (30)
    {
        var _jc = irandom_range(cx0 + 1, cx1 - 1);
        if (!_free_col(_g, _jc, floor_row, _used) || !_pad_ok(_g, _jc, floor_row)) continue;
        instance_create_depth(_jc * cell + cell / 2, floor_row * cell, 5, obj_jump_pad);
        array_push(_used, _jc);
        break;
    }
}
// ...and 3-6 more crates UP on the levels: tier floors, alcoves, platforms and ledges (any surface with
// room above it, away from the start, holders and openings)
var _up_spots = [];
for (var i = cx0; i <= cx1; i++)
for (var j = cy0 + 1; j < floor_row - 1; j++)
{
    if (_g[# i, j] == 0 && _g[# i, j - 1] == 0 && _g[# i, j + 1] != 0 && abs(i - _start) > 3) array_push(_up_spots, [i, j + 1]);
}
_up_spots = array_shuffle(_up_spots);
var _upc = 0, _upwant = irandom_range(3, 6), _upused = [];
for (var i = 0; i < array_length(_up_spots) && _upc < _upwant; i++)
{
    var _uc = _up_spots[i][0], _ur = _up_spots[i][1];
    var _clash = false;
    for (var k = 0; k < array_length(_upused); k++) if (abs(_upused[k][0] - _uc) <= 1 && _upused[k][1] == _ur) _clash = true;
    for (var k = 0; k < array_length(hooks); k++) if (abs(floor(hooks[k][0] / cell) - _uc) <= 1) _clash = true;
    for (var k = 0; k < array_length(tier_gaps); k++) if (abs(tier_gaps[k][0] - _uc) <= 2) _clash = true;
    if (_clash) continue;
    instance_create_depth(_uc * cell + 4, _ur * cell - 21, 0, obj_crate);
    array_push(_upused, [_uc, _ur]);
    _upc += 1;
}
// ...and 1-2 jump pads ABOVE the ground: on top of floating platforms and raised ledges, so you can
// bounce from level to level (only where there are 2 free cells above it)
var _raised = [];
for (var i = 0; i < array_length(_plats); i++) array_push(_raised, [(_plats[i][0] + _plats[i][1]) div 2, _plats[i][2]]);
for (var i = 0; i < array_length(_ledge_lips); i++) array_push(_raised, [_ledge_lips[i][0], _ledge_lips[i][1]]);
_raised = array_shuffle(_raised);
var _rp = 0, _rwant = irandom_range(1, 2);
for (var i = 0; i < array_length(_raised) && _rp < _rwant; i++)
{
    var _rc = _raised[i][0], _rr = _raised[i][1];
    if (_rr < 2 || _g[# _rc, _rr] == 0 || !_pad_ok(_g, _rc, _rr)) continue;
    if (collision_rectangle(_rc * cell, (_rr - 1) * cell, _rc * cell + cell - 1, _rr * cell - 1, obj_crate, false, true) != noone) continue;   // a crate is there
    instance_create_depth(_rc * cell + cell / 2, _rr * cell, 5, obj_jump_pad);
    _rp += 1;
}

// ---------- 11b) Dark Future: lights (scr_kd_light) - every orb lamp glows all round, and 1-2 spotlights
//      hang under the ceiling shining down in neon cyan / pink. Characters in a beam light up on that side. ----------
if (neon)
{
    for (var i = 0; i < array_length(orbs); i++)
    {
        var _lo = instance_create_depth(orbs[i][0], orbs[i][1] - 22, 0, obj_light);
        _lo.light_colour = make_colour_rgb(200, 90, 240); _lo.light_dir = 90; _lo.light_cone = 360;
        _lo.light_range = 110; _lo.light_intensity = 0;          // off until the orb is lit (Step)
        orbs[i][@ 4] = _lo;
        // some lamps are already burning when you arrive (KD_GEN_ORB_LIT %); the rest wait for E.
        // Also lit: ones you lit on an earlier visit to this floor room.
        var _pre_lit = irandom(99) < KD_GEN_ORB_LIT;          // (rolled every time: the seeded room stays the same)
        if (_pre_lit || (is_struct(my_node) && variable_struct_exists(my_node, "orbs_lit") && variable_struct_exists(my_node.orbs_lit, string(i))))
        {
            orbs[i][@ 3] = true;
            orbs[i][@ 5] = 1;
            _lo.light_intensity = 1;
        }
    }
    repeat (irandom_range(1, 2))
    {
        repeat (30)
        {
            var _sx2 = irandom_range(cx0 + 1, cx1 - 1);
            if (_g[# _sx2, cy0] != 0 || cy0 < 1 || _g[# _sx2, cy0 - 1] == 0) continue;     // right under the ceiling
            var _ls = instance_create_depth(_sx2 * cell + cell / 2, cy0 * cell + 4, 0, obj_light);
            _ls.light_colour = choose(make_colour_rgb(90, 220, 240), make_colour_rgb(240, 90, 200));
            _ls.light_dir = 270 + irandom_range(-20, 20); _ls.light_cone = 55;
            _ls.light_range = (floor_row - cy0) * cell + 20; _ls.light_intensity = 1.2;
            spots = array_concat(spots, [[_ls.x, _ls.y, _ls.light_colour]]);
            break;
        }
    }
}

// ---------- 11c) the portal to the NEXT room: as far from the start as possible.
//      In a tall tower it stands on the TOP level - you have to climb up to it. ----------
var _pc = -1;
var _prow = floor_row;
if (shape == "tall" && array_length(tier_floors) > 0) _prow = tier_floors[0];
for (var _try = cx1; _try >= cx0; _try--)
{
    var _cand = (_start < (cx0 + cx1) / 2) ? _try : (cx0 + cx1 - _try);    // search from the far side
    if (_free_col(_g, _cand, _prow, (_prow == floor_row) ? _used : [])) { _pc = _cand; break; }
}
// nothing free there: try again ignoring the crate / hook spots, then ANY open floor in the room (never into a wall)
if (_pc < 0)
{
    for (var _try = cx1; _try >= cx0 && _pc < 0; _try--)
    {
        var _cand = (_start < (cx0 + cx1) / 2) ? _try : (cx0 + cx1 - _try);
        if (_free_col(_g, _cand, _prow, (_prow == floor_row) ? _vault_cols : [])) _pc = _cand;
    }
}
if (_pc < 0)
{
    var _bestd = -1;
    for (var i = cx0; i <= cx1; i++)
    for (var j = cy0 + 2; j < gh; j++)
    {
        if (j >= floor_row - 2 && _in_vault(i, _vault_cols)) continue;            // never inside the vault
        if (_g[# i, j] != 0 && _g[# i, j - 1] == 0 && _g[# i, j - 2] == 0 && abs(i - _start) > _bestd) { _bestd = abs(i - _start); _pc = i; _prow = j; }
    }
}
if (_pc < 0) { _prow = floor_row; _pc = _start; }
// on a floor only the EXIT room has the portal (it opens when every room is cleared)
// (the BOSS ARENA: no portal until TITAN STEEL is down - obj_room_gen Step makes it then; back here later, it's waiting)
if (layout == "arena") { if (is_struct(my_node) && my_node.cleared) instance_create_depth(((cx0 + cx1) div 2) * cell + cell / 2, floor_row * cell, 6, obj_portal); }
else if (!is_struct(my_node) || my_node.kind == "exit") instance_create_depth(_pc * cell + cell / 2, _prow * cell, 6, obj_portal);
if (_prow == floor_row) array_push(_used, _pc);

// ---------- 11c2) the SEALED vault's door + what's inside, the key, and someone to talk to ----------
var _npc_key = false;
if (is_array(vault))
{
    var _door = instance_create_depth(vault[2] * cell, (floor_row - 2) * cell, 4, obj_key_door);
    _door.image_xscale = cell;
    _door.image_yscale = cell * 2;
    _door.tag_y = (floor_row - 3) * cell - 4;                    // the tag points at the roof above the door
    // inside: gear that is at least Rare, standing in the middle, and a crate against the back wall
    var _vg = instance_create_depth((vault[0] + 1) * cell + cell / 2, floor_row * cell - 2, 0, obj_acc_pickup);
    _vg.item = kd_gear_roll_item(1);
    _vg.vsp  = 0;
    var _back = (vault[3] == 0) ? vault[0] : vault[1];
    instance_create_depth(_back * cell + 4, floor_row * cell - 21, 0, obj_crate);
    // the key: half the time it floats up on a level / platform (you climb for it), otherwise an NPC has it
    var _key_done = false;
    if (irandom(1) == 0)
    {
        var _ks = array_shuffle(_up_spots);
        for (var i = 0; i < array_length(_ks) && !_key_done; i++)
        {
            var _kc = _ks[i][0], _kr = _ks[i][1];
            if (_kr >= floor_row - 1) continue;                            // up high, not on the main floor
            if (_in_vault(_kc, _vault_cols) || _in_vault(_kc - 1, _vault_cols) || _in_vault(_kc + 1, _vault_cols)) continue;   // not on the vault roof (no hook leads there)
            if (collision_rectangle(_kc * cell, (_kr - 1) * cell, _kc * cell + cell - 1, _kr * cell - 1, obj_crate, false, true) != noone) continue;
            instance_create_depth(_kc * cell + cell / 2, _kr * cell - 14, 0, obj_key_pickup);
            _key_done = true;
        }
    }
    _npc_key = !_key_done;
}
// the FLOOR KEY (scr_kd_gen): one room on the floor has the key to the treasure room's door - up on a level if it can
if (is_struct(my_node) && my_node.floor_key && !is_struct(my_node.saved))
{
    var _fk_done = false, _fks = array_shuffle(_up_spots);
    for (var i = 0; i < array_length(_fks) && !_fk_done; i++)
    {
        var _kc = _fks[i][0], _kr = _fks[i][1];
        if (_in_vault(_kc, _vault_cols) || abs(_kc - _start) < 3) continue;
        if (collision_rectangle(_kc * cell, (_kr - 1) * cell, _kc * cell + cell - 1, _kr * cell - 1, obj_crate, false, true) != noone) continue;
        instance_create_depth(_kc * cell + cell / 2, _kr * cell - 14, 0, obj_key_pickup);
        _fk_done = true;
    }
    if (!_fk_done) instance_create_depth(((cx0 + cx1) div 2) * cell + cell / 2, floor_row * cell - 14, 0, obj_key_pickup);
}

// someone to talk to: always when they hold the vault key, otherwise sometimes - on the main floor, away from the start
if (_npc_key || irandom(99) < KD_GEN_NPC_CHANCE)
{
    var _cands = [];
    for (var c = cx0; c <= cx1; c++) if (abs(c - _start) > 4 && _free_col(_g, c, floor_row, _used)) array_push(_cands, c);
    if (array_length(_cands) == 0) for (var c = cx0; c <= cx1; c++) if (c != _start && _free_col(_g, c, floor_row, _vault_cols)) array_push(_cands, c);
    if (array_length(_cands) > 0)
    {
        var _nc = _cands[irandom(array_length(_cands) - 1)];
        var _npc = instance_create_depth(_nc * cell + cell / 2, floor_row * cell, 0, obj_room_npc);
        _npc.has_key = _npc_key;
        array_push(_used, _nc);
    }
    else if (_npc_key)                                              // nowhere to stand: the key floats by the start instead
        instance_create_depth(_start * cell + cell / 2 + cell * 2, floor_row * cell - 14, 0, obj_key_pickup);
}

// ---------- 11c3) LUCKY robot pets: some rooms have one asleep on the floor (scr_kd_run: kd_pet_luck_*).
//      E wakes it and it follows you for the rest of the game. Once taken it's gone from this room for good. ----------
var _pet_n = kd_pet_luck_count();
for (var _pi = 0; _pi < _pet_n; _pi++)
{
    var _pk = kd_pet_luck_kind();
    var _cands = [];
    for (var c = cx0 + 1; c < cx1; c++) if (abs(c - _start) > 3 && _free_col(_g, c, floor_row, _used)) array_push(_cands, c);
    var _pc = (array_length(_cands) > 0) ? _cands[irandom(array_length(_cands) - 1)] : -1;
    var _key = "p" + string(_pi);
    var _taken = is_struct(my_node) && variable_struct_exists(my_node, "pets_got") && variable_struct_exists(my_node.pets_got, _key);
    if (_pc < 0 || _taken) continue;
    array_push(_used, _pc);
    var _wp = instance_create_depth(_pc * cell + cell / 2, floor_row * cell - 16, -3, obj_pet);
    _wp.kind    = _pk;
    _wp.wild    = true;
    _wp.home_y  = _wp.y;
    _wp.pet_key = _key;
}

// ---------- 11d) monster spawner: places they can appear (open floor / platform tops, away from the start) ----------
spawn_pts = [];                // [x, y (feet), on_floor]
for (var i = cx0; i <= cx1; i++)
for (var j = cy0 + 1; j < floor_row; j++)
{
    if (_g[# i, j] == 0 && _g[# i, j - 1] == 0 && j + 1 < gh && _g[# i, j + 1] != 0 && abs(i - _start) > 6
        && !(j >= floor_row - 2 && _in_vault(i, _vault_cols)))                       // (never inside the vault)
        array_push(spawn_pts, [i * cell + cell / 2, (j + 1) * cell, true]);
}
// (never NO spawn points in a robot room - then the goal could never be reached: allow spots nearer the start)
if (array_length(spawn_pts) == 0)
    for (var i = cx0; i <= cx1; i++)
    for (var j = cy0 + 1; j < floor_row; j++)
        if (_g[# i, j] == 0 && _g[# i, j - 1] == 0 && j + 1 < gh && _g[# i, j + 1] != 0 && abs(i - _start) > 2)
            array_push(spawn_pts, [i * cell + cell / 2, (j + 1) * cell, true]);
spawn_t = KD_GEN_SPAWN_FIRST;
if (layout == "arena") spawn_pts = [];   // the boss arena: no robot waves, just the boss

// ---------- 11e) the goal: destroy this many robots (walkers + flying robots) and the portal opens ----------
kill_goal = KD_GEN_KILL_BASE + (global.kd_gen_rooms - 1) * 2;
global.kd_gen_kills = 0;              // counted in kd_enemy_die (scr_kd_run)
goal_done = false;

// ---------- 12) the boss only shows up in some rooms (scr_kd_robot: kd_robot_test_step) ----------
// (on a floor it only comes in the BOSS ARENA - the exit room - until it's beaten; the test room without a floor: by chance)
if (layout == "arena") { boss_room = !(is_struct(my_node) && my_node.cleared); kill_goal = 999999; }
else boss_room = !is_struct(my_node) && (irandom(99) < KD_GEN_BOSS_CHANCE);

ds_grid_destroy(_g);

t     = 0;
depth = 85;    // ladders + torches draw in front of the tiles, behind the player

// the TUTORIAL with BYTE the guide bot (scr_kd_tutorial): in the first room, until you've finished or skipped it once
var _first_visit = !is_struct(my_node) || !my_node.visited;
tut_pending = (global.kd_gen_rooms == 1) && !kd_tut_saved() && _first_visit && (!is_struct(my_node) || my_node.kind == "start");
// ---------- 13) the floor: count this visit; a CLEARED room stays cleared (no robots, doors open); the loot you
//      left behind is put back as it was (kd_floor_restore_room, saved when you left: Room End) ----------
if (is_struct(my_node))
{
    if (!my_node.visited) { global.kd_floor.visits += 1; my_node.num = global.kd_floor.visits; }
    my_node.visited = true;
    if (my_node.cleared)
    {
        goal_done = true;
        global.kd_gen_kills = kill_goal;
        with (obj_enemy) instance_destroy(id, false);
        spawn_warn = [];              // (no robots coming either)
    }
    if (is_struct(my_node.saved)) kd_floor_restore_room(my_node.saved);
}
kd_fade_arrive(_first_visit);   // fade in from black; the first time also "ROOM n / N" in the middle of the screen (scr_kd_gen)

// Singleplayer from the title screen: open the character creator first (scr_kd_ui, mode "single")
open_cz = variable_global_exists("kd_single_cz") && global.kd_single_cz;   // opened on the first Step (obj_game exists by then)
global.kd_single_cz = false;
