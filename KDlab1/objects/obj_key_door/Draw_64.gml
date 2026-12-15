/// obj_key_door - Draw GUI: the SEALED tag over the door (fades in when you're close; shakes without a key)
var _sx = (shake_t > 0) ? round(sin(shake_t * 1.7) * 3 * shake_t / 16) : 0;
kd_tag_draw(x + image_xscale / 2 + _sx, tag_y, "SEALED", tag_a, (global.kd_keys > 0) ? "E - use a key (" + string(global.kd_keys) + ")" : "needs a KEY");
