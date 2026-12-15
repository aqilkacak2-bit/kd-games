/// obj_key_door - Create: a SEALED door (a solid, child of obj_solid) in front of a vault.
/// Walk up: a "SEALED" tag fades in. E with a key = it unseals and slides up into the roof.
/// x, y = its top-left. obj_room_gen sets the size (image_xscale / image_yscale = width / height in px,
/// the sprite is 1 x 1) and tag_y (where the tag points, just above the roof).
image_xscale = 32;
image_yscale = 64;
tag_y     = y - 36;
visible   = true;
opening   = false;
open_t    = 0;
tag_a     = 0;
near      = false;
shake_t   = 0;          // the tag shakes when you try without a key
t         = irandom(100);
full_h    = 64;          // (set on the first step from image_yscale)
started   = false;
