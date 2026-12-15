/// KD LOBBY FOOTBALL (obj_kd_ball)
/// Run into it to kick it (faster = harder, jumping into it = a header). It bounces off floors, walls and
/// ceilings, rolls with friction and spins as it rolls; it squashes when it hits something and stretches as it
/// flies (drawn through a small surface so the squash stays upright while the ball spins).
/// Online: whoever kicked it last tells everyone where it is ({t:"bl"}), so all players see the same ball.

#macro KD_BALL_X 470
#macro KD_BALL_Y 280
#macro KD_BALL_R 9.5          // radius in room pixels
#macro KD_BALL_S 0.6          // sprite scale (32 px picture -> ~19 px ball)

function kd_ball_init()
{
    vx = 0; vy = 0;
    ang = 0;                   // spin (degrees)
    sq = 0; sq_v = 0;          // squash: + = wider / flatter, - = narrower / taller (a spring)
    ground = false;
    kick_cd = 0;
    owner_me = false;          // I kicked it last: I tell the others where it is
    sync_t = 0;
    if (instance_exists(obj_player)) depth = obj_player.depth + 1;
}

/// is there something solid in the ball's box at (_x, _y)? one-way floors only stop it falling onto them from above
function kd_ball_hit(_x, _y, _down, _prev_bottom)
{
    static _l = ds_list_create();
    ds_list_clear(_l);
    var _r = KD_BALL_R - 0.5;
    var _n = collision_rectangle_list(_x - _r, _y - _r, _x + _r, _y + _r, obj_solid, false, true, _l, false);
    for (var i = 0; i < _n; i++)
    {
        var _o = _l[| i];
        if (_o.object_index == obj_oneway || object_is_ancestor(_o.object_index, obj_oneway))
        {
            if (_down && _prev_bottom <= _o.bbox_top + 1) return true;
        }
        else return true;
    }
    return false;
}

function kd_ball_send()
{
    if (kd_net_wanted()) kd_net_send({ t : "bl", r : kd_net_room(), x : round(x * 10) / 10, y : round(y * 10) / 10, vx : round(vx * 100) / 100, vy : round(vy * 100) / 100 });
}

/// a "bl" message from another player
function kd_ball_net(_m)
{
    with (obj_kd_ball)
    {
        var _nx = real(_m[$ "x"] ?? x), _ny = real(_m[$ "y"] ?? y);
        var _kick = (abs(real(_m[$ "vx"] ?? 0) - vx) + abs(real(_m[$ "vy"] ?? 0) - vy)) > 1.5;
        x = _nx; y = _ny;
        vx = real(_m[$ "vx"] ?? 0); vy = real(_m[$ "vy"] ?? 0);
        owner_me = false;
        if (_kick) { sq_v -= 0.22; kd_sfx(snd_hit, 0.1, 0.35); }
    }
}

function kd_ball_step()
{
    if (kick_cd > 0) kick_cd -= 1;

    // ---- kicks: my player running / jumping into it
    var _p = instance_find(obj_player, 0);
    if (_p != noone && kick_cd == 0)
    {
        var _top = _p.bbox_top, _bot = _p.bbox_bottom, _l = _p.bbox_left, _rr = _p.bbox_right;
        if (x + KD_BALL_R > _l - 2 && x - KD_BALL_R < _rr + 2 && y + KD_BALL_R > _top && y - KD_BALL_R < _bot)
        {
            var _dir = sign(x - _p.x); if (_dir == 0) _dir = _p.facing;
            var _pw  = abs(_p.hsp);
            var _hd  = (_p.vsp < -1 && y < _top + 10);                 // jumping up into it: a header
            vx = _dir * (1.6 + _pw * 1.3) + _p.hsp * 0.35;
            vy = _hd ? min(-4.5, _p.vsp * 1.2) : -(1.8 + _pw * 0.55);
            if (_p.vsp > 1 && y > _bot - 4) { vy = -2; vx = _dir * 2.5; }  // landed on it: it squirts out
            kick_cd = 10;
            sq_v -= 0.18 + _pw * 0.03;
            owner_me = true;
            kd_sfx(snd_hit, 0.1, 0.45);
            kd_ball_send();
        }
    }

    // ---- shots: my bullets knock it along (each bullet once; it stops ordinary bullets, piercing ones go through)
    if (!variable_instance_exists(id, "shot_ids")) shot_ids = [];
    var _ball = id, _hitb = false;
    with (obj_bullet)
    {
        if (remote || kind == "flame" || array_contains(_ball.shot_ids, id)) continue;
        if (point_distance(x, y, _ball.x, _ball.y) > KD_BALL_R + 3 + speed * 0.5) continue;
        array_push(_ball.shot_ids, id);
        var _pw = clamp(1.5 + knock * 0.4 + speed * 0.25, 2, 7);
        _ball.vx = _ball.vx * 0.3 + lengthdir_x(_pw, direction);
        _ball.vy = min(_ball.vy * 0.3 + lengthdir_y(_pw, direction) - 1.5, -1);
        _hitb = true;
        if (pierce <= 0 && !boomerang && kind == "bullet") instance_destroy();
    }
    if (array_length(shot_ids) > 40) array_delete(shot_ids, 0, 20);
    // ---- my melee swing (swords / axes) whacks it
    if (kick_cd == 0) with (obj_gun)
    {
        if (!equipped || !visible || swing_t <= 0 || !is_struct(weapon) || weapon.type != "melee" || !instance_exists(owner) || owner.object_index != obj_player) continue;
        var _cx = owner.x, _cy = owner.y - 13;
        if (point_distance(_cx, _cy, _ball.x, _ball.y) > weapon.reach + KD_BALL_R + 4) continue;
        if (abs(angle_difference(point_direction(_cx, _cy, _ball.x, _ball.y), aim_dir)) > weapon.arc + 25) continue;
        var _pw2 = 3 + weapon.knock * 0.45;
        _ball.vx = lengthdir_x(_pw2, aim_dir);
        _ball.vy = min(-2.5, lengthdir_y(_pw2, aim_dir) - 1.5);
        _ball.kick_cd = 12;
        _hitb = true;
    }
    if (_hitb)
    {
        sq_v -= 0.25;
        owner_me = true;
        kd_sfx(snd_hit, 0.1, 0.45);
        kd_ball_send();
    }

    // ---- move (in small steps so it never goes through thin floors)
    vy = min(vy + 0.26, 9);
    var _steps = max(1, ceil(max(abs(vx), abs(vy)) / 3));
    var _sx = vx / _steps, _sy = vy / _steps;
    for (var k = 0; k < _steps; k++)
    {
        if (kd_ball_hit(x + _sx, y, false, 0))
        {
            var _iv = abs(vx);
            vx = -vx * 0.72; _sx = -_sx * 0.72;
            sq_v -= min(0.45, _iv * 0.07);                               // hits a wall: narrower, taller
            if (_iv > 1.5) kd_sfx(snd_land, 0.12, min(0.6, _iv * 0.1));
        }
        else x += _sx;
        if (kd_ball_hit(x, y + _sy, _sy > 0, y + KD_BALL_R))
        {
            if (_sy > 0)
            {
                if (vy > 1.3)
                {
                    sq_v += min(0.55, vy * 0.075);                       // lands: flatter, wider
                    if (vy > 2) kd_sfx(snd_land, 0.12, min(0.7, vy * 0.09));
                    vy = -vy * 0.68;
                    vx *= 0.93;
                }
                else vy = 0;
            }
            else { vy = -vy * 0.45; sq_v -= 0.15; }
            _sy = 0;
        }
        else y += _sy;
    }
    ground = kd_ball_hit(x, y + 1, true, y + KD_BALL_R);
    if (ground && vy >= 0) { vx *= 0.975; if (abs(vx) < 0.04) vx = 0; }
    else vx *= 0.997;

    // spin: rolls exactly as far as it moves
    ang -= vx / KD_BALL_R * 57.2958;

    // squash spring (wobbles back to round)
    sq_v += -sq * 0.28;
    sq_v *= 0.74;
    sq   += sq_v;
    sq = clamp(sq, -0.45, 0.5);

    // stuck in a wall / fell out of the room: put it back
    if (kd_ball_hit(x, y, false, 0)) y -= 2;
    if (y > room_height + 64 || x < -64 || x > room_width + 64) { x = KD_BALL_X; y = KD_BALL_Y; vx = 0; vy = 0; }

    // online: whoever kicked it last keeps everyone in step
    sync_t += 1;
    if (owner_me && ((abs(vx) + abs(vy) > 0.2 && sync_t mod 10 == 0) || sync_t mod 120 == 0)) kd_ball_send();
}

function kd_ball_draw()
{
    // shadow on the floor below
    var _fy = -1;
    for (var _d = 0; _d < 96; _d += 3) if (kd_ball_hit(x, y + _d, true, y + KD_BALL_R)) { _fy = y + _d + KD_BALL_R - 1; break; }
    if (_fy >= 0)
    {
        var _h = _fy - (y + KD_BALL_R);
        var _sw = KD_BALL_R * (1.1 - min(0.6, _h / 80)) * (1 + max(0, sq) * 0.6);
        draw_set_colour(c_black);
        draw_set_alpha(0.35 * (1 - min(0.8, _h / 90)));
        draw_ellipse(x - _sw, _fy - 2, x + _sw, _fy + 1, false);
        draw_set_alpha(1);
        draw_set_colour(c_white);
    }

    // the spinning ball goes on a little surface, then that is squashed / stretched upright
    if (!variable_global_exists("kd_ball_surf") || !surface_exists(global.kd_ball_surf)) global.kd_ball_surf = surface_create(48, 48);
    surface_set_target(global.kd_ball_surf);
    draw_clear_alpha(c_black, 0);
    draw_sprite_ext(spr_kd_ball, 0, 24, 24, 1, 1, ang, c_white, 1);
    surface_reset_target();

    var _air = ground ? 0 : clamp(abs(vy) * 0.03 - abs(vx) * 0.008, -0.1, 0.22);   // flying fast: stretched along the fall
    var _xs  = KD_BALL_S * (1 + sq - _air * 0.6);
    var _ys  = KD_BALL_S * (1 - sq + _air);
    var _oy  = (ground || sq > 0) ? KD_BALL_R * (1 - _ys / KD_BALL_S) : 0;           // squashing on the floor: keep the bottom on it
    draw_surface_ext(global.kd_ball_surf, x - 24 * _xs, y + _oy - 24 * _ys, _xs, _ys, 0, c_white, 1);
}
