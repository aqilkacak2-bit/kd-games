/// Weapons (KDlab1)
/// 12 weapons. Each has a slot: keys 1-9, 0, -, = (or the mouse wheel) switch between the ones you own.
///
///   type "gun"       : fires obj_bullet. "kind" picks the projectile:
///                        "bullet"  normal shot   (pellets / burst / pierce / bounces / knock)
///                        "flame"   flamethrower particle, sets people on fire (burn)
///                        "ice"     freeze ray shot, people can't move (freeze)
///                        "rocket"  speeds up, explodes on impact (blast)
///                        "grenade" arcs with gravity, bounces, explodes after a moment (blast)
///   type "beam"      : hold for a continuous laser that hits everyone along the line
///   type "lightning" : bolt that jumps from person to person (chain)
///   type "melee"     : swings through an arc in front of you
///
/// ADD A WEAPON: draw its sprite pointing RIGHT with the origin on the grip (see spr_gun),
/// add an entry to kd_weapons() and its key to kd_weapon_order().

/// defaults for every field, so each weapon only lists what is different
function kd_weapon_def(_over)
{
    var _d = {
        name         : "Weapon",
        desc         : "",
        type         : "gun",
        kind         : "bullet",
        sprite       : spr_gun,
        hold_dist    : 8,      // pixels from the aim pivot (chest) to the grip
        muzzle_x     : 5,      // muzzle (or blade tip) relative to the sprite origin (grip)
        muzzle_y     : -6,
        support_x    : 4,      // where the BACK hand holds it, relative to the grip
        support_y    : -1,
        fire_delay   : 7,      // steps between shots / swings
        auto         : true,   // hold to keep firing
        bullet_speed : 6,
        bullet_life  : 90,     // steps before a projectile fades (range)
        spread       : 3,      // degrees
        recoil       : 2,      // pixels the gun kicks back
        pellets      : 1,
        burst        : 1,
        burst_gap    : 0,
        pierce       : 0,
        bounces      : 0,
        knock        : 1,
        damage       : 6,       // health taken per hit (per pellet / per beam tick)
        blast_damage : 0,       // explosion damage at the centre
        colour       : c_white, // projectile / beam colour
        bullet_scale : 1,
        pitch        : 1,       // shot sound pitch
        burn         : 0,       // steps a person keeps burning
        freeze       : 0,       // steps a person stays frozen
        shock        : 0,       // steps a person is stunned by lightning
        blast        : 0,       // explosion radius (rockets / grenades)
        blast_knock  : 0,
        grav         : 0,       // projectile gravity (grenades)
        beam_range   : 0,       // beam / lightning reach
        tick         : 6,       // beam: steps between hits
        chain        : 0,       // lightning: people it can jump to
        reach        : 0,       // melee
        arc          : 0,       // melee: half-angle of the swing
        swing_time   : 0,       // melee: steps per swing
        tint         : c_white, // gun colour in the hand (new guns reuse old art)
        homing       : 0,       // degrees a step the bullet turns toward the nearest enemy
        split        : 0,       // bullet bursts into this many small bullets at the end
        split_damage : 0,
        boomerang    : false,   // flies out through walls, then comes back to you
        pull         : 0,       // pulls enemies toward the bullet (pixels a step)
        wave         : 0,       // bullets weave side to side (degrees)
        // AXES (melee extras, kd_sword_hit)
        trail        : make_colour_rgb(90, 176, 255),   // melee: colour of the slash trail
        crate_mult   : 1,       // melee: damage x this to crates / boxes
        lifesteal    : 0,       // melee: heals you by this share of the damage dealt
        execute      : 0,       // melee: enemies at or under this share of their health take x3
        spark        : 0        // melee: the hit sparks to this many other enemies nearby (half damage + stun)
    };
    var _k = variable_struct_get_names(_over);
    for (var _i = 0; _i < array_length(_k); _i++)
    {
        variable_struct_set(_d, _k[_i], variable_struct_get(_over, _k[_i]));
    }
    return _d;
}

function kd_weapons()
{
    static w = undefined;
    if (is_undefined(w))
    {
        w = {
            // 1 - fast, full auto
            smg : kd_weapon_def({
                damage : 6,
                name : "KD Vector SMG", desc : "Full auto - hold to spray.",
                sprite : spr_gun, hold_dist : 8, muzzle_x : 5, muzzle_y : -6, support_x : 4, support_y : -1,
                fire_delay : 7, auto : true, bullet_speed : 6, spread : 3, recoil : 2, knock : 1
            }),
            // 2 - six pellets, short range, big knockback
            shotgun : kd_weapon_def({
                damage : 5,
                name : "Hotfix Shotgun", desc : "6 pellets per shot, short range, pushes people back.",
                sprite : spr_gun_shotgun, hold_dist : 6, muzzle_x : 19, muzzle_y : -6, support_x : 9, support_y : -3,
                fire_delay : 42, auto : false, bullet_speed : 5.5, bullet_life : 26, spread : 16, recoil : 4,
                pellets : 6, knock : 4, colour : make_colour_rgb(255, 170, 90), pitch : 0.7
            }),
            // 3 - slow, very fast bullet that passes through everyone in a line
            sniper : kd_weapon_def({
                damage : 45,
                name : "Deploy Rifle", desc : "Sniper - the bullet pierces through up to 5 people.",
                sprite : spr_gun_sniper, hold_dist : 6, muzzle_x : 20, muzzle_y : -5, support_x : 10, support_y : -2,
                fire_delay : 55, auto : false, bullet_speed : 12, bullet_life : 120, spread : 0, recoil : 5,
                pierce : 5, knock : 6, colour : make_colour_rgb(110, 255, 150), bullet_scale : 2.5, pitch : 0.55
            }),
            // 4 - one click = 3-round burst
            burst : kd_weapon_def({
                damage : 9,
                name : "Commit Burst Rifle", desc : "Each click fires a 3-round burst.",
                sprite : spr_gun_burst, hold_dist : 7, muzzle_x : 20, muzzle_y : -5, support_x : 6, support_y : -2,
                fire_delay : 24, auto : false, bullet_speed : 7.5, spread : 1.5, recoil : 2,
                burst : 3, burst_gap : 4, knock : 2, colour : make_colour_rgb(255, 214, 80), pitch : 1.2
            }),
            // 5 - energy shots bounce off walls and floors
            ricochet : kd_weapon_def({
                damage : 7,
                name : "Recursion Blaster", desc : "Shots bounce off walls up to 3 times.",
                sprite : spr_gun_ricochet, hold_dist : 7, muzzle_x : 19, muzzle_y : -4, support_x : 6, support_y : -2,
                fire_delay : 14, auto : true, bullet_speed : 4.5, bullet_life : 170, spread : 2, recoil : 1.5,
                bounces : 3, knock : 1, colour : make_colour_rgb(90, 226, 245), bullet_scale : 1.3, pitch : 1.45
            }),
            // 6 - melee: alternating slashes in front of you
            keris : kd_weapon_def({
                damage : 18,
                name : "KD Keris", desc : "Sword - slash everyone in front of you. Hold to keep swinging.",
                type : "melee", sprite : spr_sword_keris, hold_dist : 6, muzzle_x : 17, muzzle_y : -6,
                support_x : 0, support_y : 0, fire_delay : 20, auto : true, recoil : 0,
                knock : 7, reach : 28, arc : 80, swing_time : 11, pitch : 1.5
            }),
            // 7 - continuous laser beam
            laser : kd_weapon_def({
                damage : 3,
                name : "Prod Laser", desc : "Hold for a beam that hits everyone along the line.",
                type : "beam", sprite : spr_gun_laser, hold_dist : 6, muzzle_x : 21, muzzle_y : -4, support_x : 7, support_y : -2,
                fire_delay : 0, auto : true, recoil : 0.6, beam_range : 240, tick : 6, knock : 1,
                colour : make_colour_rgb(255, 60, 140), pitch : 2
            }),
            // 8 - chain lightning
            lightning : kd_weapon_def({
                damage : 20,
                name : "Stack Overflow Coil", desc : "Lightning jumps from person to person and stuns them.",
                type : "lightning", sprite : spr_gun_lightning, hold_dist : 6, muzzle_x : 21, muzzle_y : -4, support_x : 7, support_y : -2,
                fire_delay : 32, auto : false, recoil : 3, beam_range : 160, chain : 4, shock : 50, knock : 3,
                colour : make_colour_rgb(150, 220, 255), pitch : 1.8
            }),
            // 9 - flamethrower
            flame : kd_weapon_def({
                damage : 1,
                name : "Hot Reload", desc : "Flamethrower - short range, sets people on fire.",
                kind : "flame", sprite : spr_gun_flame, hold_dist : 6, muzzle_x : 21, muzzle_y : -4, support_x : 8, support_y : -1,
                fire_delay : 2, auto : true, bullet_speed : 3.4, bullet_life : 28, spread : 9, recoil : 0.5,
                pellets : 2, burn : 150, knock : 0, colour : make_colour_rgb(255, 150, 40), pitch : 0.6
            }),
            // 0 - rocket launcher
            rocket : kd_weapon_def({
                damage : 0, blast_damage : 55,
                name : "Merge Conflict RPG", desc : "Rocket - speeds up and explodes, blasting everyone away.",
                kind : "rocket", sprite : spr_gun_rocket, hold_dist : 5, muzzle_x : 21, muzzle_y : -4, support_x : 10, support_y : -1,
                fire_delay : 60, auto : false, bullet_speed : 1.5, bullet_life : 150, spread : 0, recoil : 6,
                blast : 42, blast_knock : 14, pitch : 0.5
            }),
            // - grenade launcher
            grenade : kd_weapon_def({
                damage : 0, blast_damage : 45,
                name : "Bug Bomb Launcher", desc : "Lobs bouncing grenades that explode after a moment.",
                kind : "grenade", sprite : spr_gun_grenade, hold_dist : 6, muzzle_x : 21, muzzle_y : -5, support_x : 6, support_y : -2,
                fire_delay : 40, auto : false, bullet_speed : 4.6, bullet_life : 80, spread : 1, recoil : 4,
                grav : 0.18, blast : 36, blast_knock : 11, pitch : 0.8
            }),
            // = freeze ray
            freeze : kd_weapon_def({
                damage : 4,
                name : "Cold Start Cryo", desc : "Freeze ray - frozen people can't move for a few seconds.",
                kind : "ice", sprite : spr_gun_freeze, hold_dist : 6, muzzle_x : 21, muzzle_y : -3, support_x : 7, support_y : -2,
                fire_delay : 9, auto : true, bullet_speed : 4, bullet_life : 70, spread : 3, recoil : 1,
                freeze : 180, knock : 0, colour : make_colour_rgb(170, 240, 255), pitch : 1.6
            }),
            // V magnet gun (scr_kd_magnet): hold = pull + catch, let go = fling
            magnet : kd_weapon_def({
                damage : 12,
                name : "Mag-Net 3000", desc : "Hold to pull things in - coins, items, enemies, even bullets. Let go to fling them.",
                type : "magnet", kind : "magnet", sprite : spr_magnet_gun, hold_dist : 7, muzzle_x : 11, muzzle_y : -4, support_x : 1, support_y : -3,
                fire_delay : 0, auto : true, recoil : 0.3, knock : 0, colour : make_colour_rgb(90, 170, 255), pitch : 1
            }),
            // C grappling hook gun (scr_kd_grapple): hold = hook + swing, yanks enemies / items to you
            grapple : kd_weapon_def({
                damage : 8,
                name : "Git Hook", desc : "Hold to fire a grappling hook: swing from walls, ceilings and rings, or yank enemies and loot to you.",
                type : "grapple", kind : "grapple", sprite : spr_grapple_gun, hold_dist : 7, muzzle_x : 13, muzzle_y : -4, support_x : 1, support_y : -3,
                fire_delay : 0, auto : true, recoil : 0.5, knock : 0, colour : make_colour_rgb(200, 208, 220), pitch : 1
            }),
            // Y homing bullets
            seeker : kd_weapon_def({
                damage : 9,
                name : "Async Seeker", desc : "Homing rounds - they bend toward the nearest enemy.",
                sprite : spr_gun_ricochet, hold_dist : 6, muzzle_x : 19, muzzle_y : -4, support_x : 7, support_y : -1,
                fire_delay : 10, auto : true, bullet_speed : 4.6, bullet_life : 130, spread : 8, recoil : 1.5,
                homing : 7, colour : make_colour_rgb(120, 255, 140), tint : make_colour_rgb(150, 255, 170), pitch : 1.3
            }),
            // U cluster shot
            cluster : kd_weapon_def({
                damage : 12,
                name : "Fork Bomb", desc : "A fat shell that bursts into 8 small bullets on impact.",
                sprite : spr_gun_grenade, hold_dist : 6, muzzle_x : 21, muzzle_y : -5, support_x : 6, support_y : -2,
                fire_delay : 32, auto : false, bullet_speed : 5, bullet_life : 45, spread : 1, recoil : 4,
                split : 8, split_damage : 6, bullet_scale : 2, colour : make_colour_rgb(255, 170, 60), tint : make_colour_rgb(255, 190, 110), pitch : 0.7
            }),
            // O boomerang disc
            disc : kd_weapon_def({
                damage : 14,
                name : "Callback Disc", desc : "A spinning disc that cuts through walls and enemies, then returns to you.",
                kind : "disc", sprite : spr_gun_burst, hold_dist : 6, muzzle_x : 19, muzzle_y : -4, support_x : 7, support_y : -1,
                fire_delay : 34, auto : false, bullet_speed : 7, bullet_life : 140, spread : 0, recoil : 2,
                boomerang : true, pierce : 999, knock : 3, bullet_scale : 1.8, colour : make_colour_rgb(90, 230, 255), tint : make_colour_rgb(120, 220, 255), pitch : 1.1
            }),
            // P black-hole orb
            vortex : kd_weapon_def({
                damage : 3, blast_damage : 40,
                name : "Garbage Collector", desc : "A slow orb that drags enemies in, then collapses in a blast.",
                kind : "vortex", sprite : spr_gun_freeze, hold_dist : 6, muzzle_x : 21, muzzle_y : -3, support_x : 7, support_y : -2,
                fire_delay : 75, auto : false, bullet_speed : 1.8, bullet_life : 110, spread : 0, recoil : 3,
                pull : 1.4, pierce : 999, knock : 0, blast : 40, blast_knock : 6, bullet_scale : 2.6,
                colour : make_colour_rgb(190, 90, 255), tint : make_colour_rgb(200, 140, 255), pitch : 0.5
            }),
            // ---------------- AXES (art: the axe sheet, rotated to point right) ----------------
            // Woodsplitter - quick, cheap, and it chops crates open in one blow
            woodsplitter : kd_weapon_def({
                damage : 15,
                name : "Woodsplitter", desc : "A trusty hand axe. Quick swings, and every crate splits open in one chop.",
                type : "melee", sprite : spr_axe_woodsplitter, hold_dist : 1, muzzle_x : 22, muzzle_y : 0,
                support_x : 0, support_y : 0, fire_delay : 15, auto : true, recoil : 0,
                knock : 6, reach : 28, arc : 75, swing_time : 9, pitch : 1.3, crate_mult : 6, trail : make_colour_rgb(220, 200, 160)
            }),
            // Ember Cleaver - every slash sets them on fire
            ember : kd_weapon_def({
                damage : 18,
                name : "Ember Cleaver", desc : "A blade forged in a server fire. Every slash sets the enemy burning.",
                type : "melee", sprite : spr_axe_ember, hold_dist : 1, muzzle_x : 30, muzzle_y : 0,
                support_x : 0, support_y : 0, fire_delay : 22, auto : true, recoil : 0,
                knock : 7, reach : 32, arc : 80, swing_time : 12, pitch : 1.1, burn : 150, trail : make_colour_rgb(255, 130, 40)
            }),
            // Frostbite - freezes them solid
            frost : kd_weapon_def({
                damage : 16,
                name : "Frostbite", desc : "An ice-crystal axe. Each hit freezes the enemy solid for a moment.",
                type : "melee", sprite : spr_axe_frost, hold_dist : 1, muzzle_x : 25, muzzle_y : 0,
                support_x : 0, support_y : 0, fire_delay : 24, auto : true, recoil : 0,
                knock : 4, reach : 30, arc : 80, swing_time : 12, pitch : 1.6, freeze : 75, trail : make_colour_rgb(170, 240, 255)
            }),
            // Thunderclap - the hit arcs to other enemies nearby
            thunder : kd_weapon_def({
                damage : 22,
                name : "Thunderclap", desc : "A rune-marked double axe. Each hit stuns, and the shock jumps to 2 more enemies nearby.",
                type : "melee", sprite : spr_axe_thunder, hold_dist : 1, muzzle_x : 31, muzzle_y : 0,
                support_x : 0, support_y : 0, fire_delay : 28, auto : true, recoil : 0,
                knock : 8, reach : 34, arc : 85, swing_time : 13, pitch : 0.9, shock : 45, spark : 2,
                colour : make_colour_rgb(150, 200, 255), trail : make_colour_rgb(120, 170, 255)
            }),
            // Bloodletter - heals you as it hits
            blood : kd_weapon_def({
                damage : 20,
                name : "Bloodletter", desc : "A cursed red axe. Every hit heals you for a third of the damage dealt.",
                type : "melee", sprite : spr_axe_blood, hold_dist : 1, muzzle_x : 30, muzzle_y : 0,
                support_x : 0, support_y : 0, fire_delay : 24, auto : true, recoil : 0,
                knock : 7, reach : 32, arc : 80, swing_time : 12, pitch : 0.8, lifesteal : 0.35, trail : make_colour_rgb(230, 40, 60)
            }),
            // Executioner - slow and huge; finishes off the weak
            exec : kd_weapon_def({
                damage : 46,
                name : "Executioner", desc : "A massive great axe. Slow, but it hits like a truck, and does triple damage to enemies under 30% health.",
                type : "melee", sprite : spr_axe_exec, hold_dist : 1, muzzle_x : 29, muzzle_y : 0,
                support_x : 0, support_y : 0, fire_delay : 48, auto : true, recoil : 0,
                knock : 14, reach : 38, arc : 100, swing_time : 18, pitch : 0.6, execute : 0.3, trail : make_colour_rgb(200, 205, 215)
            }),
            // Venom Fang - every slash poisons them (they keep taking damage)
            venom : kd_weapon_def({
                damage : 17,
                name : "Venom Fang", desc : "A serrated toxic axe. Every slash poisons the enemy - they keep losing health for a while.",
                type : "melee", sprite : spr_axe_venom, hold_dist : 1, muzzle_x : 29, muzzle_y : 0,
                support_x : 0, support_y : 0, fire_delay : 20, auto : true, recoil : 0,
                knock : 5, reach : 31, arc : 80, swing_time : 11, pitch : 1.2, burn : 200, trail : make_colour_rgb(120, 255, 90)
            }),
            // Void Reaver - heavy cosmic crescent: stuns, and the hit tears into one more enemy
            void : kd_weapon_def({
                damage : 30,
                name : "Void Reaver", desc : "A crescent cut from deep space. Heavy hits that stun, and rip into one more enemy nearby.",
                type : "melee", sprite : spr_axe_void, hold_dist : 1, muzzle_x : 30, muzzle_y : 0,
                support_x : 0, support_y : 0, fire_delay : 34, auto : true, recoil : 0,
                knock : 12, reach : 36, arc : 95, swing_time : 15, pitch : 0.7, shock : 30, spark : 1, trail : make_colour_rgb(170, 90, 255)
            }),
            // Neon Edge - a light cyber axe: the fastest swings of any axe
            neon : kd_weapon_def({
                damage : 13,
                name : "Neon Edge", desc : "A hard-light cyber axe. The fastest axe there is, and each hit glitches them for a moment.",
                type : "melee", sprite : spr_axe_neon, hold_dist : 1, muzzle_x : 29, muzzle_y : 0,
                support_x : 0, support_y : 0, fire_delay : 11, auto : true, recoil : 0,
                knock : 4, reach : 30, arc : 70, swing_time : 8, pitch : 1.5, shock : 12, trail : make_colour_rgb(255, 80, 200)
            }),
            // Sunbreaker - a golden solar axe: burns them and heals you a little
            solar : kd_weapon_def({
                damage : 26,
                name : "Sunbreaker", desc : "A golden axe with a small sun in it. Hits burn the enemy, and heal you a little.",
                type : "melee", sprite : spr_axe_solar, hold_dist : 1, muzzle_x : 29, muzzle_y : 0,
                support_x : 0, support_y : 0, fire_delay : 30, auto : true, recoil : 0,
                knock : 10, reach : 35, arc : 90, swing_time : 14, pitch : 0.9, burn : 120, lifesteal : 0.12, trail : make_colour_rgb(255, 210, 90)
            }),
            // Golden Tomahawk - thrown: spins out through everything, then flies back to your hand
            tomahawk : kd_weapon_def({
                damage : 17,
                name : "Golden Tomahawk", desc : "Throw it! It spins through walls and every enemy in its way, then comes back to you.",
                kind : "axe", sprite : spr_axe_tomahawk, hold_dist : 1, muzzle_x : 8, muzzle_y : -2, support_x : 3, support_y : 0,
                fire_delay : 30, auto : false, bullet_speed : 6.5, bullet_life : 140, spread : 0, recoil : 2,
                boomerang : true, pierce : 999, knock : 4, colour : c_white, pitch : 0.9
            }),
            // L double helix
            helix : kd_weapon_def({
                damage : 7,
                name : "Hot Path", desc : "Two bullets that weave around each other in a double helix.",
                sprite : spr_gun_laser, hold_dist : 6, muzzle_x : 21, muzzle_y : -4, support_x : 7, support_y : -1,
                fire_delay : 7, auto : true, bullet_speed : 6, bullet_life : 80, spread : 0, recoil : 1,
                pellets : 2, wave : 40, pierce : 1, colour : make_colour_rgb(255, 110, 200), tint : make_colour_rgb(255, 150, 210), pitch : 1.5
            })
        };
    }
    return w;
}

/// slot order: first entry = key 1
/// a weapon's RARITY: 0 Common, 1 Rare, 2 Epic, 3 Legendary (same tiers + colours as gear: kd_gear_rarity).
/// Weapons on the ground glow in it (obj_gun Draw).
function kd_weapon_rarity(_key)
{
    switch (_key)
    {
        case "smg": case "shotgun": case "grapple":                                return 0;
        case "burst": case "sniper": case "ricochet": case "keris": case "grenade": return 1;
        case "laser": case "lightning": case "flame": case "freeze": case "magnet": return 2;
        case "seeker": case "helix":                                                return 1;
        case "cluster": case "disc":                                                return 2;
        case "rocket": case "vortex":                                               return 3;
        case "woodsplitter":                                                        return 0;
        case "ember": case "frost": case "tomahawk":                                return 1;
        case "thunder": case "blood":                                               return 2;
        case "exec":                                                                return 3;
        case "venom": case "neon":                                                  return 2;
        case "void": case "solar":                                                  return 3;
    }
    return 0;
}

function kd_weapon_order()
{
    return ["smg", "shotgun", "sniper", "burst", "ricochet", "keris",
            "laser", "lightning", "flame", "rocket", "grenade", "freeze",
            "magnet", "grapple", "seeker", "cluster", "disc", "vortex", "helix",
            "woodsplitter", "ember", "frost", "thunder", "blood", "exec", "tomahawk", "venom", "void", "neon", "solar"];
}

/// the key for each slot (189 = minus, 187 = equals on most keyboards). Keep the same length as kd_weapon_order.
function kd_weapon_keys()
{
    return [ord("1"), ord("2"), ord("3"), ord("4"), ord("5"), ord("6"),
            ord("7"), ord("8"), ord("9"), ord("0"), 189, 187,
            ord("V"), ord("C"), ord("Y"), ord("U"), ord("O"), ord("P"), ord("L"),
            135, 135, 135, 135, 135, 135, 135, 135, 135, 135, 135];     // (the axes: no key - F24, never pressed - pick them with the wheel / the WEAPONS screen)
}

function kd_weapon_key_labels()
{
    return ["1", "2", "3", "4", "5", "6", "7", "8", "9", "0", "-", "=", "V", "C", "Y", "U", "O", "P", "L", "", "", "", "", "", "", "", "", "", "", ""];
}

/// the weapon you start the game with; every other weapon is found in crates (obj_crate, kd_crate_weapon_drop)
/// the weapons you start with. KD_ALL_WEAPONS true = every weapon from the start (testing);
/// false = only the SMG, the rest are found in crates
#macro KD_ALL_WEAPONS true
function kd_weapon_starters() { return KD_ALL_WEAPONS ? kd_weapon_order() : ["smg"]; }

/// (obj_crate breaking) maybe drop a weapon you have not found yet, floating where the crate was.
/// Pick it up with E (obj_game). Returns true when it dropped one.
#macro KD_CRATE_WEAPON_CHANCE 0.6
function kd_crate_weapon_drop(_x, _y)
{
    if (random(1) >= ((room == rm_duel_tower) ? 0.8 : KD_CRATE_WEAPON_CHANCE)) return false;   // (duel tower: more weapons)
    var _order = kd_weapon_order();
    var _left  = [];
    for (var _i = 0; _i < array_length(_order); _i++)
    {
        var _k = _order[_i];
        if (kd_weapon_owned(_k)) continue;
        var _lying = false;                                            // already lying in the room?
        with (obj_gun) if (!equipped && weapon_key == _k) _lying = true;
        if (!_lying) array_push(_left, _k);
    }
    if (array_length(_left) == 0)
    {
        // you have them all already (KD_ALL_WEAPONS): still drop one - any weapon but the one in your hand
        for (var _i = 0; _i < array_length(_order); _i++)
        {
            var _lying2 = false;
            with (obj_gun) if (!equipped && weapon_key == _order[_i]) _lying2 = true;
            if (_order[_i] != global.kd_weapon && !_lying2) array_push(_left, _order[_i]);
        }
        if (array_length(_left) == 0) return false;
    }
    var _key = _left[irandom(array_length(_left) - 1)];
    var _g = instance_create_depth(_x, _y, -1, obj_gun);
    _g.weapon_key   = _key;
    _g.weapon       = kd_weapon_get(_key);
    _g.sprite_index = _g.weapon.sprite;
    _g.equipped     = false;
    kd_toast("A weapon fell out: " + _g.weapon.name + "   (E to pick up)", make_colour_rgb(255, 214, 90));
    return true;
}

function kd_weapon_get(_key)
{
    var _w = kd_weapons();
    if (variable_struct_exists(_w, _key)) return variable_struct_get(_w, _key);
    return undefined;
}

function kd_weapon_owned(_key)
{
    for (var _i = 0; _i < array_length(global.kd_owned); _i++)
    {
        if (global.kd_owned[_i] == _key) return true;
    }
    return false;
}

/// give a weapon to the player (and remember you own it): creates obj_gun that follows the player
function kd_equip(_owner, _key)
{
    var _wp = kd_weapon_get(_key);
    if (is_undefined(_wp)) return;
    if (!kd_weapon_owned(_key)) array_push(global.kd_owned, _key);
    with (_owner)
    {
        if (instance_exists(gun)) instance_destroy(gun);

        gun = instance_create_depth(x, y, depth - 1, obj_gun);
        gun.owner        = id;
        gun.weapon_key   = _key;
        gun.weapon       = _wp;
        gun.sprite_index = _wp.sprite;
        gun.equipped     = true;

        // the arms (obj_hand) already exist - just give them the weapon to hold
        if (!instance_exists(hand))
        {
            hand = instance_create_depth(x, y, depth - 2, obj_hand);
            hand.owner = id;
        }
        hand.gun = gun;
        if (instance_exists(hand_back)) hand_back.gun = gun;
    }
    global.kd_weapon = _key;
    global.kd_weapon_out = true;
}

/// mouse wheel: next / previous weapon you own
function kd_weapon_cycle(_owner, _dir)
{
    var _order = kd_weapon_order();
    var _n = array_length(_order);
    var _cur = 0;
    for (var _i = 0; _i < _n; _i++) if (_order[_i] == global.kd_weapon) _cur = _i;
    for (var _s = 1; _s < _n; _s++)
    {
        var _k = _order[((_cur + _dir * _s) mod _n + _n) mod _n];
        if (kd_weapon_owned(_k))
        {
            kd_equip(_owner, _k);
            kd_sfx(snd_holster, 0.05);
            return;
        }
    }
}

/// muzzle position of an equipped weapon (runs in obj_gun scope) -> [x, y]
function kd_gun_muzzle()
{
    var _w = weapon;
    return [x + lengthdir_x(_w.muzzle_x, aim_dir) + lengthdir_x(_w.muzzle_y * image_yscale, aim_dir - 90),
            y + lengthdir_y(_w.muzzle_x, aim_dir) + lengthdir_y(_w.muzzle_y * image_yscale, aim_dir - 90)];
}

/// (runs in obj_gun) squash & stretch the weapon: _amt < 0 squashes it along the barrel (a shot),
/// _amt > 0 stretches it out (a swing). It springs back in obj_gun's End Step.
function kd_weapon_punch(_amt)
{
    if (_amt < 0) wsq = min(wsq, 1 + _amt);
    else          wsq = max(wsq, 1 + _amt);
    wsq_v = 0;
}

/// fire one shot (runs in the scope of an equipped obj_gun)
function kd_gun_shoot()
{
    var _w = weapon;
    recoil   = _w.recoil;
    flash    = 3;
    muzzle_k = (_w.kind == "flame") ? 0 : 1;   // the animated muzzle flash (spr_fx_muzzle) starts - obj_gun End Step / Draw
    kd_weapon_punch(-clamp(0.08 + _w.recoil * 0.05, 0.08, 0.38));   // squash: harder kick = flatter
    kick_ang = _w.recoil * 3;                                   // muzzle flips up a little
    if (instance_exists(owner)) kd_recoil_kick(owner, aim_dir, _w.recoil * 0.55);   // shooting down: small hop
    switch (_w.kind)
    {
        case "flame":
            flash = 0; flame_on = KD_FLAME_HOLD;                                      // keeps the fire stream going (obj_gun)
            // the hiss: at most ~4 a second (each sound is a new audio voice - many a second made phones stutter)
            if (!variable_global_exists("kd_flame_snd_t")) global.kd_flame_snd_t = 0;
            if (current_time - global.kd_flame_snd_t > 240) { global.kd_flame_snd_t = current_time; kd_sfx_p(snd_skid, 0.6, 0.1, 0.25); }
            break;   // keeps the fire stream going (obj_gun)
        case "rocket":  kd_sfx_p(snd_dash, 0.6, 0.05, 0.9); kd_shake(4); break;
        case "grenade": kd_sfx_p(snd_jump, 0.6, 0.05, 0.9); break;
        case "ice":     kd_sfx_p(snd_chat_send, 1.6, 0.1, 0.35); break;
        case "axe":     kd_sfx_p(snd_axe_gold, 1, 0.06, 0.6); break;      // the Golden Tomahawk thrown
        default:        kd_sfx_p(snd_shoot, _w.pitch, 0.08, 0.7);
    }
    // camera: shake + a push away from where you aim (bigger guns kick harder)
    if (_w.kind != "flame") kd_shake(clamp(sqrt(_w.damage * _w.pellets) * 0.6, 1, 6));
    kd_cam_kick(aim_dir + 180, clamp(_w.recoil * 0.35, 0.2, 2.5));
    kd_casing_eject(x, y, aim_dir, weapon_key);     // empty shell flies out
    var _m  = kd_gun_muzzle();
    var _mx = _m[0];
    var _my = _m[1];
    if (instance_exists(owner) && owner.object_index == obj_player) kd_net_shot(_mx, _my, aim_dir, weapon_key);   // online KD Lobby
    var _np  = _w.pellets + kd_item_count("multi");                 // item: Multithread
    if (_w.kind == "flame" && KD_LITE) _np = max(1, _np - 1);           // (web build: one flame particle a shot - burning does the damage)
    var _fan = (_w.pellets > 1) ? _w.spread : 5 * (_np - 1);
    for (var _p = 0; _p < _np; _p++)
    {
        var _dir = aim_dir + random_range(-_w.spread, _w.spread);
        var _spd = _w.bullet_speed;
        if (_np > 1)
        {
            // fan the pellets evenly, with a little jitter
            _dir = aim_dir + lerp(-_fan, _fan, _p / (_np - 1)) + random_range(-2, 2);
            _spd = _w.bullet_speed * random_range(0.9, 1.1);
        }
        var _b = instance_create_depth(_mx, _my, depth - 1, obj_bullet);
        _b.direction    = _dir;
        _b.speed        = _spd;
        _b.image_angle  = _dir;
        _b.kind         = _w.kind;
        _b.life         = _w.bullet_life;
        _b.life_max     = _w.bullet_life;
        _b.pierce       = _w.pierce;
        _b.bounces      = _w.bounces;
        _b.knock        = _w.knock;
        _b.damage       = _w.damage;
        _b.blast_damage = _w.blast_damage;
        _b.burn         = _w.burn;
        _b.freeze       = _w.freeze;
        _b.blast        = _w.blast;
        _b.blast_knock  = _w.blast_knock;
        _b.grav         = _w.grav;
        _b.image_blend  = _w.colour;
        _b.image_xscale = _w.bullet_scale;
        _b.image_yscale = _w.bullet_scale;
        _b.homing       = _w.homing;
        _b.split        = _w.split;
        _b.split_damage = _w.split_damage;
        _b.boomerang    = _w.boomerang;
        _b.pull         = _w.pull;
        _b.wave         = _w.wave;
        _b.base_dir     = (_w.wave > 0) ? aim_dir : _dir;
        _b.wave_ph      = _p * 180;
        // run items (Neon Dungeon)
        if (_w.kind == "bullet") _b.bounces += kd_item_count("bouncy");
        _b.pierce       += kd_item_count("bigdata");
        _b.image_xscale *= 1 + 0.4 * kd_item_count("bigdata");
        _b.image_yscale *= 1 + 0.4 * kd_item_count("bigdata");
        _b.ignite        = kd_item_count("fire");
        _b.chill         = kd_item_count("cryo");
    }
    muzzle_x = _mx;
    muzzle_y = _my;
}

/// laser beam: find where it stops and hit everyone on it (runs in obj_gun scope)
function kd_beam_update()
{
    var _w  = weapon;
    var _m  = kd_gun_muzzle();
    var _ex = _m[0];
    var _ey = _m[1];
    var _len = 0;
    while (_len < _w.beam_range)
    {
        _len += 2;
        _ex = _m[0] + lengthdir_x(_len, aim_dir);
        _ey = _m[1] + lengthdir_y(_len, aim_dir);
        if (position_meeting(_ex, _ey, obj_solid)) break;
    }
    beam_x1 = _m[0];
    beam_y1 = _m[1];
    beam_x2 = _ex;
    beam_y2 = _ey;
    recoil  = _w.recoil;
    beam_tick += 1;
    if (beam_tick mod _w.tick == 0)
    {
        if (instance_exists(owner)) kd_recoil_kick(owner, aim_dir, 0.5);
        kd_weapon_punch(-0.07);                                     // a small throb on every beam tick
        var _bx = instance_position(_ex, _ey, obj_item_box);
        if (_bx != noone) kd_box_damage(_bx, _w.damage * 2);
        var _list = ds_list_create();
        var _n = collision_line_list(_m[0], _m[1], _ex, _ey, obj_kd_npc, false, true, _list, false);
        for (var _i = 0; _i < _n; _i++)
        {
            kd_npc_hit(_list[| _i], aim_dir, _w.knock, choose("Ow, that burns!", "Who turned on the laser?!", "Pew pew... OUCH"), _w.damage);
        }
        ds_list_destroy(_list);
        kd_sfx_p(snd_shoot, _w.pitch, 0.05, 0.22);
        kd_vfx_impact(_ex, _ey, aim_dir, false, kd_pal().wall, aim_dir + 180, 100000, 0.4);
    }
}

/// chain lightning (runs in obj_gun scope)
function kd_lightning_fire()
{
    var _w = weapon;
    recoil = _w.recoil;
    flash  = 4;
    kd_weapon_punch(-0.3);
    if (instance_exists(owner)) kd_recoil_kick(owner, aim_dir, 1.6);
    kd_shake(4);
    var _m   = kd_gun_muzzle();
    var _pts = [_m[0], _m[1]];
    var _hit = [];
    var _cx  = _m[0];
    var _cy  = _m[1];
    var _range = _w.beam_range;
    var _cone  = true;      // the first jump must be roughly where you aim
    var _aim   = aim_dir;
    for (var _c = 0; _c < _w.chain; _c++)
    {
        var _best = noone;
        var _bd   = _range;
        with (obj_kd_npc)
        {
            var _tx = x;
            var _ty = y - 13;
            var _d  = point_distance(_cx, _cy, _tx, _ty);
            if (_d > _bd) continue;
            if (_cone && abs(angle_difference(point_direction(_cx, _cy, _tx, _ty), _aim)) > 35) continue;
            var _skip = false;
            for (var _j = 0; _j < array_length(_hit); _j++) if (_hit[_j] == id) _skip = true;
            if (_skip) continue;
            if (collision_line(_cx, _cy, _tx, _ty, obj_solid, false, true) != noone) continue;
            _best = id;
            _bd   = _d;
        }
        if (_best == noone) break;
        array_push(_hit, _best);
        var _dir = point_direction(_cx, _cy, _best.x, _best.y - 13);
        _cx = _best.x;
        _cy = _best.y - 13;
        array_push(_pts, _cx, _cy);
        _best.shock = max(_best.shock, _w.shock);
        kd_npc_hit(_best, _dir, _w.knock, choose("BZZZT!", "My hair!", "Who pushed to prod?!"), _w.damage);
        _range = 90;
        _cone  = false;
    }
    if (array_length(_hit) == 0)
    {
        // nobody in front: the bolt strikes the first wall in front of you
        var _len = 0;
        var _ex = _m[0];
        var _ey = _m[1];
        while (_len < 120)
        {
            _len += 3;
            _ex = _m[0] + lengthdir_x(_len, _aim);
            _ey = _m[1] + lengthdir_y(_len, _aim);
            if (position_meeting(_ex, _ey, obj_solid)) break;
        }
        array_push(_pts, _ex, _ey);
        kd_vfx_impact(_ex, _ey, _aim, false, kd_pal().wall, _aim + 180, 100000, 0.7);
    }
    var _fx = instance_create_depth(0, 0, depth - 2, obj_kd_fx);
    _fx.kind = "bolt";
    _fx.pts  = _pts;
    _fx.life = 14;
    _fx.col  = _w.colour;
    kd_sfx_p(snd_skid, 1.8, 0.1, 0.8);
    kd_sfx_p(snd_shoot, 0.7, 0.05, 0.5);
    global.kd_flash = max(global.kd_flash, 0.08);
}

/// sword hit check during a swing (runs in the scope of an equipped obj_gun)
function kd_sword_hit()
{
    var _w  = weapon;
    var _me = id;
    var _px = owner.x;
    var _py = owner.y - 13;
    with (obj_kd_npc)
    {
        var _cx = x;
        var _cy = y - 13;
        if (point_distance(_px, _py, _cx, _cy) > _w.reach + 6) continue;
        if (abs(angle_difference(point_direction(_px, _py, _cx, _cy), _me.aim_dir)) > _w.arc + 20) continue;
        var _seen = false;
        for (var _i = 0; _i < array_length(_me.swing_hit); _i++) if (_me.swing_hit[_i] == id) _seen = true;
        if (_seen) continue;
        array_push(_me.swing_hit, id);
        var _dmg = _w.damage;
        if (_w.execute > 0 && hp <= hp_max * _w.execute) _dmg *= 3;   // Executioner: finish off the weak
        var _hp0 = hp;
        kd_npc_hit(id, _me.aim_dir, _w.knock, choose("Hey, that's sharp!", "Whoa, a keris!", "Easy there, pendekar!", "Not the face!"), _dmg);
        kd_vfx_impact(_cx, _cy, _me.aim_dir, false, -1, 0, y, 0.8);
        kd_shake((_w.execute > 0) ? 6 : 3);
        // AXE extras
        if (_w.burn > 0 && freeze <= 0) burn = max(burn, _w.burn);
        if (_w.freeze > 0) { freeze = max(freeze, _w.freeze); burn = 0; }
        if (_w.shock > 0) shock = max(shock, _w.shock);
        if (_w.lifesteal > 0 && instance_exists(_me.owner) && variable_instance_exists(_me.owner, "hp_max"))
        {
            var _heal = max(1, round(max(0, _hp0 - hp) * _w.lifesteal));
            with (_me.owner) hp = min(hp_max, hp + _heal);
        }
        if (_w.spark > 0) kd_axe_spark(id, _me, _w);
    }
    // item boxes in reach get slashed too
    with (obj_item_box)
    {
        if (point_distance(_px, _py, x + 8, y + 8) > _w.reach + 10) continue;
        if (abs(angle_difference(point_direction(_px, _py, x + 8, y + 8), _me.aim_dir)) > _w.arc + 20) continue;
        var _hit_before = false;
        for (var _j = 0; _j < array_length(_me.swing_hit); _j++) if (_me.swing_hit[_j] == id) _hit_before = true;
        if (_hit_before) continue;
        array_push(_me.swing_hit, id);
        kd_box_damage(id, _w.damage * _w.crate_mult);
    }
}

/// how a person reacts to being hit: loses health, white flash, pushed back, says something
/// (Thunderclap) the hit on _src arcs to up to _w.spark more enemies nearby: half damage + stun, with a bolt drawn to each
function kd_axe_spark(_src, _me, _w)
{
    var _n = 0, _sx = _src.x, _sy = _src.y - 13, _pts = [];
    with (obj_kd_npc)
    {
        if (_n >= _w.spark || id == _src || ko > 0 || hp <= 0) continue;
        if (point_distance(_sx, _sy, x, y - 13) > 72) continue;
        var _seen = false;
        for (var _i = 0; _i < array_length(_me.swing_hit); _i++) if (_me.swing_hit[_i] == id) _seen = true;
        if (_seen) continue;
        array_push(_me.swing_hit, id);
        kd_npc_hit(id, point_direction(_sx, _sy, x, y), 2, "", ceil(_w.damage / 2));
        shock = max(shock, _w.shock);
        var _fx = instance_create_depth(0, 0, -30, obj_kd_fx);
        _fx.kind = "bolt"; _fx.pts = [_sx, _sy, x, y - 13]; _fx.life = 12; _fx.col = _w.colour;
        _n += 1;
    }
    if (_n > 0) kd_sfx_p(snd_skid, 1.8, 0.1, 0.6);
}

function kd_npc_hit(_npc, _dir, _knock, _say, _dmg)
{
    if (is_undefined(_dmg)) _dmg = 0;
    if (_npc.ko > 0) return;
    kd_npc_damage(_npc, _dmg);
    if (_dmg > 0) kd_hit_fx(_npc, _dir);          // the hit slash (spr_hit_enemy_effect)
    with (_npc)
    {
        hit_flash = 8;
        if (_knock != 0)
        {
            var _kx = lengthdir_x(_knock, _dir);
            if (!place_meeting(x + _kx, y, obj_solid)) x += _kx;
        }
        if (bubble_timer <= 0 && _say != "")
        {
            bubble_text  = _say;
            bubble_timer = 90;
        }
    }
    kd_sfx(snd_hit, 0.1, 0.7);
}

/// explosion: damages and pushes everyone in the radius away, pops them into the air
function kd_explode(_x, _y, _r, _knock, _dmg)
{
    if (is_undefined(_dmg)) _dmg = 40;
    _r *= kd_blast_mult();                       // skill: Big Bang
    with (obj_kd_npc)
    {
        var _d = point_distance(_x, _y, x, y - 13);
        if (_d > _r) continue;
        var _f   = 1 - _d / _r;
        kd_npc_damage(id, round(_dmg * (0.4 + 0.6 * _f)));
        if (ko > 0) continue;
        var _dir = point_direction(_x, _y, x, y - 13);
        hit_flash = 12;
        var _flies = (hp > 0);
        if (object_index == obj_enemy) _flies = _flies && !flying && kind != "boss";
        if (object_index == obj_robot_boss) _flies = false;          // too heavy to throw
        if (_flies) kd_tumble_start(_x, _y, _f);                     // thrown into the air (blast tumble)
        else
        {
            var _kx = lengthdir_x(_knock * (0.4 + 0.6 * _f), _dir);
            var _i = 0;
            while (_i < abs(_kx) && !place_meeting(x + sign(_kx), y, obj_solid)) { x += sign(_kx); _i += 1; }
            vsp = -2 - 2 * _f;
        }
        if (_f > 0.45 && freeze <= 0) burn = max(burn, 120);   // close to the blast: on fire
        if (bubble_timer <= 0)
        {
            bubble_text  = choose("WHOA!", "Merge conflict!!", "My ears!", "Not in the lab!");
            bubble_timer = 90;
        }
    }
    // item boxes in the blast break open
    with (obj_item_box) if (point_distance(_x, _y, x + 8, y + 8) < _r + 8) kd_box_damage(id, _dmg);
    // you get hurt too if you stand too close (half damage)
    with (obj_player)
    {
        var _pd = point_distance(_x, _y, x, y - 13);
        if (_pd <= _r)
        {
            var _shielded = kd_shield_up(shield_fx);
            var _px0 = x, _py0 = y;
            kd_player_damage(round(_dmg * 0.5 * (0.4 + 0.6 * (1 - _pd / _r))), _x, _y);
            if (!_shielded && x == _px0 && y == _py0 && mode == "normal") kd_tumble_start(_x, _y, 1 - _pd / _r);
        }
    }
    kd_vfx_impact(_x, _y, 90, false, -1, 0, 100000, 1.8);    // impact.ts burst
    kd_explosion_sprite(_x, _y, _r);                          // the explosion pack animation (below)
    repeat (6)
    {
        var _s = instance_create_depth(_x + random_range(-_r * 0.4, _r * 0.4), _y + random_range(-_r * 0.3, _r * 0.2), -49, obj_kd_fx);
        _s.kind = "smoke";
        _s.life = irandom_range(30, 50);
        _s.r    = random_range(4, 8);
    }
    kd_shake(10);
    global.kd_flash = max(global.kd_flash, 0.18);
    kd_sfx_p(snd_land, 0.45, 0.05, 1);
    kd_sfx_p(snd_hit, 0.5, 0.05, 0.9);
}

/// the explosion pack animation for a blast of radius _r at (_x, _y), played once with kd_sprfx (scr_kd_hitfx)
///   on / near the ground: a fireball (spr_explosion_1c) or, for big blasts (rocket, Big Bang), a mushroom
///                         cloud with a shock ring (spr_explosion_1d), standing on the floor
///   in the air:           a burst with rays (spr_explosion_1g) over a fire ring (spr_explosion_1b)
///   always:               a white flash in the middle (spr_explosion_1f)
/// The sprites are sized to the blast radius. Other sprites in the pack: spr_explosion_1a (tiny), 1e (huge).
function kd_explosion_sprite(_x, _y, _r)
{
    // find the floor just under the blast
    var _gy = -1;
    for (var _k = 0; _k <= 14; _k += 2)
    {
        if (position_meeting(_x, _y + _k, obj_solid)) { _gy = _y + _k; break; }
    }
    // step back up to the top of the floor
    if (_gy >= 0) while (_gy > _y - 14 && position_meeting(_x, _gy - 1, obj_solid)) _gy -= 1;

    if (_gy >= 0)
    {
        var _big = (_r >= 40);
        var _spr = _big ? spr_explosion_1d : spr_explosion_1c;
        var _w   = _big ? 125 : 126;                                    // visible width of the art
        kd_sprfx(_spr, _x, _gy, 0, _r * (_big ? 2.6 : 2.3) / _w);
    }
    else
    {
        kd_sprfx(spr_explosion_1b, _x, _y, irandom(3) * 90, _r * 2.2 / 62);
        kd_sprfx(spr_explosion_1g, _x, _y, choose(0, 90, 180, 270), _r * 2.4 / 37);
    }
    var _fl = kd_sprfx(spr_explosion_1f, _x, _y, 0, _r * 0.9 / 46);    // the flash, behind the fire
    _fl.depth = -55;
}

// ---------------- people: burning / frozen / shocked ----------------

/// call in the NPC Step (after the wander logic, before gravity)
function kd_npc_status_step()
{
    if (ko > 0)
    {
        // knocked out: lie still, then get back up with full health
        ko -= 1;
        walking = false;
        anim_t -= 1;
        if (ko == 0)
        {
            hp = hp_max;
            kd_vfx_heal(id);
            bubble_text  = choose("Back to work!", "Rebooted. Where was I?", "OK, I'm good.");
            bubble_timer = 90;
        }
        return;
    }
    if (burn > 0)
    {
        burn -= 1;
        walking    = true;              // run around in a panic
        move_speed = 1.6;
        if (burn mod 25 == 0) { if (irandom(2) == 0) facing = -facing; hit_flash = 3; }
        if (burn mod 10 == 0) kd_npc_damage(id, 2);
        if (burn mod 40 == 0 && bubble_timer <= 0)
        {
            bubble_text  = choose("Hot hot hot!", "PANAS!!", "Who deployed fire?!", "Water! Water!");
            bubble_timer = 60;
        }
        if (!instance_exists(fire_fx)) fire_fx = kd_vfx_fire(id);     // fire.ts
        if (burn == 0) { move_speed = base_speed; walking = false; }
    }
    if (freeze > 0)
    {
        freeze -= 1;
        burn       = 0;
        move_speed = base_speed;
        walking    = false;
        anim_t    -= 1;                 // frozen in one pose
        if (freeze == 0 && bubble_timer <= 0)
        {
            bubble_text  = choose("Brrr...", "Who set the aircond to -20?", "I can feel my hands again");
            bubble_timer = 70;
        }
    }
    if (shock > 0)
    {
        shock  -= 1;
        walking = false;
    }
}

/// call in the NPC Draw, after the body is drawn
/// (npc) drawn as a person (kd_draw + look)? Not the sprite enemies like the spider walker.
function kd_npc_is_person() { return !(object_index == obj_enemy && (kind == "walker" || kind == "copter" || kind == "robot")); }   // (the robots are sprites, not people)

function kd_npc_status_draw(_st, _fr)
{
    if (ko > 0)
    {
        // knocked out: greyed out + floating "z z"
        if (kd_npc_is_person())
        {
            gpu_set_fog(true, make_colour_rgb(60, 64, 76), 0, 1);
            kd_draw(x, y, facing, _st, _fr, look, 1, c_white, 0.45, false);
            gpu_set_fog(false, c_white, 0, 0);
        }
        var _zt = (current_time / 400) mod 2;
        draw_set_colour(c_white);
        draw_text_transformed(x + 6, y - 36 - _zt * 4, "z", 0.35, 0.35, 0);
        draw_text_transformed(x + 10, y - 44 - _zt * 4, "Z", 0.45, 0.45, 0);
        return;
    }
    if (freeze > 0)
    {
        // icy tint + a block of ice
        if (kd_npc_is_person())
        {
            gpu_set_fog(true, make_colour_rgb(150, 220, 255), 0, 1);
            kd_draw(x, y, facing, _st, _fr, look, 1, c_white, 0.55, false);
            gpu_set_fog(false, c_white, 0, 0);
        }
        // encased in the ice crystal (spr_freeze_ice, origin at its bottom centre = the feet), see-through so the
        // frozen person shows inside; it shrinks a little in the last half second as it melts
        // drawn solid in its own colours, a bit bigger than the character (1.25x)
        var _ms = 1.25 * ((freeze < 30) ? lerp(0.8, 1, freeze / 30) : 1);
        draw_sprite_ext(spr_freeze_ice, 0, x, y + 1, _ms, _ms, 0, c_white, 1);
    }
    if (shock > 0)
    {
        // little sparks crawling over the body
        draw_set_colour(make_colour_rgb(150, 220, 255));
        repeat (3)
        {
            var _a  = random(360);
            var _r  = random_range(4, 10);
            var _sx = x + lengthdir_x(_r, _a);
            var _sy = y - 13 + lengthdir_y(_r * 1.4, _a);
            draw_line(_sx, _sy, _sx + random_range(-4, 4), _sy + random_range(-4, 4));
        }
        draw_set_colour(c_white);
    }
    // burning is drawn by the fire effect (kd_vfx_fire)

}

// ================================================================ bullet casings
// Guns throw out an empty shell that bounces and lies on the ground for a while.
// obj_game: End Step -> kd_casings_step()   Draw -> kd_casings_draw()   (the list is emptied on Room Start)
#macro KD_CASING_LIFE 600       // steps a casing stays (10 s)
#macro KD_CASING_MAX  120       // most casings at once (the oldest goes first)
global.kd_casings = [];

/// which casing a weapon drops: "brass", "long" (rifle), "shell" (shotgun) or "" (none)
function kd_casing_kind(_key)
{
    switch (_key)
    {
        case "smg": case "burst": return "brass";
        case "sniper":            return "long";
        case "shotgun":           return "shell";
    }
    return "";
}

function kd_casing_eject(_x, _y, _aim, _key)
{
    var _kind = kd_casing_kind(_key);
    if (_kind == "") return;
    var _back = (lengthdir_x(1, _aim) >= 0) ? -1 : 1;             // out the side, away from where you aim
    array_push(global.kd_casings, {
        kind : _kind, x : _x, y : _y - 2,
        hsp : _back * random_range(0.6, 1.5), vsp : -random_range(1.6, 2.6),
        ang : random(360), spin : random_range(14, 30) * _back,
        life : KD_CASING_LIFE + irandom(120), rest : false, bounces : 0
    });
    if (array_length(global.kd_casings) > KD_CASING_MAX) array_delete(global.kd_casings, 0, 1);
}

function kd_casing_solid(_x, _y) { return position_meeting(_x, _y, obj_solid); }

function kd_casings_step()
{
    if (!variable_global_exists("kd_casings")) global.kd_casings = [];
    for (var _i = array_length(global.kd_casings) - 1; _i >= 0; _i--)
    {
        var _c = global.kd_casings[_i];
        _c.life -= 1;
        if (_c.life <= 0 || _c.y > room_height + 20) { array_delete(global.kd_casings, _i, 1); continue; }
        if (_c.rest) continue;
        _c.vsp = min(_c.vsp + 0.18, 4);
        if (kd_casing_solid(_c.x + _c.hsp, _c.y)) _c.hsp *= -0.45;
        _c.x += _c.hsp;
        if (_c.vsp > 0 && kd_casing_solid(_c.x, _c.y + _c.vsp + 0.5))
        {
            var _n = 0;
            while (!kd_casing_solid(_c.x, _c.y + 1) && _n < 8) { _c.y += 1; _n += 1; }      // land on top
            _c.bounces += 1;
            if (_c.bounces == 1) kd_sfx_p(snd_holster, 2.2 + random(0.4), 0, 0.12);           // tink
            if (abs(_c.vsp) < 1 || _c.bounces >= 3)
            {
                _c.rest = true; _c.vsp = 0; _c.hsp = 0;
                _c.ang = round(_c.ang / 180) * 180 + random_range(-12, 12);                  // lies flat-ish
            }
            else { _c.vsp *= -0.38; _c.hsp *= 0.55; _c.spin *= 0.5; }
        }
        else _c.y += _c.vsp;
        if (!_c.rest) _c.ang += _c.spin;
    }
}

/// a small rotated rectangle: centre (_cx, _cy), from _x1.._x2 / _y1.._y2 around it, turned _ang degrees
function kd_quad(_cx, _cy, _x1, _y1, _x2, _y2, _ang, _col, _a)
{
    var _ca = dcos(_ang), _sa = -dsin(_ang);
    draw_primitive_begin(pr_trianglestrip);
    draw_vertex_colour(_cx + _x1 * _ca - _y1 * _sa, _cy + _x1 * _sa + _y1 * _ca, _col, _a);
    draw_vertex_colour(_cx + _x2 * _ca - _y1 * _sa, _cy + _x2 * _sa + _y1 * _ca, _col, _a);
    draw_vertex_colour(_cx + _x1 * _ca - _y2 * _sa, _cy + _x1 * _sa + _y2 * _ca, _col, _a);
    draw_vertex_colour(_cx + _x2 * _ca - _y2 * _sa, _cy + _x2 * _sa + _y2 * _ca, _col, _a);
    draw_primitive_end();
}

function kd_casings_draw()
{
    if (!variable_global_exists("kd_casings")) return;
    for (var _i = 0; _i < array_length(global.kd_casings); _i++)
    {
        var _c = global.kd_casings[_i];
        var _a = min(1, _c.life / 60);
        var _cy = _c.y - 0.6;
        if (_c.kind == "shell")
        {
            kd_quad(_c.x, _cy, -1.5, -0.7, 0.7, 0.7, _c.ang, make_colour_rgb(200, 48, 60), _a);      // red body
            kd_quad(_c.x, _cy, 0.7, -0.7, 1.6, 0.7, _c.ang, make_colour_rgb(232, 184, 74), _a);      // brass base
        }
        else
        {
            var _h = (_c.kind == "long") ? 1.6 : 1;
            kd_quad(_c.x, _cy, -_h, -0.5, _h, 0.5, _c.ang, make_colour_rgb(217, 166, 58), _a);
            kd_quad(_c.x, _cy, -_h, -0.5, _h, -0.1, _c.ang, make_colour_rgb(255, 224, 138), _a);    // shine
            kd_quad(_c.x, _cy, _h - 0.5, -0.5, _h, 0.5, _c.ang, make_colour_rgb(138, 95, 28), _a);  // rim
        }
    }
}

// ================================================================ blast tumble
// An explosion throws a character (player, NPC, ground enemy) up into the air spinning almost a full turn.
// They land, topple over, lie on the ground for a moment, then get back up. No control while it plays.
// Step:  if (kd_tumbling(id)) { kd_tumble_step(); ... exit; }
// Draw:  var _tm = kd_tumble_draw_begin(id);  ...draw the character...  if (_tm) kd_tumble_draw_end();
#macro KD_TUMBLE_GRAV  0.25     // gravity while flying
#macro KD_TUMBLE_SPIN  340      // degrees turned in the air (almost a full flip)
#macro KD_TUMBLE_DOWN  45       // steps lying on the ground (0.75 s)
#macro KD_TUMBLE_UP    20       // steps to get back up
#macro KD_TUMBLE_DIR   -1       // spin direction on screen: -1 or 1 (flip it if the spin looks backwards)
global.kd_tumble_no_shadow = false;

function kd_tumbling(_i)
{
    return instance_exists(_i) && variable_instance_exists(_i, "tumble") && is_struct(_i.tumble);
}

/// (runs as the character) start flying away from the blast at (_sx, _sy); _f = 0 (edge of the blast) .. 1 (on top)
function kd_tumble_start(_sx, _sy, _f)
{
    if (kd_tumbling(id) && tumble.phase == "air") return;
    var _dir = sign(x - _sx);
    if (_dir == 0) _dir = -facing;
    if (_dir == 0) _dir = 1;
    var _vsp = -(3.4 + 2.4 * _f);
    var _air = max(20, -2 * _vsp / KD_TUMBLE_GRAV);            // about how long the flight takes
    var _s = 1;
    if (variable_instance_exists(id, "scale")) _s = scale;
    tumble = { phase : "air", t : 0, hsp : _dir * (1 + 1.8 * _f), vsp : _vsp, ang : 0, sd : _dir,
               spin : KD_TUMBLE_SPIN / _air, a0 : 0, len : 10, h : 13 * _s, s : _s };
    vsp = 0;
    if (variable_instance_exists(id, "hsp")) hsp = 0;
}

/// (runs as the character) one step of flying / falling over / lying / getting up
function kd_tumble_step()
{
    var _T = tumble;
    _T.t += 1;
    if (_T.phase == "air")
    {
        _T.vsp = min(_T.vsp + KD_TUMBLE_GRAV, 5);
        if (place_meeting(x + _T.hsp, y, obj_solid)) _T.hsp *= -0.4; else x += _T.hsp;
        if (place_meeting(x, y + _T.vsp, obj_solid))
        {
            var _g = 20;
            while (!place_meeting(x, y + sign(_T.vsp), obj_solid) && _g > 0) { y += sign(_T.vsp); _g -= 1; }
            if (_T.vsp > 0)                                         // landed: topple over the rest of the way
            {
                _T.phase = "fall";
                _T.t     = 0;
                _T.a0    = _T.ang;
                _T.len   = clamp(round((450 - _T.ang) / 14), 8, 22);
                kd_shake((object_index == obj_player) ? 4 : 2);
                kd_sfx_p(snd_land, 0.8, 0.05, 0.7);
                kd_land_fx(x, y, 1);                                     // landing smoke (scr_kd_hitfx)
            }
            _T.vsp = 0;
        }
        else y += _T.vsp;
        if (_T.phase == "air") _T.ang = min(_T.ang + _T.spin, KD_TUMBLE_SPIN);
    }
    else
    {
        _T.hsp *= 0.82;                                             // skid along the floor
        if (abs(_T.hsp) > 0.05 && !place_meeting(x + _T.hsp, y, obj_solid)) x += _T.hsp;
        if (!place_meeting(x, y + 1, obj_solid))
        {
            _T.vsp = min(_T.vsp + KD_TUMBLE_GRAV, 5);
            if (!place_meeting(x, y + _T.vsp, obj_solid)) y += _T.vsp; else _T.vsp = 0;
        }
        if (_T.phase == "fall")
        {
            var _k = min(1, _T.t / _T.len);
            _T.ang = lerp(_T.a0, 450, _k * _k);                     // speeds up as it falls
            if (_k >= 1) { _T.phase = "down"; _T.t = 0; kd_sfx_p(snd_land, 0.6, 0.05, 0.5); }
        }
        else if (_T.phase == "down")
        {
            _T.ang = 450;
            if (_T.t >= KD_TUMBLE_DOWN) { _T.phase = "up"; _T.t = 0; }
        }
        else
        {
            var _k2 = min(1, _T.t / KD_TUMBLE_UP);
            _T.ang = lerp(450, 360, 1 - (1 - _k2) * (1 - _k2));      // pushes up, slows as it straightens
            if (_k2 >= 1) { tumble = undefined; x = clamp(x, 8, room_width - 8); return; }
        }
    }
    x = clamp(x, 8, room_width - 8);
}

/// turn the drawing of instance _i by its tumble (spins round the body centre in the air, round the feet on the
/// ground). Returns true when it changed the matrix: then call kd_tumble_draw_end() after drawing.
function kd_tumble_draw_begin(_i)
{
    if (!kd_tumbling(_i)) return false;
    var _T = _i.tumble;
    var _a = _T.ang * _T.sd;
    var _k = 1;                                                     // 1 = pivot at the body centre, 0 = at the feet
    if (_T.phase == "fall") _k = 1 - min(1, _T.t / _T.len);
    else if (_T.phase != "air") _k = 0;
    var _px = _i.x;
    var _py = _i.y - _T.h * _k;
    var _lift = abs(dsin(_a)) * 5 * _T.s * (1 - _k);
    if (_T.phase != "air")                                          // a shadow under the body on the ground
    {
        draw_set_alpha(0.25);
        draw_set_colour(c_black);
        draw_ellipse(_i.x - 9, _i.y - 2, _i.x + 9, _i.y + 1, false);
        draw_set_alpha(1);
        draw_set_colour(c_white);
    }
    var _m = matrix_multiply(matrix_build(-_px, -_py, 0, 0, 0, 0, 1, 1, 1), matrix_build(0, 0, 0, 0, 0, _a * KD_TUMBLE_DIR, 1, 1, 1));
    _m = matrix_multiply(_m, matrix_build(_px, _py - _lift, 0, 0, 0, 0, 1, 1, 1));
    matrix_set(matrix_world, _m);
    global.kd_tumble_no_shadow = true;
    return true;
}

function kd_tumble_draw_end()
{
    matrix_set(matrix_world, matrix_build_identity());
    global.kd_tumble_no_shadow = false;
}

/// SQUASH & STRETCH: scale the drawing of instance _i (the player) round its feet by its sq_x / sq_y
/// (set in obj_player's Step: tall + thin on a jump, short + wide on a landing). obj_player, obj_hand and
/// obj_gun all call this with the player, so the body, arms and gun squash together.
/// Returns true when it changed the matrix: then call kd_squash_draw_end() after drawing.
function kd_squash_draw_begin(_i)
{
    if (!instance_exists(_i) || !variable_instance_exists(_i, "sq_y")) return false;
    if (kd_tumbling(_i)) return false;                             // the tumble already turns the drawing
    if (abs(_i.sq_x - 1) < 0.01 && abs(_i.sq_y - 1) < 0.01) return false;
    var _px = _i.x, _py = _i.y;
    var _m = matrix_multiply(matrix_build(-_px, -_py, 0, 0, 0, 0, 1, 1, 1), matrix_build(0, 0, 0, 0, 0, 0, _i.sq_x, _i.sq_y, 1));
    _m = matrix_multiply(_m, matrix_build(_px, _py, 0, 0, 0, 0, 1, 1, 1));
    matrix_set(matrix_world, _m);
    return true;
}

function kd_squash_draw_end()
{
    matrix_set(matrix_world, matrix_build_identity());
}
