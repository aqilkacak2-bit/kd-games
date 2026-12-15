/// obj_ambience - Create
/// A glow rising from the floor that pulses and flickers like a neon tube, and single-pixel motes that drift up
/// and blink on and off (retro). Made in kd_camera_room_start() for the KD Lobby.
floor_y   = 308;                                // the lobby floor
glow_col  = make_colour_rgb(150, 255, 90);      // neon green
glow_h    = 40;                                 // how high the glow rises off the floor
mote_max  = 90;                                 // pixels in the air at once
t         = 0;
motes     = [];

/// a new pixel somewhere along the floor (or anywhere in the band, at the start)
mote_new = function(_anywhere)
{
    return {
        x    : random(room_width),
        y    : _anywhere ? floor_y - random(90) : floor_y - random(4),
        vy   : random_range(0.08, 0.28),        // rises slowly
        ph   : random(2 * pi),                  // sway
        life : irandom_range(150, 320),
        on   : true,
        flip : irandom_range(2, 8),             // steps until it blinks
        white: (irandom(4) == 0)                // a few are white, the rest green
    };
};
repeat (mote_max) array_push(motes, mote_new(true));
