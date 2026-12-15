/// AXE EFFECTS: pixel particles round each axe's blade, while you hold it and (much more) while you swing it.
///   Ember Cleaver  - flames licking up off the blade (white-hot -> yellow -> orange -> red -> smoke), flying embers,
///                    a flickering heat glow, and a crackling fire sound while you hold it
///   Frostbite      - snowflakes drifting down, twinkling ice sparkles, ice shards + frost mist when you swing
///   Thunderclap    - little lightning arcs jumping across the blade, blue sparks zipping off
///   Bloodletter    - blood drops gathering and dripping off the edge, flung droplets when you swing
///   Executioner    - dark smoke curling off the steel, a bright glint running along the edge
///   Woodsplitter   - wood chips and sawdust flying off when you swing
///   Golden Tomahawk- golden twinkles
/// Everyone's axes (yours and other players') put particles in one list, drawn once a frame on top (obj_game Draw End).
/// Each swing also has its own sound (snd_axe_*, made by tools: synthesised).

#macro KD_AXP_MAX 500

function kd_axefx_init()
{
    if (!variable_global_exists("kd_axp")) { global.kd_axp = []; global.kd_fire_seen = false; global.kd_fire_snd = -1; }
}

/// one particle. _k: 0 fire, 1 smoke, 2 ember, 3 snow, 4 twinkle, 5 shard, 6 mist, 7 bolt, 8 spark, 9 drop, 10 chip, 11 glint, 12 gold
function kd_axp_add(_k, _x, _y, _vx, _vy, _life, _c = c_white, _extra = undefined)
{
    if (array_length(global.kd_axp) >= KD_AXP_MAX) return;
    array_push(global.kd_axp, { k : _k, x : _x, y : _y, vx : _vx, vy : _vy, t : 0, life : _life, c : _c, e : _extra, s : random(1000) });
}

/// a point on the blade: _u 0..1 along it (from the grip), _w = sideways offset
function kd_axe_pt(_x, _y, _ang, _len, _u, _w)
{
    return [_x + lengthdir_x(_len * _u, _ang) + lengthdir_x(_w, _ang + 90), _y + lengthdir_y(_len * _u, _ang) + lengthdir_y(_w, _ang + 90)];
}

/// called every step for every held weapon (obj_gun End Step: mine; kd_net_draw: other players')
function kd_axefx_emit(_key, _x, _y, _ang, _len, _swing, _mine)
{
    kd_axefx_init();
    var _n = 0, _p;
    switch (_key)
    {
        case "ember":
            if (_mine) global.kd_fire_seen = true;
            _n = _swing ? 5 : 1 + (random(1) < 0.4);
            repeat (_n)
            {
                _p = kd_axe_pt(_x, _y, _ang, _len, random_range(0.5, 1.05), random_range(-6, 6));
                kd_axp_add(0, _p[0], _p[1], random_range(-0.25, 0.25), random_range(-0.5, -1.1), irandom_range(14, 26));
            }
            if (random(1) < (_swing ? 0.9 : 0.12))
            {
                _p = kd_axe_pt(_x, _y, _ang, _len, random_range(0.7, 1), random_range(-5, 5));
                kd_axp_add(2, _p[0], _p[1], random_range(-1.2, 1.2), random_range(-0.6, -2), irandom_range(25, 50));
            }
            break;
        case "frost":
            if (random(1) < (_swing ? 1 : 0.22))
            {
                _p = kd_axe_pt(_x, _y, _ang, _len, random_range(0.45, 1), random_range(-6, 6));
                kd_axp_add(3, _p[0], _p[1], random_range(-0.2, 0.2), random_range(0.1, 0.35), irandom_range(40, 70), choose(c_white, make_colour_rgb(190, 240, 255)));
            }
            if (random(1) < (_swing ? 0.6 : 0.06))
            {
                _p = kd_axe_pt(_x, _y, _ang, _len, random_range(0.5, 1), random_range(-6, 6));
                kd_axp_add(4, _p[0], _p[1], 0, -0.05, irandom_range(16, 26), make_colour_rgb(200, 245, 255));
            }
            if (_swing) repeat (2)
            {
                _p = kd_axe_pt(_x, _y, _ang, _len, random_range(0.7, 1.05), random_range(-5, 5));
                kd_axp_add(5, _p[0], _p[1], lengthdir_x(random_range(0.5, 2), _ang) + random_range(-1, 1), lengthdir_y(random_range(0.5, 2), _ang) - random(1), irandom_range(16, 28), choose(c_white, make_colour_rgb(150, 225, 255)));
                kd_axp_add(6, _p[0], _p[1], random_range(-0.3, 0.3), random_range(-0.3, 0.1), irandom_range(18, 30), make_colour_rgb(120, 200, 255));
            }
            break;
        case "thunder":
            if (random(1) < (_swing ? 0.8 : 0.1))
            {
                var _a = kd_axe_pt(_x, _y, _ang, _len, random_range(0.4, 1), random_range(-7, 7));
                var _b = kd_axe_pt(_x, _y, _ang, _len, random_range(0.4, 1.15), random_range(-9, 9));
                var _pts = [_a[0], _a[1]];
                for (var i = 1; i <= 4; i++) { array_push(_pts, lerp(_a[0], _b[0], i / 4) + (i < 4 ? random_range(-3, 3) : 0), lerp(_a[1], _b[1], i / 4) + (i < 4 ? random_range(-3, 3) : 0)); }
                kd_axp_add(7, _a[0], _a[1], 0, 0, irandom_range(3, 6), choose(c_white, make_colour_rgb(150, 200, 255), make_colour_rgb(200, 180, 255)), _pts);
            }
            if (random(1) < (_swing ? 1 : 0.15)) repeat (_swing ? 2 : 1)
            {
                _p = kd_axe_pt(_x, _y, _ang, _len, random_range(0.5, 1.05), random_range(-6, 6));
                var _d = random(360), _sp = random_range(1.5, 3.5);
                kd_axp_add(8, _p[0], _p[1], lengthdir_x(_sp, _d), lengthdir_y(_sp, _d), irandom_range(5, 10), choose(c_white, make_colour_rgb(140, 200, 255)));
            }
            break;
        case "blood":
            if (random(1) < 0.08)
            {
                _p = kd_axe_pt(_x, _y, _ang, _len, random_range(0.6, 1), random_range(-5, 5));
                kd_axp_add(9, _p[0], _p[1], 0, 0, 80, make_colour_rgb(150, 10, 24), 18);     // gathers for 18 steps, then falls
            }
            if (_swing) repeat (3)
            {
                _p = kd_axe_pt(_x, _y, _ang, _len, random_range(0.6, 1.05), random_range(-6, 6));
                var _ta = _ang + 90 * choose(-1, 1);
                kd_axp_add(9, _p[0], _p[1], lengthdir_x(random_range(0.5, 2.5), _ta) + lengthdir_x(1.5, _ang), lengthdir_y(random_range(0.5, 2.5), _ta) - random(1.5), 50, choose(make_colour_rgb(200, 20, 40), make_colour_rgb(140, 8, 20)), 0);
            }
            if (random(1) < (_swing ? 0.8 : 0.05))
            {
                _p = kd_axe_pt(_x, _y, _ang, _len, random_range(0.5, 1), random_range(-6, 6));
                kd_axp_add(6, _p[0], _p[1], random_range(-0.2, 0.2), random_range(-0.25, 0), irandom_range(20, 34), make_colour_rgb(120, 0, 20));
            }
            break;
        case "exec":
            if (random(1) < (_swing ? 1 : 0.25)) repeat (_swing ? 2 : 1)
            {
                _p = kd_axe_pt(_x, _y, _ang, _len, random_range(0.4, 1), random_range(-7, 7));
                kd_axp_add(1, _p[0], _p[1], random_range(-0.2, 0.2), random_range(-0.2, -0.5), irandom_range(30, 50), make_colour_rgb(70, 60, 80));
            }
            if (random(1) < (_swing ? 0.3 : 0.012))
            {
                _p = kd_axe_pt(_x, _y, _ang, _len, random_range(0.7, 1), random_range(-5, 5));
                kd_axp_add(11, _p[0], _p[1], 0, 0, 14, c_white);
            }
            break;
        case "woodsplitter":
            if (_swing) repeat (2)
            {
                _p = kd_axe_pt(_x, _y, _ang, _len, random_range(0.7, 1.05), random_range(-5, 5));
                kd_axp_add(10, _p[0], _p[1], random_range(-2, 2), random_range(-2.5, -0.5), irandom_range(20, 35), choose(make_colour_rgb(176, 120, 70), make_colour_rgb(214, 170, 110), make_colour_rgb(120, 78, 44)));
            }
            if (random(1) < (_swing ? 0.8 : 0.03))
            {
                _p = kd_axe_pt(_x, _y, _ang, _len, random_range(0.5, 1), random_range(-5, 5));
                kd_axp_add(3, _p[0], _p[1], random_range(-0.3, 0.3), random_range(0.1, 0.4), irandom_range(30, 50), make_colour_rgb(230, 200, 150));
            }
            break;
        case "venom":     // toxic bubbles rising, green drips, poison gas
            if (random(1) < (_swing ? 0.9 : 0.15))
            {
                _p = kd_axe_pt(_x, _y, _ang, _len, random_range(0.5, 1), random_range(-6, 6));
                kd_axp_add(13, _p[0], _p[1], random_range(-0.15, 0.15), random_range(-0.25, -0.6), irandom_range(24, 44), choose(make_colour_rgb(150, 255, 90), make_colour_rgb(90, 220, 60)));
            }
            if (random(1) < 0.07)
            {
                _p = kd_axe_pt(_x, _y, _ang, _len, random_range(0.6, 1), random_range(-5, 5));
                kd_axp_add(9, _p[0], _p[1], 0, 0, 80, make_colour_rgb(120, 240, 70), 14);
            }
            if (random(1) < (_swing ? 1 : 0.06)) repeat (_swing ? 2 : 1)
            {
                _p = kd_axe_pt(_x, _y, _ang, _len, random_range(0.5, 1.05), random_range(-7, 7));
                kd_axp_add(6, _p[0], _p[1], random_range(-0.3, 0.3), random_range(-0.2, 0.1), irandom_range(22, 36), make_colour_rgb(90, 200, 50));
            }
            break;
        case "void":      // purple motes spiralling IN to the blade, violet stars twinkling
            var _vc = kd_axe_pt(_x, _y, _ang, _len, 0.85, 0);
            if (random(1) < (_swing ? 1 : 0.3)) repeat (_swing ? 3 : 1)
            {
                var _vd = random(360), _vr = random_range(10, 18);
                kd_axp_add(14, _vc[0] + lengthdir_x(_vr, _vd), _vc[1] + lengthdir_y(_vr, _vd), _vd, _vr, irandom_range(18, 28), choose(make_colour_rgb(170, 90, 255), make_colour_rgb(110, 40, 200), make_colour_rgb(230, 200, 255)), [_vc[0], _vc[1]]);
            }
            if (random(1) < (_swing ? 0.5 : 0.06))
            {
                _p = kd_axe_pt(_x, _y, _ang, _len, random_range(0.5, 1.1), random_range(-8, 8));
                kd_axp_add(4, _p[0], _p[1], 0, 0, irandom_range(14, 22), make_colour_rgb(200, 150, 255));
            }
            break;
        case "neon":      // glitch blocks + little 0 / 1 bits flickering off the hard-light blade
            if (random(1) < (_swing ? 1 : 0.2)) repeat (_swing ? 2 : 1)
            {
                _p = kd_axe_pt(_x, _y, _ang, _len, random_range(0.4, 1.1), random_range(-8, 8));
                kd_axp_add(15, _p[0], _p[1], random_range(-0.6, 0.6), 0, irandom_range(6, 14), choose(make_colour_rgb(255, 80, 200), make_colour_rgb(80, 255, 255), c_white), irandom_range(1, 5));
            }
            if (random(1) < (_swing ? 0.5 : 0.05))
            {
                _p = kd_axe_pt(_x, _y, _ang, _len, random_range(0.5, 1), random_range(-6, 6));
                kd_axp_add(16, _p[0], _p[1], 0, -0.35, irandom_range(26, 40), choose(make_colour_rgb(80, 255, 255), make_colour_rgb(255, 120, 220)), irandom(1));
            }
            break;
        case "solar":     // sun rays turning round the disc, golden motes rising
            if (random(1) < (_swing ? 0.7 : 0.08))
            {
                var _sc2 = kd_axe_pt(_x, _y, _ang, _len, 0.0, 0);
                _sc2 = [_x + lengthdir_x(_len, _ang), _y + lengthdir_y(_len, _ang)];
                kd_axp_add(17, _sc2[0], _sc2[1], random(360), random_range(8, 14), irandom_range(10, 16), make_colour_rgb(255, 220, 120));
            }
            if (random(1) < (_swing ? 1 : 0.22)) repeat (_swing ? 2 : 1)
            {
                _p = kd_axe_pt(_x, _y, _ang, _len, random_range(0.5, 1.05), random_range(-7, 7));
                kd_axp_add(2, _p[0], _p[1], random_range(-0.5, 0.5), random_range(-0.4, -1.2), irandom_range(24, 44));
            }
            if (random(1) < (_swing ? 0.4 : 0.04))
            {
                _p = kd_axe_pt(_x, _y, _ang, _len, random_range(0.6, 1), random_range(-6, 6));
                kd_axp_add(12, _p[0], _p[1], 0, -0.1, irandom_range(14, 22), make_colour_rgb(255, 240, 170));
            }
            break;
        case "tomahawk":
            if (random(1) < 0.12)
            {
                _p = kd_axe_pt(_x, _y, _ang, max(8, _len), random_range(0, 1.4), random_range(-5, 5));
                kd_axp_add(12, _p[0], _p[1], 0, -0.1, irandom_range(16, 28), make_colour_rgb(255, 214, 90));
            }
            break;
    }
}

/// update + draw every particle (obj_game Draw End: once a frame, in the room, on top), and the fire crackle
function kd_axefx_draw()
{
    kd_axefx_init();
    // the crackling fire while I hold the Ember Cleaver
    var _want = global.kd_fire_seen && kd_audio_ok() && variable_global_exists("kd_sfx_vol") && global.kd_sfx_vol > 0;
    global.kd_fire_seen = false;
    if (_want && (global.kd_fire_snd < 0 || !audio_is_playing(global.kd_fire_snd)))
    {
        try { global.kd_fire_snd = audio_play_sound(snd_axe_fire_loop, 3, true); audio_sound_gain(global.kd_fire_snd, 0, 0); audio_sound_gain(global.kd_fire_snd, 0.3 * global.kd_sfx_vol, 300); } catch (_e) { global.kd_fire_snd = -1; }
    }
    else if (!_want && global.kd_fire_snd >= 0) { try { audio_stop_sound(global.kd_fire_snd); } catch (_e) { } global.kd_fire_snd = -1; }

    var _a = global.kd_axp, _n = array_length(_a);
    if (_n == 0) return;
    var _keep = [];
    for (var i = 0; i < _n; i++)
    {
        var _q = _a[i];
        _q.t += 1;
        if (_q.t >= _q.life) continue;
        var _f = _q.t / _q.life;                     // 0 -> 1 through its life
        var _px, _py;
        switch (_q.k)
        {
            case 0:   // FIRE: wobbles up, white-hot -> yellow -> orange -> red, then turns to smoke
                _q.vx += sin((_q.s + _q.t) * 0.5) * 0.06; _q.vy -= 0.02; _q.x += _q.vx; _q.y += _q.vy;
                _px = round(_q.x); _py = round(_q.y);
                if (_f < 0.82)
                {
                    var _fc = (_f < 0.18) ? make_colour_rgb(255, 246, 190) : ((_f < 0.4) ? make_colour_rgb(255, 196, 60) : ((_f < 0.62) ? make_colour_rgb(255, 118, 28) : make_colour_rgb(210, 44, 20)));
                    var _sz = (_f < 0.5) ? 1 : 0;
                    gpu_set_blendmode(bm_add);
                    draw_set_alpha(0.22); draw_set_colour(_fc);
                    draw_rectangle(_px - 1 - _sz, _py - 1 - _sz, _px + 1 + _sz, _py + 1 + _sz, false);   // soft glow round it
                    gpu_set_blendmode(bm_normal);
                    draw_set_alpha(1); draw_set_colour(_fc);
                    draw_rectangle(_px, _py, _px + _sz, _py + _sz, false);
                }
                else { draw_set_alpha(0.5 * (1 - _f) / 0.18); draw_set_colour(make_colour_rgb(60, 50, 50)); draw_point(_px, _py); }
                break;
            case 1:   // SMOKE: curls up, grows, fades
                _q.vx += sin((_q.s + _q.t) * 0.15) * 0.02; _q.x += _q.vx; _q.y += _q.vy; _q.vy *= 0.99;
                _px = round(_q.x); _py = round(_q.y);
                var _ss = 1 + floor(_f * 2);
                draw_set_alpha(0.35 * (1 - _f)); draw_set_colour(_q.c);
                draw_rectangle(_px - _ss + 1, _py - _ss + 1, _px + _ss - 1, _py + _ss - 1, false);
                break;
            case 2:   // EMBER: a bright dot that drifts, flickers, cools from yellow to red
                _q.vx *= 0.97; _q.vy = _q.vy * 0.97 - 0.015; _q.x += _q.vx; _q.y += _q.vy;
                _px = round(_q.x); _py = round(_q.y);
                gpu_set_blendmode(bm_add);
                draw_set_alpha((0.6 + random(0.4)) * (1 - _f)); draw_set_colour(merge_colour(make_colour_rgb(255, 220, 90), make_colour_rgb(255, 60, 20), _f));
                draw_point(_px, _py);
                draw_set_alpha(0.2 * (1 - _f)); draw_rectangle(_px - 1, _py - 1, _px + 1, _py + 1, false);
                gpu_set_blendmode(bm_normal);
                break;
            case 3:   // SNOW / SAWDUST: drifts down, swaying
                _q.x += _q.vx + sin((_q.s + _q.t) * 0.12) * 0.3; _q.y += _q.vy;
                draw_set_alpha(1 - _f * _f); draw_set_colour(_q.c);
                draw_point(round(_q.x), round(_q.y));
                break;
            case 4:   // TWINKLE: an ice sparkle, a little + that grows then shrinks
            case 12:  // (gold: the same, golden)
                _q.y += _q.vy;
                _px = round(_q.x); _py = round(_q.y);
                var _tw = round(sin(_f * pi) * 2.4);
                gpu_set_blendmode(bm_add);
                draw_set_alpha(0.9); draw_set_colour(_q.c);
                draw_rectangle(_px - _tw, _py, _px + _tw, _py, false); draw_rectangle(_px, _py - _tw, _px, _py + _tw, false);
                draw_set_colour(c_white); draw_point(_px, _py);
                gpu_set_blendmode(bm_normal);
                break;
            case 5:   // ICE SHARD: flies out, falls, spins (a 2 px sliver)
                _q.vy += 0.12; _q.vx *= 0.97; _q.x += _q.vx; _q.y += _q.vy;
                _px = round(_q.x); _py = round(_q.y);
                draw_set_alpha(1 - _f); draw_set_colour(_q.c);
                if ((_q.t div 3) mod 2 == 0) draw_rectangle(_px, _py, _px + 1, _py, false); else draw_rectangle(_px, _py, _px, _py + 1, false);
                break;
            case 6:   // MIST: a soft puff that spreads and fades
                _q.x += _q.vx; _q.y += _q.vy;
                _px = round(_q.x); _py = round(_q.y);
                var _ms = 1 + floor(_f * 3);
                gpu_set_blendmode(_q.c == make_colour_rgb(120, 0, 20) ? bm_normal : bm_add);
                draw_set_alpha(0.25 * (1 - _f)); draw_set_colour(_q.c);
                draw_rectangle(_px - _ms, _py - _ms + 1, _px + _ms, _py + _ms - 1, false);
                gpu_set_blendmode(bm_normal);
                break;
            case 7:   // LIGHTNING ARC: a jagged line that flickers for a few frames
                var _pts = _q.e;
                gpu_set_blendmode(bm_add);
                draw_set_colour(make_colour_rgb(90, 140, 255)); draw_set_alpha(0.35);
                for (var j = 0; j + 3 < array_length(_pts); j += 2) draw_line_width(_pts[j], _pts[j + 1], _pts[j + 2], _pts[j + 3], 3);
                draw_set_colour(_q.c); draw_set_alpha((random(1) < 0.3) ? 0.4 : 1);
                for (var j = 0; j + 3 < array_length(_pts); j += 2) draw_line(round(_pts[j]), round(_pts[j + 1]), round(_pts[j + 2]), round(_pts[j + 3]));
                gpu_set_blendmode(bm_normal);
                break;
            case 8:   // SPARK: a fast streak
                _q.vx *= 0.85; _q.vy *= 0.85; _q.x += _q.vx; _q.y += _q.vy;
                gpu_set_blendmode(bm_add);
                draw_set_alpha(1 - _f); draw_set_colour(_q.c);
                draw_line(round(_q.x), round(_q.y), round(_q.x - _q.vx * 1.5), round(_q.y - _q.vy * 1.5));
                gpu_set_blendmode(bm_normal);
                break;
            case 9:   // BLOOD DROP: gathers on the edge (e = steps to wait), then drops and stretches as it falls
                if (_q.e > 0) { _q.e -= 1; _q.t -= 1; }
                else { _q.vy += 0.16; _q.vx *= 0.98; _q.x += _q.vx; _q.y += _q.vy; }
                _px = round(_q.x); _py = round(_q.y);
                draw_set_alpha(1 - _f * 0.5); draw_set_colour(_q.c);
                draw_rectangle(_px, _py, _px, _py + (abs(_q.vy) > 1.2 ? 2 : 1), false);
                draw_set_colour(make_colour_rgb(255, 120, 130)); draw_set_alpha(0.6 * (1 - _f)); draw_point(_px, _py);
                break;
            case 10:  // WOOD CHIP: flies, tumbles, falls
                _q.vy += 0.14; _q.vx *= 0.98; _q.x += _q.vx; _q.y += _q.vy;
                _px = round(_q.x); _py = round(_q.y);
                draw_set_alpha(1 - _f * _f); draw_set_colour(_q.c);
                if ((_q.t div 2) mod 2 == 0) draw_rectangle(_px, _py, _px + 1, _py, false); else draw_rectangle(_px, _py, _px, _py + 1, false);
                break;
            case 13:  // BUBBLE: a little ring that rises, wobbles and pops (a + flash at the end)
                _q.x += _q.vx + sin((_q.s + _q.t) * 0.3) * 0.2; _q.y += _q.vy;
                _px = round(_q.x); _py = round(_q.y);
                draw_set_alpha(0.9); draw_set_colour(_q.c);
                if (_f < 0.85)
                {
                    var _br = (_f < 0.4) ? 1 : 2;
                    draw_rectangle(_px - _br + 1, _py - _br, _px + _br - 1, _py - _br, false); draw_rectangle(_px - _br + 1, _py + _br, _px + _br - 1, _py + _br, false);
                    draw_rectangle(_px - _br, _py - _br + 1, _px - _br, _py + _br - 1, false); draw_rectangle(_px + _br, _py - _br + 1, _px + _br, _py + _br - 1, false);
                    draw_set_colour(c_white); draw_point(_px - _br + 1, _py - _br + 1);
                }
                else { draw_point(_px - 2, _py); draw_point(_px + 2, _py); draw_point(_px, _py - 2); draw_point(_px, _py + 2); }
                break;
            case 14:  // VOID MOTE: spirals in to the blade (vx = its angle, vy = its distance, e = the centre)
                _q.vx += 9; _q.vy *= 0.9;
                _q.x = _q.e[0] + lengthdir_x(_q.vy, _q.vx); _q.y = _q.e[1] + lengthdir_y(_q.vy, _q.vx);
                _px = round(_q.x); _py = round(_q.y);
                gpu_set_blendmode(bm_add);
                draw_set_alpha(0.3 * (1 - _f)); draw_set_colour(_q.c); draw_rectangle(_px - 1, _py - 1, _px + 1, _py + 1, false);
                draw_set_alpha(min(1, _f * 3)); draw_point(_px, _py);
                gpu_set_blendmode(bm_normal);
                break;
            case 15:  // GLITCH: a flickering horizontal block (e = its width) that jitters sideways
                if (random(1) < 0.3) _q.x += choose(-2, 2);
                _q.x += _q.vx;
                if (random(1) < 0.75)
                {
                    _px = round(_q.x); _py = round(_q.y);
                    gpu_set_blendmode(bm_add);
                    draw_set_alpha(0.9 * (1 - _f)); draw_set_colour(_q.c);
                    draw_rectangle(_px, _py, _px + _q.e, _py, false);
                    gpu_set_blendmode(bm_normal);
                }
                break;
            case 16:  // BIT: a tiny 0 or 1 (e) drifting up and fading
                _q.y += _q.vy;
                _px = round(_q.x); _py = round(_q.y);
                draw_set_alpha(1 - _f); draw_set_colour(_q.c);
                if (_q.e == 1) { draw_rectangle(_px + 1, _py, _px + 1, _py + 4, false); draw_point(_px, _py + 1); }
                else { draw_rectangle(_px, _py, _px + 2, _py + 4, true); }
                break;
            case 17:  // SUN RAY: a thin line out of the sun disc, turning slowly (vx = angle, vy = length)
                _q.vx += 2;
                var _rl = _q.vy * sin(_f * pi);
                gpu_set_blendmode(bm_add);
                draw_set_alpha(0.7 * (1 - _f)); draw_set_colour(_q.c);
                draw_line(_q.x + lengthdir_x(4, _q.vx), _q.y + lengthdir_y(4, _q.vx), _q.x + lengthdir_x(4 + _rl, _q.vx), _q.y + lengthdir_y(4 + _rl, _q.vx));
                gpu_set_blendmode(bm_normal);
                break;
            case 11:  // STEEL GLINT: a long thin 4-point star that flashes
                _px = round(_q.x); _py = round(_q.y);
                var _gl = round(sin(_f * pi) * 5);
                gpu_set_blendmode(bm_add);
                draw_set_alpha(1); draw_set_colour(c_white);
                draw_rectangle(_px - _gl, _py, _px + _gl, _py, false); draw_rectangle(_px, _py - _gl + 1, _px, _py + _gl - 1, false);
                draw_set_alpha(0.4); draw_rectangle(_px - 1, _py - 1, _px + 1, _py + 1, false);
                gpu_set_blendmode(bm_normal);
                break;
        }
        array_push(_keep, _q);
    }
    global.kd_axp = _keep;
    draw_set_alpha(1);
    draw_set_colour(c_white);
}

/// the glow round the head of a hot / charged blade (drawn under the axe sprite by its holder)
function kd_axefx_glow(_key, _x, _y, _ang, _len)
{
    var _c = -1, _s = 0;
    switch (_key)
    {
        case "ember":   _c = make_colour_rgb(255, 110, 30);  _s = 0.32 + random(0.1); break;
        case "frost":   _c = make_colour_rgb(120, 210, 255); _s = 0.22; break;
        case "thunder": _c = make_colour_rgb(110, 150, 255); _s = 0.16 + ((random(1) < 0.15) ? 0.2 : 0); break;
        case "blood":   _c = make_colour_rgb(200, 20, 40);   _s = 0.2 + 0.06 * sin(current_time / 260); break;
        case "tomahawk":_c = make_colour_rgb(255, 200, 80);  _s = 0.14; break;
        case "venom":   _c = make_colour_rgb(110, 255, 70);  _s = 0.2 + 0.05 * sin(current_time / 300); break;
        case "void":    _c = make_colour_rgb(140, 60, 255);  _s = 0.3 + 0.08 * sin(current_time / 400); break;
        case "neon":    _c = ((current_time div 400) mod 2 == 0) ? make_colour_rgb(255, 60, 190) : make_colour_rgb(60, 240, 255); _s = 0.26; break;
        case "solar":   _c = make_colour_rgb(255, 190, 60);  _s = 0.34 + 0.06 * sin(current_time / 200); break;
    }
    if (_c == -1) return;
    var _p = kd_axe_pt(_x, _y, _ang, _len, 0.8, 0);
    gpu_set_blendmode(bm_add);
    draw_circle_colour(_p[0], _p[1], 13, merge_colour(c_black, _c, _s), c_black, false);
    gpu_set_blendmode(bm_normal);
}

/// the swing sound for each axe (others: the old whoosh)
function kd_axe_swing_snd(_key, _pitch, _gain)
{
    var _s = -1;
    switch (_key)
    {
        case "ember":        _s = snd_axe_fire;    break;
        case "frost":        _s = snd_axe_frost;   break;
        case "thunder":      _s = snd_axe_thunder; break;
        case "blood":        _s = snd_axe_blood;   break;
        case "exec":         _s = snd_axe_exec;    break;
        case "woodsplitter": _s = snd_axe_wood;    break;
        case "venom":        _s = snd_axe_venom;   break;
        case "void":         _s = snd_axe_void;    break;
        case "neon":         _s = snd_axe_neon;    break;
        case "solar":        _s = snd_axe_solar;   break;
    }
    if (_s == -1) return kd_sfx_p(snd_dash, _pitch, 0.1, _gain * 0.9);
    return kd_sfx_p(_s, 1, 0.06, _gain);
}
