/// obj_crate_shard - Create: one wooden splinter from a broken crate (spr_crate_shard, 7 pieces).
// kd_crate_shards (scr_kd_kl) sets image_index / hsp / vsp. It flies, spins, bounces, rests, then fades.
image_speed = 0;
hsp   = 0;
vsp   = 0;
rot   = random(360);
spin  = random_range(-14, 14);
life  = irandom_range(150, 220);   // frames left; fades over the last 30
rest  = false;
tint  = make_colour_rgb(200, 185, 170);   // darkens the wood slightly (c_white = original colour)
scale = 0.55;                     // drawn size (1 = the sprite's full size)