/// obj_guide - Draw GUI: the tutorial task / pickup tip panel above BYTE (top-left while a menu is open, so the
/// menu never hides it)
if (panel_a <= 0.01) exit;
// a full panel open (bag, shop, settings, the touch MENU...): the task panel would sit on top of it - it comes back after
if (instance_exists(obj_game) && (obj_game.select_open || obj_game.pets_open || obj_game.shop_open || obj_game.settings_open
                                  || obj_game.panel_open || obj_game.skills_open || obj_game.wp_open || global.kd_actmenu)) exit;
var _menu = instance_exists(obj_game) && (obj_game.skills_open || obj_game.wp_open);
var _px = 180, _py = 104;
if (!_menu)
{
    var _g = kd_world_to_gui(x, y - 22);
    _px = _g[0]; _py = _g[1];
}
if (kd_tut_active()) kd_tut_panel_draw(_px, _py, panel_a);
else kd_tip_panel_draw(_px, _py, panel_a);
