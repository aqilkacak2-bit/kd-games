/// obj_ambience - Step: the pixels drift up, sway, and blink on and off
t += 1;
for (var _i = array_length(motes) - 1; _i >= 0; _i--)
{
    var _m = motes[_i];
    _m.life -= 1;
    _m.y -= _m.vy;
    _m.ph += 0.03;
    _m.flip -= 1;
    if (_m.flip <= 0)
    {
        _m.on = (irandom(3) != 0);              // mostly on, sometimes off = flicker
        _m.flip = irandom_range(2, 8);
    }
    if (_m.life <= 0 || _m.y < floor_y - 100) motes[_i] = mote_new(false);      // recycle it at the floor
}
