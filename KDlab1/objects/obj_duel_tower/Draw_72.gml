/// obj_duel_tower - Draw Begin: parallax for the KL city layers (after the camera moved)
var _pcx = camera_get_view_x(view_camera[0]), _pcy = camera_get_view_y(view_camera[0]);
var _pref = room_height - camera_get_view_height(view_camera[0]);
for (var _bl = 0; _bl < array_length(bg_layers); _bl++)
{
    var _L = bg_layers[_bl];
    layer_x(_L[0], round(_pcx * _L[2]));
    layer_y(_L[0], round(_L[1] + (_pcy - _pref) * _L[3]));
}
