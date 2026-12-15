/// scr_kd_robot_enemy - the flying ROBOT enemy (obj_enemy, kind = "robot"), from robot_enemy.aseprite
///
/// Built from 6 part sprites (one per Aseprite layer). They all share one origin: the robot's base
/// (canvas 32, 54), so drawing every part at (x, y) puts it back together; the code then moves the parts:
///   spr_robot_e_body     bobs up and down               spr_robot_e_lower   the hull under it (thruster below)
///   spr_robot_e_hand_l   the big back hand (floats)     spr_robot_e_hand_r  the FRONT fist (fires)
///   spr_robot_e_leg_l/r  dangle and swing with its speed
///
/// Behaviour: flies (no gravity) but cannot pass through walls / floors. Hovers above and to the side of
/// the player, switching sides now and then. Attack: the hands glow and it slows down (warning), then
/// it fires a 3-shot burst from its front fist and gets pushed back by each shot.
/// The art faces LEFT; it is mirrored every frame so its face always looks at the player.
///
/// Hooked in from scr_kd_run: kd_enemy_setup / kd_enemy_ai / kd_enemy_move / kd_enemy_die and obj_enemy's Draw.
/// A small MINION (player-sized, KD_RBE_SCALE). KD_RBE_LOBBY_N of them fly around the KD Lobby after the intro
/// (B sends more once they are all down), they show up in dungeon waves from arena 2 on, and 2 spawn in the
/// room generator test room (F9).

#macro KD_RBE_SCALE      0.6     // size: the art is ~50px tall, 0.6 = ~30px = the player's size (a minion, not a boss)
#macro KD_RBE_HP         24      // health (times the dungeon level, like every enemy)
#macro KD_RBE_SPEED      1.1
#macro KD_RBE_CONTACT    8       // damage when it touches you
#macro KD_RBE_SHOT_DMG   7
#macro KD_RBE_SHOT_SPD   2.6
#macro KD_RBE_BURST      3       // shots per attack
#macro KD_RBE_WARN       30      // steps the hands glow before it fires
#macro KD_RBE_HOVER_X    70      // how far to the side of the player it likes to be
#macro KD_RBE_HOVER_Y    44      // how far above the player
#macro KD_RBE_LOBBY_N    4       // how many fly around the KD Lobby (B brings them back once they are all down)
#macro KD_RBE_NEON       make_colour_rgb(170, 240, 60)

/// (runs inside obj_enemy) stats
function kd_robot_e_setup()
{
    hp_max   = KD_RBE_HP;
    spd      = KD_RBE_SPEED;
    contact  = KD_RBE_CONTACT;
    flying   = true;
    grav     = 0;
    neon     = KD_RBE_NEON;
    npc_name = choose("Patch Bot", "Daemon", "Cron Job", "Watchdog");
    atk_t    = 90 + irandom(60);
    rb_burst   = 0;      // shots left in the current burst
    rb_burst_t = 0;      // steps to the next shot of the burst
    rb_fire    = 0;      // the front fist's recoil (pixels it is pulled back)
    rb_side    = choose(-1, 1);
    rb_t       = random(1000);
    rb_lean    = 0;      // tilt (degrees): leans its head toward the player and into its movement
    rb_blink   = irandom_range(60, 200);   // steps to the next blink (eyes shut while it is below 0)
    mask_index   = spr_robot_e_body;      // hits land on the round body...
    image_xscale = KD_RBE_SCALE;          // ...at the robot's size
    image_yscale = KD_RBE_SCALE;
}

/// which way the robot looks: always at the player (+1 = the player is to the right, -1 = to the left)
function kd_robot_e_look()
{
    if (instance_exists(obj_player) && abs(obj_player.x - x) > 1) return sign(obj_player.x - x);
    return facing;
}

/// the x scale sign for the art: the art FACES LEFT (face screen on the left, ear on the right),
/// so it is mirrored when the player is to the right
function kd_robot_e_art() { return -kd_robot_e_look(); }

/// where the shots come from: the FRONT fist (spr_robot_e_hand_r, canvas x 10 = 22 in front of the origin)
function kd_robot_e_muzzle()
{
    var _bob = round(sin(anim_t / 14) * 2 * KD_RBE_SCALE);
    return [x + kd_robot_e_look() * (22 - rb_fire) * KD_RBE_SCALE, y + (-16 * KD_RBE_SCALE) + _bob];
}

/// called from obj_game's Step: KD_RBE_LOBBY_N robots fly around the KD Lobby once the intro is over.
/// When they are all down, B (the same key as the boss test) sends a new group.
function kd_robot_e_lobby_step()
{
    if (!variable_global_exists("kd_lobby_warn") || room != rm_lobby) global.kd_lobby_warn = [];   // spawn warnings (scr_kd_spawnwarn)
    if (room != rm_lobby || kd_intro_active() || !instance_exists(obj_player)) return;
    if (room == rm_lobby) return;   // the KD Lobby (Multiplayer) has no robots
    kd_spawn_warn_step(global.kd_lobby_warn);
    if (!variable_global_exists("kd_rbe_lobby_done")) global.kd_rbe_lobby_done = false;
    var _alive = array_length(global.kd_lobby_warn);
    with (obj_enemy) if (kind == "robot" || kind == "walker") _alive += 1;
    var _again = (_alive == 0) && kd_key_pressed(ord("B")) && !global.ui_block;
    if (global.kd_rbe_lobby_done && !_again) return;
    global.kd_rbe_lobby_done = true;
    var _px = obj_player.x;
    for (var _i = 0; _i < KD_RBE_LOBBY_N; _i++)
    {
        // spread across the room, not right on top of the player, up in the air
        var _x = lerp(80, room_width - 80, (_i + 0.5) / KD_RBE_LOBBY_N) + random_range(-30, 30);
        if (abs(_x - _px) < 90) _x += (_x < _px) ? -90 : 90;
        _x = clamp(_x, 40, room_width - 40);
        var _y = obj_player.y - random_range(70, 130);
        var _ry = max(60, _y);
        array_push(global.kd_lobby_warn, { x : _x, y : _ry, fy : _ry + 40, kind : "robot", t : KD_SPAWN_WARN });   // a warning first
    }
    // + 2 spider walkers on the floor, one each side of the player (they drop onto the ground and walk at you)
    for (var _w = -1; _w <= 1; _w += 2)
    {
        var _wx = clamp(_px + _w * random_range(140, 220), 40, room_width - 40);
        array_push(global.kd_lobby_warn, { x : _wx, y : obj_player.y - 20, fy : obj_player.y, kind : "walker", t : KD_SPAWN_WARN });
    }
    if (_again) kd_toast("More robots incoming!", KD_RBE_NEON);
}

/// (runs inside obj_enemy) one glowing shot from (_x, _y)
function kd_robot_e_shoot(_x, _y, _dir)
{
    var _s = instance_create_depth(_x, _y, -4, obj_enemy_shot);
    _s.dir = _dir;
    _s.spd = KD_RBE_SHOT_SPD;
    _s.dmg = KD_RBE_SHOT_DMG;
    _s.col = neon;
    kd_sfx_p(snd_shoot, 1.25 + random(0.2), 0.05, 0.35);
}

/// (runs inside obj_enemy) fly to a spot beside + above the player, warn, burst-fire
function kd_robot_e_ai(_p, _dx, _fast)
{
    rb_t += 1;
    if (rb_fire > 0) rb_fire = max(0, rb_fire - 0.6);
    kd_robot_e_idle_step(true);
    if (irandom(300) == 0) rb_side = -rb_side;                       // swap sides now and then
    var _tx = _p.x + rb_side * KD_RBE_HOVER_X;
    var _ty = _p.y - KD_RBE_HOVER_Y + sin(rb_t / 30) * 8;
    var _d    = point_direction(x, y, _tx, _ty);
    var _dist = point_distance(x, y, _tx, _ty);
    var _sp   = (_dist > 6) ? spd * _fast * min(1, _dist / 40) : 0;
    var _warn = (atk_t < KD_RBE_WARN && rb_burst == 0);
    if (_warn || rb_burst > 0) _sp *= 0.2;                           // slows down to aim
    hsp = lerp(hsp, lengthdir_x(_sp, _d), 0.06);
    vsp = lerp(vsp, lengthdir_y(_sp, _d), 0.06);
    if (!_warn && rb_burst == 0) kd_fly_unstick(_sp);                   // a block between it and its spot by you: fly round it

    // attack: start a burst once the warning is over (only when the player is in range)
    if (atk_t <= 0 && rb_burst == 0 && point_distance(x, y, _p.x, _p.y) < 280)
    {
        rb_burst   = KD_RBE_BURST;
        rb_burst_t = 0;
    }
    if (rb_burst > 0)
    {
        rb_burst_t -= 1;
        if (rb_burst_t <= 0)
        {
            var _m   = kd_robot_e_muzzle();
            var _dir = point_direction(_m[0], _m[1], _p.x, _p.y - 13) + random_range(-4, 4);
            kd_robot_e_shoot(_m[0], _m[1], _dir);
            hsp -= lengthdir_x(0.7, _dir);                             // each shot pushes it back
            vsp -= lengthdir_y(0.7, _dir);
            rb_fire = 5;
            rb_burst  -= 1;
            rb_burst_t = 9;
            if (rb_burst == 0) atk_t = 110 + irandom(50);
        }
    }
}

/// (runs inside obj_enemy) flying, but walls / floors / ceilings stop it
function kd_robot_e_move()
{
    blocked = false;
    if (place_meeting(x, y, obj_solid)) { x += hsp; y += min(vsp, 0) - 0.6; return; }   // spawned inside a block: drift up out of it
    if (hsp != 0)
    {
        if (place_meeting(x + hsp, y, obj_solid))
        {
            var _g = 0;
            while (!place_meeting(x + sign(hsp), y, obj_solid) && _g < 8) { x += sign(hsp); _g += 1; }
            hsp = 0;
            blocked = true;
        }
        else x += hsp;
    }
    if (vsp != 0)
    {
        if (place_meeting(x, y + vsp, obj_solid))
        {
            var _g2 = 0;
            while (!place_meeting(x, y + sign(vsp), obj_solid) && _g2 < 8) { y += sign(vsp); _g2 += 1; }
            vsp = 0;
        }
        else y += vsp;
    }
    if (blocked) vsp -= 0.3;                                          // bumped a wall: rise over it
    x = clamp(x, 16, room_width - 16);
    y = clamp(y, 48, room_height - 4);
    on_ground = false;
}

/// (runs inside obj_enemy, every step) the idle life: blinking, leaning toward the player, booster sparks.
/// _awake = false while it is frozen / stunned (no blinking, no sparks, it just tilts back upright)
function kd_robot_e_idle_step(_awake)
{
    // lean: the top of the robot tips toward the player (it "looks" at you), more while aiming,
    // plus into its own movement. Positive draw angles turn anticlockwise, so toward the right = negative.
    var _aim  = (rb_burst > 0 || atk_t < KD_RBE_WARN) ? 9 : 5;
    var _want = _awake ? clamp(-kd_robot_e_look() * _aim - hsp * 6, -16, 16) : 0;
    rb_lean = lerp(rb_lean, _want, 0.12);
    if (!_awake) return;

    // blink every few seconds (now and then a double blink)
    rb_blink -= 1;
    if (rb_blink < -6) rb_blink = (irandom(4) == 0) ? 10 : irandom_range(110, 260);

    // green sparks falling from the leg boosters
    if (anim_t mod 4 == 0)
    {
        var _ft = kd_robot_e_feet();
        for (var _i = 0; _i < 2; _i++)
        {
            var _sp = instance_create_depth(_ft[_i * 2] + random_range(-1, 1), _ft[_i * 2 + 1] + 3, depth + 1, obj_trail);
            _sp.image_xscale = choose(-0.45, 0.45);
            _sp.image_yscale = 0.45;
            _sp.col  = choose(neon, make_colour_rgb(210, 255, 120), make_colour_rgb(110, 200, 40));
            _sp.glow = true;
        }
    }
}

/// rotate an offset (_ox, _oy) by _ang degrees (draw-angle direction)
function kd_robot_e_rot(_ox, _oy, _ang)
{
    var _d = point_distance(0, 0, _ox, _oy);
    var _a = point_direction(0, 0, _ox, _oy) + _ang;
    return [lengthdir_x(_d, _a), lengthdir_y(_d, _a)];
}

/// the leg swing angle (degrees, before the lean): legs trail behind its movement and sway when idle
function kd_robot_e_leg_ang(_which)
{
    var _sw = clamp(-hsp * 10, -20, 20) + sin(anim_t / 10 + _which * 1.5) * 5;
    return _sw;                                                       // a draw angle turns the same way, mirrored or not
}

/// world positions of the two booster nozzles (the soles of the legs): [left x, left y, right x, right y]
function kd_robot_e_feet()
{
    var _S   = KD_RBE_SCALE;
    var _bob = round(sin(anim_t / 14) * 2 * _S);
    // soles in the art, relative to the origin (canvas 32, 54): leg_l (40, 53), leg_r (25, 51)
    var _l = kd_robot_e_rot(kd_robot_e_art() * 8 * _S,  -1 * _S, rb_lean + kd_robot_e_leg_ang(1));
    var _r = kd_robot_e_rot(kd_robot_e_art() * -7 * _S, -3 * _S, rb_lean + kd_robot_e_leg_ang(0));
    return [x + _l[0], y + _bob + _l[1], x + _r[0], y + _bob + _r[1]];
}

/// one booster flame: a green teardrop pointing away from the leg, flickering, longer when it climbs
function kd_robot_e_flame(_x, _y, _ang, _len, _w)
{
    var _dir = 270 + _ang;                                             // straight down from the sole, turned with the leg
    gpu_set_blendmode(bm_add);
    draw_circle_colour(_x, _y + 2, _w * 2.4, merge_colour(c_black, neon, 0.5), c_black, false);   // glow
    gpu_set_blendmode(bm_normal);
    var _n = max(3, round(_len));
    for (var _k = _n; _k >= 0; _k--)                                   // outer flame: lime, narrowing to the tip
    {
        var _f  = _k / _n;
        var _px = _x + lengthdir_x(_len * _f, _dir), _py = _y + lengthdir_y(_len * _f, _dir);
        draw_set_colour(merge_colour(make_colour_rgb(200, 255, 90), neon, _f));
        draw_circle(_px, _py, max(0.5, _w * (1 - _f * 0.85)), false);
    }
    for (var _k = 0; _k <= _n * 0.55; _k++)                            // hot core near the sole
    {
        var _f2 = _k / _n;
        draw_set_colour(merge_colour(c_white, make_colour_rgb(230, 255, 160), _f2 * 1.6));
        draw_circle(_x + lengthdir_x(_len * _f2, _dir), _y + lengthdir_y(_len * _f2, _dir), max(0.5, _w * 0.5 * (1 - _f2 * 1.4)), false);
    }
}

/// (obj_enemy Draw) the robot, put together from its parts (all scaled by KD_RBE_SCALE)
function kd_robot_e_draw()
{
    var _S    = KD_RBE_SCALE;
    var _f    = kd_robot_e_art();                                      // mirrored so the face always points at the player
    var _t    = anim_t;
    var _ax   = round(x), _ay = round(y);
    var _bob  = round(sin(_t / 14) * 2 * _S);
    var _lean = rb_lean;
    var _warn = (rb_burst == 0) ? clamp(1 - atk_t / KD_RBE_WARN, 0, 1) : 0;
    if (rb_burst == 0 && instance_exists(obj_player) && point_distance(x, y, obj_player.x, obj_player.y) >= 280) _warn = 0;

    // ground shadow: the floor under it, smaller + fainter the higher it flies
    var _gy = -1;
    for (var _k = 0; _k < 160; _k += 2) if (position_meeting(_ax, _ay + _k, obj_solid)) { _gy = _ay + _k; break; }
    if (_gy >= 0)
    {
        var _h  = _gy - _ay;
        var _sw = 11 * (1 - _h / 260);
        draw_set_alpha(0.32 * (1 - _h / 170));
        draw_set_colour(make_colour_rgb(60, 110, 30));
        draw_ellipse(_ax - _sw, _gy - 2, _ax + _sw, _gy + 1, false);
        draw_set_alpha(1);
    }

    // idle: breathing (a slow squash + stretch), hands drifting out of time with the body, blinking
    var _br  = 1 + 0.035 * sin(_t / 14 + 0.8);
    var _xs  = _f * _S / _br, _ys = _S * _br;
    var _eye = (rb_blink < 0) ? 1 : 0;
    var _hlx = 0,                         _hly = _bob + round(sin(_t / 12) * 2 * _S);          // big back hand: just floats
    var _hrx = _f * round(rb_fire * _S),  _hry = _bob + round(sin(_t / 12 + 1.7) * 2 * _S);    // front fist: recoils when it fires

    // the two leg boosters (behind the legs)
    var _ft  = kd_robot_e_feet();
    var _len = (5 + random(2) + clamp(-vsp * 4, 0, 6) - clamp(vsp * 3, 0, 3)) * _S * 1.6;
    kd_robot_e_flame(_ft[0], _ft[1], _lean + kd_robot_e_leg_ang(1), _len,        2.6 * _S * 1.6);
    kd_robot_e_flame(_ft[2], _ft[3], _lean + kd_robot_e_leg_ang(0), _len * 0.9,  2.4 * _S * 1.6);

    var _passes = (hit_flash > 0) ? 2 : 1;
    for (var _pass = 0; _pass < _passes; _pass++)
    {
        var _a = 1;
        if (_pass == 1) { gpu_set_fog(true, c_white, 0, 1); _a = 0.75; }   // white flash when hit
        draw_sprite_ext(spr_robot_e_leg_r, 0, _ax, _ay + _bob, _f * _S, _S, _lean + kd_robot_e_leg_ang(0), c_white, _a);
        draw_sprite_ext(spr_robot_e_leg_l, 0, _ax, _ay + _bob, _f * _S, _S, _lean + kd_robot_e_leg_ang(1), c_white, _a);
        draw_sprite_ext(spr_robot_e_lower, 0, _ax, _ay + _bob, _xs, _ys, _lean, c_white, _a);
        draw_sprite_ext(spr_robot_e_body,  _eye, _ax, _ay + _bob, _xs, _ys, _lean, c_white, _a);
        draw_sprite_ext(spr_robot_e_hand_l, 0, _ax + _hlx, _ay + _hly, _f * _S, _S, _lean, c_white, _a);
        draw_sprite_ext(spr_robot_e_hand_r, 0, _ax + _hrx, _ay + _hry, _f * _S, _S, _lean, c_white, _a);
        if (_pass == 1) gpu_set_fog(false, c_white, 0, 0);
    }

    // warning: the hands glow brighter and brighter, and a charge ball grows on the blaster
    if (_warn > 0 || rb_burst > 0)
    {
        var _kk = (rb_burst > 0) ? 1 : _warn;
        gpu_set_fog(true, neon, 0, 1);
        gpu_set_blendmode(bm_add);
        draw_sprite_ext(spr_robot_e_hand_l, 0, _ax + _hlx, _ay + _hly, _f * _S, _S, _lean, c_white, 0.3 * _kk);
        draw_sprite_ext(spr_robot_e_hand_r, 0, _ax + _hrx, _ay + _hry, _f * _S, _S, _lean, c_white, 0.6 * _kk);   // the firing fist glows most
        gpu_set_fog(false, c_white, 0, 0);
        var _m = kd_robot_e_muzzle();
        draw_circle_colour(_m[0], _m[1], (3 + 7 * _kk) * _S + random(1), merge_colour(c_black, neon, 0.8), c_black, false);
        gpu_set_blendmode(bm_normal);
        draw_set_colour(c_white);
        draw_circle(_m[0], _m[1], (1 + 1.5 * _kk) * _S, false);
    }

    // simple health bar floating above the head
    kd_enemy_hpbar(_ax, _ay + _bob - round(54 * _S) - 4);              // just above the antenna
}

/// (inside an enemy, Draw) the robots' small health bar floating over the head: centred on _cx, its top at _y
/// (the robots have this instead of a name plate - obj_game Draw GUI)
function kd_enemy_hpbar(_cx, _y)
{
    var _bw = 16;
    var _bx = round(_cx - _bw / 2), _byy = round(_y);
    var _hf = clamp(hp / max(1, hp_max), 0, 1);
    draw_set_colour(make_colour_rgb(16, 18, 24));
    draw_rectangle(_bx - 1, _byy - 1, _bx + _bw, _byy + 2, false);
    draw_set_colour(make_colour_rgb(60, 24, 28));
    draw_rectangle(_bx, _byy, _bx + _bw - 1, _byy + 1, false);
    if (_hf > 0)
    {
        draw_set_colour(merge_colour(make_colour_rgb(255, 80, 70), neon, _hf));
        draw_rectangle(_bx, _byy, _bx + max(0, round(_bw * _hf) - 1), _byy + 1, false);
    }
    draw_set_colour(c_white);
}