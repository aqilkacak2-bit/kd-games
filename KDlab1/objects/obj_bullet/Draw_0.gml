/// obj_bullet - Draw
switch (kind)
{
    case "flame":
        if (KD_LITE) break;                    // (web build: not drawn - the gun's fire stream is the look anyway)
        // yellow -> orange -> smoky as it burns out, growing as it goes
        var _k = life / max(1, life_max);
        var _c = merge_colour(make_colour_rgb(255, 240, 160), make_colour_rgb(255, 120, 30), clamp((1 - _k) * 1.8, 0, 1));
        if (_k < 0.3) _c = merge_colour(make_colour_rgb(80, 72, 80), make_colour_rgb(255, 120, 30), _k / 0.3);
        draw_set_alpha(clamp(_k * 2, 0, 1) * 0.3);   // (faint: the gun's fire stream, spr_fx_flamethrower, is the main look)
        draw_set_colour(_c);
        draw_circle(x, y, 1.2 + (1 - _k) * 4, false);
        break;

    case "rocket":
        // exhaust flame + rocket body
        draw_set_colour(choose(make_colour_rgb(255, 220, 90), make_colour_rgb(255, 130, 40)));
        draw_circle(x - lengthdir_x(4, direction), y - lengthdir_y(4, direction), random_range(1.5, 2.5), false);
        draw_sprite_ext(spr_bullet, 0, x, y, 2, 1.6, direction, make_colour_rgb(110, 200, 120), 1);
        break;

    case "grenade":
        // the grenade pickup art (spr_item_grenade), spinning as it rolls, centred on the grenade's position
        // (the sprite's origin is at its bottom, so it is shifted to turn round its middle); a white flash
        // blinks on it, faster just before it goes off
        var _gs  = KD_GRENADE_ART_SCALE;
        var _ga  = -x * 7;                                   // rolls with its movement
        var _gcy = (sprite_get_yoffset(spr_item_grenade) - 16) * _gs;     // origin -> centre of the art (16,16)
        var _gx  = x + lengthdir_x(_gcy, _ga - 90);
        var _gy  = y + lengthdir_y(_gcy, _ga - 90);
        draw_sprite_ext(spr_item_grenade, 0, _gx, _gy, _gs, _gs, _ga, c_white, 1);
        var _blink = 6;
        if (life < 25) _blink = 2;
        if ((life div _blink) mod 2 == 0)
        {
            gpu_set_fog(true, make_colour_rgb(255, 90, 80), 0, 1);
            draw_sprite_ext(spr_item_grenade, 0, _gx, _gy, _gs, _gs, _ga, c_white, 0.45);
            gpu_set_fog(false, c_white, 0, 0);
        }
        break;

    case "ice":
        draw_set_alpha(0.5);
        draw_set_colour(make_colour_rgb(150, 220, 255));
        draw_circle(x, y, 3, false);
        draw_set_alpha(1);
        draw_set_colour(c_white);
        draw_circle(x, y, 1.5, false);
        break;

    case "axe":
        // Golden Tomahawk: the axe itself, spinning (image_angle turns in Step - boomerang)
        draw_sprite_ext(spr_axe_tomahawk, 0, x, y, 1, 1, image_angle, c_white, 1);
        break;

    default:
        draw_self();
}
draw_set_alpha(1);
draw_set_colour(c_white);
