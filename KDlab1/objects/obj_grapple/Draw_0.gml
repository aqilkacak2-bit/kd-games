/// obj_grapple - Draw: the rope (taut, or sagging while it flies / comes back) and the 3-prong hook
if (!instance_exists(owner)) exit;
var _a  = kd_grapple_anchor(owner);
var _ax = _a[0], _ay = _a[1];
var _len = point_distance(_ax, _ay, x, y);

// rope: straight when holding on, a little sag otherwise
var _sag = (state == "hold") ? 0 : min(10, _len * 0.08);
var _n   = max(2, round(_len / 6));
var _px = _ax, _py = _ay;
for (var _i = 1; _i <= _n; _i++)
{
    var _k  = _i / _n;
    var _qx = lerp(_ax, x, _k);
    var _qy = lerp(_ay, y, _k) + sin(_k * pi) * _sag;
    draw_set_colour(make_colour_rgb(40, 44, 54));
    draw_line_width(_px, _py + 1, _qx, _qy + 1, 2);
    draw_set_colour(KD_HOOK_COL);
    draw_line(_px, _py, _qx, _qy);
    _px = _qx; _py = _qy;
}

// the hook: 3 prongs pointing where it flies (or into the wall it holds)
var _d = (state == "back" || state == "yank") ? dir + 180 : dir;
if (state == "hold") _d = point_direction(_ax, _ay, x, y);
draw_set_colour(make_colour_rgb(30, 34, 42));
draw_circle(x - lengthdir_x(2, _d), y - lengthdir_y(2, _d), 2.5, false);
draw_set_colour(make_colour_rgb(200, 208, 220));
for (var _j = -1; _j <= 1; _j++)
{
    var _pa = _d + _j * 50;
    var _tx = x + lengthdir_x(5, _pa), _ty = y + lengthdir_y(5, _pa);
    draw_line_width(x, y, _tx, _ty, 1.5);
    draw_line(_tx, _ty, _tx + lengthdir_x(2, _pa + 140 * sign(_j + 0.5)), _ty + lengthdir_y(2, _pa + 140 * sign(_j + 0.5)));
}
draw_set_colour(KD_ROBOT_NEON);
draw_circle(x - lengthdir_x(2, _d), y - lengthdir_y(2, _d), 1, false);
draw_set_colour(c_white);
