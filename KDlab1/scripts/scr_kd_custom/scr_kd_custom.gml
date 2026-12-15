/// KD CHARACTER CUSTOMISATION
/// A "look" is a struct of 8 numbers - one per slot - so it is tiny, easy to save and to copy:
///   hair, hair_col, face, skin, top, top_col, bottom, bottom_col
/// Every slot points at ONE sprite and the colour / skin is just the frame number (see scr_kd_character -> kd_draw).
/// ADD A NEW STYLE: draw it on the 32x32 template, import it as a sprite with one frame per colour
/// (same order as the colour list), then add its name + sprite to the lists below.

/// _acc / _acc_col (optional): the face accessory (0 = none, 1 = oni mask ...) and its tint
function kd_look_make(_hair, _hair_col, _face, _skin, _top, _top_col, _bottom, _bottom_col, _acc = 0, _acc_col = 0)
{
    return { hair : _hair, hair_col : _hair_col, face : _face, skin : _skin,
             top : _top, top_col : _top_col, bottom : _bottom, bottom_col : _bottom_col,
             acc : _acc, acc_col : _acc_col };
}

/// a look with a hand type (+ glow colour): Maya's cyber arm
function kd_look_hand(_l, _hand, _col) { _l.hand = _hand; _l.hand_col = _col; return _l; }

function kd_look_copy(_l)
{
    var _a  = variable_struct_exists(_l, "acc") ? _l.acc : 0;            // older looks have no accessory
    var _ac = variable_struct_exists(_l, "acc_col") ? _l.acc_col : 0;
    var _n  = kd_look_make(_l.hair, _l.hair_col, _l.face, _l.skin, _l.top, _l.top_col, _l.bottom, _l.bottom_col, _a, _ac);
    // the head gear slot (scr_kd_gear): acc2 / acc2_col
    _n.acc2     = variable_struct_exists(_l, "acc2") ? _l.acc2 : 0;
    _n.acc2_col = variable_struct_exists(_l, "acc2_col") ? _l.acc2_col : 0;
    // hand type + its glow colour (older looks: normal hands)
    _n.hand     = variable_struct_exists(_l, "hand") ? _l.hand : 0;
    _n.hand_col = variable_struct_exists(_l, "hand_col") ? _l.hand_col : 0;
    // the BACK item (tail / wings / backpack / cape ... - kd_draw_back) + its tint (older looks: none)
    _n.back     = variable_struct_exists(_l, "back") ? _l.back : 0;
    _n.back_col = variable_struct_exists(_l, "back_col") ? _l.back_col : 0;
    return _n;
}

function kd_custom_data()
{
    static d = undefined;
    if (is_undefined(d))
    {
        d = {
        hair_names      : ["Messy", "Long + bunga raya", "Tudung", "Spiky + headphones", "Curly", "Bob cut", "Songkok", "Kopiah", "Hijab 2", "Pigtails", "Long side", "Short fringe", "Shaggy",
                           "Mohawk", "Afro", "Top bun", "Buzz cut", "Middle part", "Spiky", "Long straight", "Braid", "Layered", "Short wavy"],
        hair_spr        : [spr_cz_hair_0, spr_cz_hair_1, spr_cz_hair_2, spr_cz_hair_3, spr_cz_hair_4, spr_cz_hair_5, spr_cz_hair_6, spr_cz_hair_7, spr_cz_hair_8, spr_cz_hair_9, spr_cz_hair_10, spr_cz_hair_11, spr_cz_hair_12,
                           spr_cz_hair_13, spr_cz_hair_14, spr_cz_hair_15, spr_cz_hair_16, spr_cz_hair_17, spr_cz_hair_18, spr_cz_hair_19, spr_cz_hair_20, spr_cz_hair_21, spr_cz_hair_22],
        hair_back_spr   : [-1, spr_cz_hairback_1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,   -1, -1, -1, -1, -1, -1, -1, -1, -1, -1],
        // cloth physics (scr_kd_character, kd_draw_skew): the first row that swings, -1 = it does not swing
        hair_swing      : [-1, -1, 18, -1, -1, -1, -1, -1, 18, 4, 10, -1, 8,   -1, -1, -1, -1, -1, -1, 10, 10, 10, -1],     // (long straight + braid swing below the neck)
        // only these columns swing (-1 = the whole width): Pigtails = just the two tails, not the fringe
        hair_swing_cols : [-1, -1, -1, -1, -1, -1, -1, -1, -1, [[0, 9], [19, 31]], -1, -1, -1,   -1, -1, -1, -1, -1, -1, -1, -1, -1, -1],
        hair_swing_amp  : [1, 1, 1, 1, 1, 1, 1, 1, 1, 0.7, 1, 1, 0.6,   1, 1, 1, 1, 1, 1, 0.8, 0.7, 0.7, 1],      // how hard it swings (pigtails: subtle)
        // columns drawn BEHIND the head instead of over the face (-1 = none): the Pigtails' right tail
        hair_back_cols  : [-1, -1, -1, -1, -1, -1, -1, -1, -1, [22, 31], -1, -1, -1,   -1, -1, -1, -1, -1, -1, -1, -1, -1, -1],      // (pigtails swing from row 7 down)      // the tudung / hijab drape under the chin
        hair_back_swing : [-1, 12, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,   -1, -1, -1, -1, -1, -1, -1, -1, -1, -1],      // long hair, from the neck down
        // a separate BANG drawn over the forehead that swings on its own (-1 = none), and the row it hangs from
        hair_bang_spr   : [-1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, spr_cz_hairbang_21, -1],
        hair_bang_swing : [-1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, 4, -1],
        hair_col_names  : ["Navy", "Dark brown", "Teal", "Black", "Espresso", "Pink", "Blonde", "Auburn", "Silver", "Lilac"],
        hair_cols       : [make_colour_rgb(34, 32, 52), make_colour_rgb(64, 38, 42), make_colour_rgb(46, 134, 136), make_colour_rgb(42, 42, 56), make_colour_rgb(50, 34, 30), make_colour_rgb(212, 90, 158), make_colour_rgb(214, 170, 80), make_colour_rgb(160, 62, 40), make_colour_rgb(190, 192, 204), make_colour_rgb(150, 120, 200)],
        face_names      : ["Bold", "Soft", "Glasses", "Focused", "Bearded", "Edgy",
                           "Happy", "Sleepy", "Angry", "Surprised", "Wink", "Cool", "Teary", "Starry", "Robot eyes", "Freckles", "Scar", "Moustache", "Tired", "Lovestruck", "Determined"],
        face_spr        : [spr_cz_face_0, spr_cz_face_1, spr_cz_face_2, spr_cz_face_3, spr_cz_face_4, spr_cz_face_5,
                           spr_cz_face_6, spr_cz_face_7, spr_cz_face_8, spr_cz_face_9, spr_cz_face_10, spr_cz_face_11, spr_cz_face_12, spr_cz_face_13,
                           spr_cz_face_14, spr_cz_face_15, spr_cz_face_16, spr_cz_face_17, spr_cz_face_18, spr_cz_face_19, spr_cz_face_20],
        skin_names      : ["Porcelain", "Light", "Warm", "Tan", "Brown", "Deep"],
        skin_cols       : [make_colour_rgb(252, 218, 184), make_colour_rgb(254, 199, 156), make_colour_rgb(238, 188, 148), make_colour_rgb(206, 148, 108), make_colour_rgb(156, 100, 70), make_colour_rgb(112, 70, 50)],
        top_names       : ["Open jacket", "Baju kurung", "Blouse", "Hoodie", "T-shirt", "Tech hoodie", "Baju Melayu", "Batik shirt",
                           "Kimono", "Hanbok", "Qipao", "Kurta", "Dashiki", "Poncho", "Lederhosen", "Sari", "Kebaya", "Jubah",
                           "Fur coat", "Mafia suit", "Leather jacket", "Varsity jacket", "Samurai armour", "Dark armour", "Galaxy coat", "Cyber suit", "Ejen Ali suit"],
        top_spr         : [spr_cz_top_0, spr_cz_top_1, spr_cz_top_2, spr_cz_top_3, spr_cz_top_4, spr_cz_top_5, spr_cz_top_6, spr_cz_top_7,
                           spr_cz_top_8, spr_cz_top_9, spr_cz_top_10, spr_cz_top_11, spr_cz_top_12, spr_cz_top_13, spr_cz_top_14, spr_cz_top_15,
                           spr_cz_top_16, spr_cz_top_17, spr_cz_top_18, spr_cz_top_19, spr_cz_top_20, spr_cz_top_21, spr_cz_top_22, spr_cz_top_23, spr_cz_top_24, spr_cz_top_25, spr_cz_top_26],
        top_short       : [false, false, false, false, true, false, false, true,
                           false, false, false, false, true, false, false, false, false, false, false, false, false, false, false, false, false, false, false],   // (dashiki: short sleeves)
        // a fixed sleeve colour for the hands (-1 = the top colour / skin for short sleeves, as before) - the armour's dark plate
        top_sleeve      : [-1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, make_colour_rgb(34, 38, 56), make_colour_rgb(16, 24, 48), make_colour_rgb(171, 143, 184), make_colour_rgb(99, 115, 130)],
        top_col_names   : ["Forest", "Rose", "Cream", "White", "Mustard", "Black", "Teal", "Navy", "Red", "Purple"],
        top_cols        : [make_colour_rgb(75, 105, 47), make_colour_rgb(196, 82, 116), make_colour_rgb(236, 228, 210), make_colour_rgb(214, 218, 228), make_colour_rgb(212, 158, 44), make_colour_rgb(40, 38, 54), make_colour_rgb(46, 134, 136), make_colour_rgb(44, 52, 96), make_colour_rgb(180, 46, 56), make_colour_rgb(112, 62, 170)],
        bottom_names    : ["Trousers", "Songket skirt", "Long skirt", "Samping", "Kain pelikat",
                           "Shorts + sandals", "Sneakers", "Combat boots", "Rain boots", "Striped socks", "Cargo pants", "Joggers",
                           "Pleated skirt", "Tutu", "Kilt", "Hakama", "Batik sarong", "Denim skirt", "Dungarees", "Cyber belt", "Cyber boots", "Ejen Ali suit"],
        skirt_spr       : [-1, spr_cz_skirt_1, spr_cz_skirt_2, spr_cz_skirt_3, spr_cz_skirt_4,
                           -1, -1, -1, -1, -1, -1, -1,
                           spr_cz_bot_8, spr_cz_bot_9, spr_cz_bot_10, spr_cz_bot_11, spr_cz_bot_12, spr_cz_bot_13, spr_cz_bot_14, spr_cz_bot_15, -1, -1],
        // styles that follow the walk cycle: drawn over the legs with the legs' own frame (-1 = none).
        // leg_skin_spr is white, tinted with your skin tone (bare legs); leg_fx_spr has its own colours (shoes, socks, stripes)
        leg_skin_spr    : [-1, -1, -1, -1, -1,   spr_cz_legskin_1, -1, -1, -1, -1, -1, -1,   -1, -1, -1, -1, -1, -1, -1, -1, -1, -1],
        leg_fx_spr      : [-1, -1, -1, -1, -1,   spr_cz_legfx_1, spr_cz_legfx_2, spr_cz_legfx_3, spr_cz_legfx_4, spr_cz_legfx_5, spr_cz_legfx_6, spr_cz_legfx_7,   -1, -1, -1, -1, -1, -1, -1, -1, spr_cz_legfx_8, spr_cz_legfx_9],
        skirt_over_top  : [false, false, false, true, false,   false, false, false, false, false, false, false,   false, false, false, false, false, false, true, false, false, false],   // (dungarees: the bib goes over the top)
        skirt_swing     : [-1, 27, 27, 26, 26,   -1, -1, -1, -1, -1, -1, -1,   28, 27, 28, 26, 26, 27, -1, -1, -1, -1],                      // skirts / samping / sarong, under the waist     // the samping is worn OVER the baju (drawn after the top)
        // face accessories (drawn over the face + hair): the sprite (-1 = none), tinted by acc_cols
        // (spr_cz_acc_3+ are 32x48: the same head template with 16 px of room above it for tall hats / ears)
        acc_names       : ["None", "Oni mask", "Cap", "Pumpkin head", "Space helmet", "Crown", "Viking helmet", "Cat ears", "Halo",
                           "Top hat", "Wizard hat", "Bunny ears", "Party hat", "Propeller cap", "Bunga raya crown", "Cool shades", "Cyber visor", "Gas mask",
                           "Beanie", "Santa hat", "Chef hat", "Devil horns", "Bandana", "Eyepatch", "Ninja mask", "Monocle",
                           "Dragon horns", "Fox ears", "Bear ears", "Goggles", "Pirate hat", "Hair bow", "Headband", "Antenna",
                           "Cowboy hat", "Flower crown", "Samurai helmet", "Beret", "Hard hat", "Knight helmet", "Unicorn horn", "Heart glasses",
                           "Face mask", "Headphones", "Mushroom cap", "Graduation cap", "Frog hat", "Straw hat", "Laurel wreath", "Ejen Ali helmet"],
        acc_spr         : [-1, spr_cz_acc_1, spr_cz_acc_2, spr_cz_acc_3, spr_cz_acc_4, spr_cz_acc_5, spr_cz_acc_6, spr_cz_acc_7, spr_cz_acc_8,
                           spr_cz_acc_9, spr_cz_acc_10, spr_cz_acc_11, spr_cz_acc_12, spr_cz_acc_13, spr_cz_acc_14, spr_cz_acc_15, spr_cz_acc_16, spr_cz_acc_17,
                           spr_cz_acc_18, spr_cz_acc_19, spr_cz_acc_20, spr_cz_acc_21, spr_cz_acc_22, spr_cz_acc_23, spr_cz_acc_24, spr_cz_acc_25,
                           spr_cz_acc_26, spr_cz_acc_27, spr_cz_acc_28, spr_cz_acc_29, spr_cz_acc_30, spr_cz_acc_31, spr_cz_acc_32, spr_cz_acc_33,
                           spr_cz_acc_34, spr_cz_acc_35, spr_cz_acc_36, spr_cz_acc_37, spr_cz_acc_38, spr_cz_acc_39, spr_cz_acc_40, spr_cz_acc_41,
                           spr_cz_acc_42, spr_cz_acc_43, spr_cz_acc_44, spr_cz_acc_45, spr_cz_acc_46, spr_cz_acc_47, spr_cz_acc_48, spr_cz_acc_49],
        // covers the face (no emote face drawn under it)
        acc_hides_face  : [false, true, false, true, false, false, false, false, false,
                           false, false, false, false, false, false, true, true, true,
                           false, false, false, false, false, false, true, false,
                           false, false, false, false, false, false, false, false,
                           false, false, false, false, false, true, false, false,
                           false, false, false, false, false, false, false, true],
        // which gear slot it goes in (scr_kd_gear): "face" (masks, visors, helmets) or "head" (hats, ears, crowns)
        acc_slot        : ["", "face", "head", "face", "face", "head", "head", "head", "head",
                           "head", "head", "head", "head", "head", "head", "face", "face", "face",
                           "head", "head", "head", "head", "head", "face", "face", "face",
                           "head", "head", "head", "face", "head", "head", "head", "head",
                           "head", "head", "head", "head", "head", "face", "head", "face",
                           "face", "head", "head", "head", "head", "head", "head", "face"],
        // wearing one gives a POWER-UP: the attribute its basic version gives (kd_gear_default_item)
        acc_power       : ["", "dmg", "speed", "hp", "armor", "crit", "dmg", "speed", "regen",
                           "crit", "dmg", "speed", "lifesteal", "speed", "regen", "crit", "dmg", "armor",
                           "hp", "regen", "lifesteal", "dmg", "speed", "crit", "speed", "crit",
                           "dmg", "speed", "hp", "crit", "lifesteal", "regen", "speed", "crit",
                           "speed", "regen", "armor", "crit", "armor", "armor", "regen", "lifesteal",
                           "hp", "speed", "hp", "crit", "speed", "regen", "dmg", "armor"],
        // floppy accessories sway with the cloth physics (kd_draw_skew_up): the sprite row they bend from (-1 = stiff)
        // and how hard. Bunny ears (11): bend from just above where they meet the head, a bit livelier than hair.
        // (fox ears 27 bend a little from their base; the antenna 33 wobbles from where it meets the head)
        acc_swing       : [-1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, 16, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,   -1, 16, -1, -1, -1, -1, -1, 16,   -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1],
        acc_swing_amp   : [1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1.4, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,   1, 0.6, 1, 1, 1, 1, 1, 1.8,   1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1],
        acc_desc        : ["No bonus", "POWER: +30% damage", "POWER: +20% move speed"],
        acc_col_names   : ["Original", "Shadow", "Jade", "Gold", "Ghost"],
        acc_cols        : [c_white, make_colour_rgb(120, 116, 150), make_colour_rgb(150, 236, 180), make_colour_rgb(255, 214, 120), make_colour_rgb(200, 230, 255)],
        // BACK ITEMS (scr_kd_character -> kd_draw_back), drawn behind the whole body:
        //   "tail"   = 3 pieces (frames base / middle / tip) on a 64x32 canvas, origin = the feet; each piece turns round
        //              its joint (back_joints, sprite pixels) on a chain of springs: it swings, lags and lifts as you move
        //   "wings"  = one wing, origin = its root; drawn twice (the far one darker) on the upper back, and they flap
        //   "static" = 64x64 canvas, origin (32,64) = the feet;  "cape" = same, and it swings like cloth from back_row
        back_names      : ["None", "Dragon tail", "Angel wings", "Bat wings", "Backpack", "Fox tail", "Cat tail", "Cape", "Katana", "Butterfly wings"],
        back_spr        : [-1, spr_cz_back_dragon, spr_cz_back_angel, spr_cz_back_bat, spr_cz_back_pack, spr_cz_back_fox, spr_cz_back_cat, spr_cz_back_cape, spr_cz_back_katana, spr_cz_back_fly],
        back_kind       : ["", "tail", "wings", "wings", "static", "tail", "tail", "cape", "static", "wings"],
        back_joints     : [-1, [[25, 25], [21, 26], [17, 27]], -1, -1, -1, [[25, 21], [20, 19], [16, 17]], [[25, 21], [21, 18], [17, 15]], -1, -1, -1],
        back_amp        : [1, 0.8, 1, 1, 1, 1, 1.4, 1.2, 1, 1.3],        // how lively it moves (the dragon tail is heavy, the cat's whippy)
        back_row        : [-1, -1, -1, -1, -1, -1, -1, 52, -1, -1],      // the cape: the row it swings from (canvas rows; 48 = the shoulders)
        back_desc       : ["Nothing on your back.", "A spiky red dragon tail. It swings as you run and lifts when you fall.",
                           "Feathered angel wings that flap when you jump.", "Leathery bat wings.", "A trusty blue backpack.",
                           "A big fluffy fox tail.", "A whippy cat tail.", "A hero's cape that billows behind you.",
                           "A katana slung across your back.", "Shimmering butterfly wings."],
        back_col_names  : ["Original", "Shadow", "Jade", "Gold", "Ghost", "Ruby"],
        back_cols       : [c_white, make_colour_rgb(120, 116, 150), make_colour_rgb(150, 236, 180), make_colour_rgb(255, 214, 120), make_colour_rgb(200, 230, 255), make_colour_rgb(255, 130, 140)],
        // HANDS (kd_draw_hand): the fist / forearm recoloured (-1 = skin / sleeve as normal), a detail overlay
        // (spr_cz_hand_fx frame = the type) and glowing pixels (spr_cz_hand_glow) in the chosen glow colour
        hand_names      : ["Normal", "Cybernetic", "Leather glove", "Wrapped", "Power gauntlet", "Robo claw", "Neon ink", "Dark gauntlet", "Emperor",
                           "Boxing glove", "Ice gauntlet", "Lava fist", "Skeleton", "Zombie", "Golden glove", "Slime", "Ninja wrap", "Crystal", "Rubber glove", "Wooden puppet", "Spiked bracer", "Ghost", "Plasma arm", "Ruby ring", "Cyber", "Ejen Ali"],
        hand_fist       : [-1, make_colour_rgb(150, 160, 178), make_colour_rgb(46, 42, 54), -1, make_colour_rgb(226, 158, 56), make_colour_rgb(72, 78, 94), -1, make_colour_rgb(52, 46, 62), -1,
                           make_colour_rgb(210, 40, 50), make_colour_rgb(150, 210, 240), make_colour_rgb(60, 40, 36), make_colour_rgb(236, 230, 214), make_colour_rgb(130, 180, 110), make_colour_rgb(240, 196, 70), make_colour_rgb(110, 230, 120), make_colour_rgb(40, 40, 50), make_colour_rgb(170, 120, 240), make_colour_rgb(250, 210, 60), make_colour_rgb(180, 130, 80), -1, make_colour_rgb(220, 230, 255), make_colour_rgb(60, 64, 80), -1, -1, -1],
        hand_arm        : [-1, make_colour_rgb(96, 104, 124), -1, -1, make_colour_rgb(64, 46, 36), make_colour_rgb(54, 58, 72), -1, make_colour_rgb(34, 30, 42), -1,
                           make_colour_rgb(236, 236, 236), make_colour_rgb(90, 150, 200), make_colour_rgb(44, 32, 30), make_colour_rgb(200, 194, 178), make_colour_rgb(90, 110, 80), make_colour_rgb(250, 246, 236), make_colour_rgb(80, 200, 100), make_colour_rgb(40, 40, 50), make_colour_rgb(120, 80, 190), make_colour_rgb(250, 210, 60), make_colour_rgb(150, 100, 60), make_colour_rgb(70, 48, 36), make_colour_rgb(190, 200, 235), make_colour_rgb(40, 44, 58), -1, -1, -1],
        hand_glow       : [false, true, false, false, true, true, true, false, false, false, true, true, false, false, false, true, false, true, false, false, false, true, true, false, false, false],
        hand_desc       : ["Your own two hands.", "Chrome arm, glowing knuckles.", "Black leather, worn in.", "Fighter's wraps.", "Heavy gold gauntlet, charged core.", "Three-prong robot claw.", "Glowing tattoo lines.", "Dark armour gauntlet, gold trim, glowing knuckles.", "Imperial sleeve, gold cuff and red trim.",
                           "A big red boxing glove.", "Frozen solid, frost-blue core.", "Cracked rock with heat glowing through.", "Just the bones.", "Green, stitched and a little rotten.", "Shiny gold with a white cuff.", "Gooey, glowing slime.", "Black wraps, red band.", "A hand of living crystal.", "Yellow rubber, ready for cleaning.", "Carved wood with a ball joint.", "Leather bracer with steel spikes.", "Pale and see-through.", "Dark metal with a plasma core.", "A gold ring with a ruby.", "White cyber fist, lilac plates."],
        // a FULL-SIZE hand sprite that replaces the whole hand (-1 = the normal hand + its details). Origin = the fist.
        hand_full_spr   : [-1, -1, -1, -1, -1, -1, -1, spr_cz_hand_gauntlet, spr_cz_hand_emperor, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1, spr_cz_hand_cyber, spr_cz_hand_ejenali],
        hand_col_names  : ["Cyan", "Pink", "Green", "Red", "Gold", "Violet"],
        hand_cols       : [make_colour_rgb(90, 240, 255), make_colour_rgb(255, 80, 180), make_colour_rgb(90, 255, 130), make_colour_rgb(255, 70, 70), make_colour_rgb(255, 210, 80), make_colour_rgb(180, 120, 255)],
        bottom_col_names: ["Brown", "Black", "Denim", "Olive", "Charcoal", "Khaki", "Plum", "Navy"],
        bottom_cols     : [make_colour_rgb(126, 88, 95), make_colour_rgb(44, 42, 50), make_colour_rgb(52, 64, 104), make_colour_rgb(92, 100, 60), make_colour_rgb(70, 72, 82), make_colour_rgb(170, 150, 104), make_colour_rgb(98, 44, 90), make_colour_rgb(40, 44, 80)],
        presets         : [
            { name : "KD", role : "The Shipper", specialty : "Full-stack", look : kd_look_make(0, 0, 0, 1, 0, 0, 0, 0) },
            { name : "Maya", role : "The Night Coder", specialty : "Frontend", look : kd_look_hand(kd_look_make(10, 5, 1, 0, 25, 5, 20, 1), 24, 0) },   // the girl choice (KD = the boy)
            { name : "Mawar", role : "The Designer", specialty : "UI / UX", look : kd_look_make(1, 1, 1, 1, 1, 1, 1, 6) },
            { name : "Aina", role : "The AI Researcher", specialty : "Machine learning", look : kd_look_make(2, 2, 2, 2, 2, 2, 2, 7) },
            { name : "Wei Jie", role : "The Speedrunner", specialty : "Competitive coding", look : kd_look_make(3, 3, 3, 0, 3, 3, 0, 2) },
            { name : "Arjun", role : "The Maker", specialty : "Hardware + IoT", look : kd_look_make(4, 4, 4, 4, 4, 4, 0, 3) },
            { name : "Rina", role : "The Hacker", specialty : "Cybersecurity", look : kd_look_make(5, 5, 5, 0, 5, 5, 0, 4) },
            // the Ejen Ali suit: helmet (acc 49), suit top (26) + legs (21), the Ejen Ali hand (25); buzz cut so no hair pokes out of the helmet
            { name : "Ejen Ali", role : "The Agent", specialty : "Gadgets + stealth", look : kd_look_hand(kd_look_make(16, 3, 0, 1, 26, 0, 21, 0, 49, 0), 25, 0) }
        ]
        };
    }
    return d;
}

/// the 8 customisation rows used by the Character Customiser
function kd_custom_slots()
{
    static s = undefined;
    if (is_undefined(s))
    {
        var _d = kd_custom_data();
        s = [
            { label : "Hair style",    key : "hair",       names : _d.hair_names,       cols : -1 },
            { label : "Hair colour",   key : "hair_col",   names : _d.hair_col_names,   cols : _d.hair_cols },
            { label : "Face",          key : "face",       names : _d.face_names,       cols : -1 },
            { label : "Skin tone",     key : "skin",       names : _d.skin_names,       cols : _d.skin_cols },
            { label : "Top",           key : "top",        names : _d.top_names,        cols : -1 },
            { label : "Top colour",    key : "top_col",    names : _d.top_col_names,    cols : _d.top_cols },
            { label : "Bottom",        key : "bottom",     names : _d.bottom_names,     cols : -1 },
            { label : "Bottom colour", key : "bottom_col", names : _d.bottom_col_names, cols : _d.bottom_cols }
        ];
    }
    return s;
}

function kd_look_get(_look, _key)          { return variable_struct_get(_look, _key); }
function kd_look_set(_look, _key, _value)  { variable_struct_set(_look, _key, _value); }

/// step one slot forwards / backwards (wraps around)
function kd_look_step(_look, _slot, _dir)
{
    var _n = array_length(_slot.names);
    var _v = (kd_look_get(_look, _slot.key) + _dir + _n) mod _n;
    kd_look_set(_look, _slot.key, _v);
}

function kd_look_random()
{
    var _d = kd_custom_data();
    var _l = kd_look_copy(kd_look_random_base(_d));                       // (kd_look_copy adds acc2 / hand fields)
    if (irandom(2) == 0) _l.hand = irandom_range(1, array_length(_d.hand_names) - 1);   // sometimes cybernetic / gloved / ... hands
    _l.hand_col = irandom(array_length(_d.hand_cols) - 1);
    if (irandom(3) == 0) _l.back = irandom_range(1, array_length(_d.back_names) - 1);   // sometimes a tail / wings / backpack...
    return _l;
}
function kd_look_random_base(_d)
{
    return kd_look_make(irandom(array_length(_d.hair_names) - 1), irandom(array_length(_d.hair_cols) - 1),
                        irandom(array_length(_d.face_names) - 1), irandom(array_length(_d.skin_cols) - 1),
                        irandom(array_length(_d.top_names) - 1),  irandom(array_length(_d.top_cols) - 1),
                        irandom(array_length(_d.bottom_names) - 1), irandom(array_length(_d.bottom_cols) - 1),
                        (irandom(3) == 0) ? irandom_range(1, array_length(_d.acc_names) - 1) : 0, irandom(array_length(_d.acc_cols) - 1));
}

/// a hand: outline + sleeve (tinted with the top colour, or skin for short sleeves) + skin
/// _shade (optional, default 1): < 1 darkens it (used for the back hand so it reads as further away)
function kd_draw_hand(_x, _y, _xs, _ys, _angle, _look, _scale, _shade)
{
    var _ha = (object_index == obj_hand) ? kd_player_blink_alpha(owner) : 1;   // the hit flicker (only the player's own hands, drawn by obj_hand)
    if (is_undefined(_shade)) _shade = 1;
    var _d = kd_custom_data();
    var _skin = _d.skin_cols[_look.skin];
    var _sleeve = _d.top_cols[_look.top_col];
    if (_d.top_short[_look.top]) _sleeve = _skin;
    if (_look.top < array_length(_d.top_sleeve) && _d.top_sleeve[_look.top] != -1) _sleeve = _d.top_sleeve[_look.top];   // (armour etc.: a fixed sleeve)
    // hand type: a cybernetic / gloved ... hand recolours the fist and maybe the forearm
    var _ht = variable_struct_exists(_look, "hand") ? clamp(_look.hand, 0, array_length(_d.hand_names) - 1) : 0;
    var _gc = _d.hand_cols[variable_struct_exists(_look, "hand_col") ? clamp(_look.hand_col, 0, array_length(_d.hand_cols) - 1) : 0];
    if (_d.hand_fist[_ht] != -1) _skin = _d.hand_fist[_ht];
    if (_d.hand_arm[_ht] != -1)  _sleeve = _d.hand_arm[_ht];
    var _fx = c_white;
    if (_shade < 1)
    {
        _skin   = merge_colour(_skin, c_black, 1 - _shade);
        _sleeve = merge_colour(_sleeve, c_black, 1 - _shade);
        _fx     = merge_colour(c_white, c_black, 1 - _shade);
    }
    var _sx = _xs * _scale, _sy = _ys * _scale;
    // a full-size hand (the Dark gauntlet: the artist's own sprite) replaces the whole hand - same spot + turn
    var _full = (_ht < array_length(_d.hand_full_spr)) ? _d.hand_full_spr[_ht] : -1;
    if (_full != -1) { draw_sprite_ext(_full, 0, _x, _y, _sx, _sy, _angle, _fx, _ha); return; }
    draw_sprite_ext(spr_cz_hand_sleeve, 0, _x, _y, _sx, _sy, _angle, _sleeve, _ha);
    draw_sprite_ext(spr_cz_hand_skin,   0, _x, _y, _sx, _sy, _angle, _skin, _ha);
    draw_sprite_ext(spr_cz_hand_line,   0, _x, _y, _sx, _sy, _angle, c_white, _ha);
    if (_ht > 0)
    {
        draw_sprite_ext(spr_cz_hand_fx, _ht, _x, _y, _sx, _sy, _angle, _fx, _ha);          // the details (seams, studs, wraps, claws)
        if (_d.hand_glow[_ht])
        {
            var _pulse = 0.75 + 0.25 * sin(current_time / 260);
            draw_sprite_ext(spr_cz_hand_glow, _ht, _x, _y, _sx, _sy, _angle, _gc, _ha);    // glowing pixels in the chosen colour
            gpu_set_blendmode(bm_add);                                                   // + a soft light round the hand
            draw_circle_colour(_x, _y, 4 * abs(_scale), merge_colour(c_black, _gc, 0.35 * _pulse * _shade), c_black, false);
            gpu_set_blendmode(bm_normal);
        }
    }
}


