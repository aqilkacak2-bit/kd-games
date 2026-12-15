/// obj_guide - Step: float beside you (a little behind and above), face you, run the tutorial
t += 1;
age += 1;
if (happy > 0) happy = max(0, happy - 0.04);
if (leaving)
{
    // zip up and away, fading out
    y -= 3;
    x += facing * 1.5;
    alpha -= 0.04;
    panel_a = max(0, panel_a - 0.1);
    if (alpha <= 0) instance_destroy();
    exit;
}
alpha = min(1, alpha + 0.05);
var _p = instance_find(obj_player, 0);
if (_p != noone)
{
    var _tx = _p.x - _p.facing * 30, _ty = _p.y - 50;
    x = lerp(x, _tx, 0.08);
    y = lerp(y, _ty, 0.08);
    if (abs(_p.x - x) > 2) facing = sign(_p.x - x);
}
kd_tut_update();                                    // checks your task, moves on (scr_kd_tutorial)
kd_tip_update();                                    // ...or a pickup tip: done once you've picked it up
var _show = (kd_tut_active() && global.kd_tut.started && !kd_dlg_active()) || kd_tip_active();
panel_a = lerp(panel_a, _show ? 1 : 0, 0.15);
