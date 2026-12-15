/// obj_duel_tower - Create: the DUEL TOWER (rm_duel_tower). Both duel players start at the bottom; climb the
/// floors (ladders at both sides, a launch pad in the middle) while fighting; whoever grabs the FLAG on top wins.
/// Knocked out = dropped 2 floors back down (scr_kd_world -> kd_tower_knock).
/// The layout uses a fixed seed, so both players get exactly the same tower.
cell = 32;
gw = room_width div cell;           // 20
gh = room_height div cell;          // 60
#macro KD_TOWER_FLOOR0 58           // row of the ground floor
#macro KD_TOWER_STEP   6            // rows between floors
#macro KD_TOWER_TIERS  8            // floors above the ground (the flag is on the top one)
random_set_seed(4242);

var _g = ds_grid_create(gw, gh);
ds_grid_clear(_g, 0);
for (var j = 0; j < gh; j++) { _g[# 0, j] = 1; _g[# gw - 1, j] = 1; }      // side walls
for (var i = 0; i < gw; i++) { _g[# i, 0] = 1; _g[# i, KD_TOWER_FLOOR0] = 1; _g[# i, KD_TOWER_FLOOR0 + 1] = 1; }
ladders = [];                       // [x, top, bottom]
stairs  = [];                       // [x, y, width] one-way stepping platforms (platform jumps)
for (var k = 1; k <= KD_TOWER_TIERS; k++)
{
    var _r = KD_TOWER_FLOOR0 - k * KD_TOWER_STEP;
    for (var i = 1; i < gw - 1; i++) _g[# i, _r] = 2;                  // the floor: one-way (jump / climb up through it)
    _g[# 1, _r] = 1; _g[# 2, _r] = 1; _g[# gw - 3, _r] = 1; _g[# gw - 2, _r] = 1;   // solid corners: the crates stand there, and their loot can't fall through
    // ladders up to this floor, one each side (the safe way up - fair for both players)
    var _top = _r * cell - 10, _bot = (_r + KD_TOWER_STEP) * cell;
    array_push(ladders, [3 * cell + cell / 2, _top, _bot], [(gw - 4) * cell + cell / 2, _top, _bot]);
    // PLATFORM JUMPS up the middle: short one-way steps, each 24 px higher (a jump is ~26 px), zig-zagging
    var _fy = (_r + KD_TOWER_STEP) * cell;                             // the floor below
    var _dir = (k mod 2 == 0) ? 1 : -1;
    var _sx = (_dir == 1) ? 5 * cell : 13 * cell;
    for (var s2 = 1; s2 < 8; s2++)
    {
        var _px = _sx + _dir * ((s2 <= 4) ? (s2 - 1) : (7 - s2)) * 40 + irandom_range(-4, 4);
        array_push(stairs, [_px, _fy - s2 * 24, 56 + irandom(1) * 8]);
    }
}
// the stepping platforms: real one-way platforms (they draw themselves)
for (var i = 0; i < array_length(stairs); i++)
{
    var _st = stairs[i];
    var _o = instance_create_depth(_st[0], _st[1], 1, obj_oneway);
    _o.image_xscale = _st[2]; _o.image_yscale = 8;
}
// green JUMP PADS on the floors (a quick boost up to the next floor), between the stairs and the ladders
for (var k = 0; k < KD_TOWER_TIERS; k++)
{
    var _fy2 = (KD_TOWER_FLOOR0 - k * KD_TOWER_STEP) * cell;
    var _pc = (k mod 2 == 0) ? 15 : 4;                                 // the side the stairs don't start on
    var _jp = instance_create_depth(_pc * cell + cell / 2, _fy2, 5, obj_jump_pad);
    _jp.bounce_power = sqrt(2 * 0.25 * (KD_TOWER_STEP * cell + 40));
}
// GRAPPLE HOOK points (obj_grapple_point) hanging between the floors: swing / pull yourself up
for (var k = 0; k < KD_TOWER_TIERS; k++)
{
    var _hy = (KD_TOWER_FLOOR0 - k * KD_TOWER_STEP) * cell - 120;
    instance_create_depth(7 * cell + cell / 2, _hy + ((k mod 2) ? 16 : 0), 5, obj_grapple_point);
    instance_create_depth(12 * cell + cell / 2, _hy + ((k mod 2) ? 0 : 16), 5, obj_grapple_point);
}
// ladder zones
for (var i = 0; i < array_length(ladders); i++)
{
    var _l = ladders[i];
    var _z = instance_create_depth(_l[0] - 6, _l[1], 5, obj_ladder);
    _z.image_xscale = 12; _z.image_yscale = _l[2] - _l[1];
}
// CRATES in the corners of every floor (break them: weapons, items - like the single-player rooms)
for (var k = 0; k < KD_TOWER_TIERS; k++)
{
    var _cy = (KD_TOWER_FLOOR0 - k * KD_TOWER_STEP) * cell;
    var _cols = [1, 2, gw - 3, gw - 2];
    for (var c = 0; c < 4; c++)
    {
        if (irandom(2) == 0 && k > 0) continue;
        var _h = 1 + irandom(1);
        for (var s3 = 0; s3 < _h; s3++) instance_create_depth(_cols[c] * cell + 4, _cy - 21 - s3 * 26, 0, obj_crate);
    }
}
// robot spawn points: the middle of every floor (robots come in waves near you - Step)
spawn_pts = [];
for (var k = 0; k <= KD_TOWER_TIERS; k++)
    for (var c = 6; c <= 13; c += 7)
        array_push(spawn_pts, [c * cell + cell / 2, (KD_TOWER_FLOOR0 - k * KD_TOWER_STEP) * cell]);
spawn_warn = [];
nid_next = 0;
global.kd_tower_dead = {};
global.kd_tower_rb = undefined;
spawn_t = 240;

// the KL CITY at night behind the tower (like the single-player rooms): sky fill, the city far back, rooftops near
bg_layers = [];
var _lfill = layer_create(100, "TowerSkyFill");
layer_background_blend(layer_background_create(_lfill, -1), make_colour_rgb(51, 28, 98));
var _lsky = layer_create(99, "TowerSky");
var _cbg = layer_background_create(_lsky, spr_bg_kl_city);
var _cs = clamp(room_height / sprite_get_height(spr_bg_kl_city), 0.5, 1);
layer_background_xscale(_cbg, _cs); layer_background_yscale(_cbg, _cs);
layer_background_htiled(_cbg, true);
layer_background_blend(_cbg, make_colour_rgb(190, 180, 210));
array_push(bg_layers, [_lsky, room_height - sprite_get_height(spr_bg_kl_city) * _cs, 0.75, 0.6]);
var _lnear = layer_create(97, "TowerSkyNear");
layer_background_htiled(layer_background_create(_lnear, spr_bg_kl_near), true);
array_push(bg_layers, [_lnear, room_height - sprite_get_height(spr_bg_kl_near), 0.35, 0.25]);

// tiles (ts_df): back wall + autotiled solid blocks
tileset = ts_df;
var _T_TOP_L = [1, 16, 21], _T_TOP = [2, 4, 16, 17, 26, 21, 22, 25], _T_TOP_R = [3, 18, 22], _T_FILL = [5];
var _T_WALL_L = [8, 19, 25, 27], _T_WALL_R = [9, 20, 25, 28], _T_BOT_L = [10, 16, 29], _T_BOT = [11, 7, 17, 23, 30], _T_BOT_R = [12, 18, 31];
var _lb = layer_create(95, "TowerBack"), _lf = layer_create(90, "TowerFront");
tm_back  = layer_tilemap_create(_lb, 0, 0, tileset, gw, gh);
tm_front = layer_tilemap_create(_lf, 0, 0, tileset, gw, gh);
var _back = [16, 16, 16, 17, 17, 18];
for (var j = 1; j < KD_TOWER_FLOOR0; j++) { tilemap_set(tm_back, _back[irandom(array_length(_back) - 1)], 1, j); tilemap_set(tm_back, _back[irandom(array_length(_back) - 1)], gw - 2, j); }   // pillars up the sides
for (var k = 0; k <= KD_TOWER_TIERS; k++) for (var i = 1; i < gw - 1; i++) tilemap_set(tm_back, 21, i, KD_TOWER_FLOOR0 - k * KD_TOWER_STEP - 1);     // trim under every floor
var _sol = function(_gr, _x, _y) { if (_x < 0 || _y < 0 || _x >= ds_grid_width(_gr) || _y >= ds_grid_height(_gr)) return true; return _gr[# _x, _y] == 1; };
for (var i = 0; i < gw; i++)
for (var j = 0; j < gh; j++)
{
    if (_g[# i, j] != 1) continue;
    var _up = _sol(_g, i, j - 1), _dn = _sol(_g, i, j + 1), _lt = _sol(_g, i - 1, j), _rt = _sol(_g, i + 1, j);
    var _list;
    if (!_up)      _list = (!_lt) ? _T_TOP_L : ((!_rt) ? _T_TOP_R : _T_TOP);
    else if (!_dn) _list = (!_lt) ? _T_BOT_L : ((!_rt) ? _T_BOT_R : _T_BOT);
    else if (!_lt) _list = _T_WALL_L;
    else if (!_rt) _list = _T_WALL_R;
    else           _list = _T_FILL;
    tilemap_set(tm_front, _list[irandom(array_length(_list) - 1)], i, j);
}
// collisions: a stretched obj_solid / obj_oneway per run of cells in a row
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
        _s.image_yscale = (_v == 2) ? 8 : cell;
    }
}
// hanging VINES under the floors + pink GRASS tufts on them (like the single-player rooms - scr_kd_vines)
vines = kd_vines_generate(_g, cell, 1, gw - 2, 1, KD_TOWER_FLOOR0 - 3, 18);
grass = [];
for (var i = 1; i < gw - 1; i++)
for (var j = 1; j <= KD_TOWER_FLOOR0; j++)
    if (_g[# i, j] == 0 && _g[# i, j + 1] != 0 && i != 3 && i != gw - 4 && irandom(2) == 0)
        array_push(grass, [i * cell + irandom_range(6, 26), (j + 1) * cell, irandom(sprite_get_number(spr_df_grass) - 1), choose(-1, 1), 0, 0, random(100)]);
ds_grid_destroy(_g);
randomise();

// the flag on the top floor
flag_x = 10 * cell;
flag_y = (KD_TOWER_FLOOR0 - KD_TOWER_TIERS * KD_TOWER_STEP) * cell;
done = false;
t = 0;
// start: the two players at opposite sides of the ground floor
with (obj_player) { x = kd_tower_side_x(); y = KD_TOWER_FLOOR0 * 32 - 1; vsp = 0; hp = hp_max; }
// everyone starts with just the starter weapon (crates give more); your own weapons come back when you leave
if (!variable_global_exists("kd_tower_bag") || !is_array(global.kd_tower_bag))
{
    global.kd_tower_bag = [global.kd_owned, global.kd_weapon];
    global.kd_owned = [];
    var _st0 = kd_weapon_starters();
    with (obj_player) kd_equip(id, _st0[0]);
    global.kd_weapon_out = true;
}
