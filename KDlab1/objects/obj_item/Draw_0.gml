/// obj_item - Draw
var _bob = round(sin(t / 12) * 1.5) - 1;
kd_glow(x, y - 6 + _bob, 9, kd_item_colour(type), 0.35 + 0.15 * sin(t / 8));
// grenade + health use their own art (spr_item_grenade / spr_item_health, origin = bottom centre);
// the rest still use the small spr_item frames
var _spr = -1;
if (type == "grenade") _spr = spr_item_grenade;
else if (type == "health") _spr = spr_item_health;
if (_spr != -1) draw_sprite_ext(_spr, 0, x, y + _bob, KD_ITEM_ART_SCALE, KD_ITEM_ART_SCALE, 0, c_white, 1);
else draw_sprite_ext(spr_item, kd_item_frame(type), x, y + _bob, 1, 1, 0, c_white, 1);
