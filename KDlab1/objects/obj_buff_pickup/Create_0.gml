/// obj_buff_pickup - Create: a buff icon dropped by a crate (kd_box_break). Walk into it = that buff (scr_kd_buffs).
var _d = kd_buff_data(), _ids = [];
for (var i = 0; i < array_length(_d); i++) if (_d[i].good) array_push(_ids, i);
bid  = _ids[irandom(array_length(_ids) - 1)];     // which buff
t    = irandom(100);
vsp  = -2.6;                                       // pops up out of the crate
sq   = 1.6;  sv = 0;                               // squash & stretch spring