/// obj_oneway - Draw: the platform strip (spr_oneway_platform, 32x12) repeated along the mask's width.
/// The mask is spr_zone_solid (1x1) stretched: image_xscale = width in px, image_yscale = thickness.
var _w = image_xscale;
for (var _px = 0; _px < _w; _px += 32)
    draw_sprite_part(spr_oneway_platform, 0, 0, 0, min(32, _w - _px), 12, x + _px, y);
