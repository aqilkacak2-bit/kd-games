/// KD game helpers: EXP + levels, toasts, chat, NPC replies, station info
/// Content based on krackeddevs.com (stats as of 31 Oct 2026).

// ---------------- EXP / LEVELS ----------------
// Level 2 = 100 EXP, Level 3 = 400, Level 4 = 900, Level 5 = 1600 ...  (same curve as KrackedDevs)
function kd_level_from_exp(_exp)
{
    return floor(sqrt(_exp / 100)) + 1;
}

function kd_exp_for_level(_lvl)
{
    return sqr(_lvl - 1) * 100;
}

function kd_add_exp(_amount, _reason)
{
    var _old = kd_level_from_exp(global.kd_exp);
    global.kd_exp += _amount;
    kd_toast("+" + string(_amount) + " EXP   " + _reason, make_colour_rgb(120, 235, 140));
    kd_sfx(snd_exp, 0.02, 0.8);
    var _new = kd_level_from_exp(global.kd_exp);
    if (_new > _old)
    {
        kd_toast("LEVEL UP!  You are now Level " + string(_new), make_colour_rgb(255, 214, 90));
        with (obj_player) kd_vfx_powerup(id);        // power-up.ts
        kd_chips_add(3 * (_new - _old));             // chips for the skill tree
        kd_sfx(snd_levelup, 0);
        global.kd_flash = 0.45;          // shader white flash
    }
}

// ---------------- TOASTS ----------------
/// a notification. Not too many: the SAME message while it's still showing just counts up ("+35 HP  x2") and stays
/// a bit longer, and only KD_TOAST_MAX show at once (the oldest goes when a new one comes)
/// _big = a large toast (duel news)
function kd_toast(_text, _col, _big = false, _small = false)
{
    if (is_string(_text)) _text = kd_keys_txt(_text);
    for (var i = 0; i < array_length(global.kd_toasts); i++)
    {
        var _o = global.kd_toasts[i];
        if (_o.text == _text)
        {
            _o.n = (variable_struct_exists(_o, "n") ? _o.n : 1) + 1;
            _o.t = KD_TOAST_LIFE - 14;                                   // back to fully shown (no fade-in again)
            return;
        }
    }
    array_push(global.kd_toasts, { text : _text, col : _col, t : KD_TOAST_LIFE + (_big ? 80 : 0), n : 1, big : _big, small : _small });
    while (array_length(global.kd_toasts) > KD_TOAST_MAX) array_delete(global.kd_toasts, 0, 1);
}
#macro KD_TOAST_LIFE 170          // (= the t a toast starts with: ~2.8 s)
#macro KD_TOAST_MAX  3            // the most notifications on screen at once
#macro KD_TOAST_H    34
#macro KD_TOAST_INK  make_colour_rgb(14, 16, 24)

/// the frame's outline: a box with notched (cut) corners, _c px cut. _o = drawn _o px further out (for the glow)
function kd_toast_outline(_x1, _y1, _x2, _y2, _c, _o)
{
    _x1 -= _o; _y1 -= _o; _x2 += _o; _y2 += _o;
    draw_line(_x1 + _c, _y1, _x2 - _c, _y1);
    draw_line(_x2 - _c, _y1, _x2, _y1 + _c);
    draw_line(_x2, _y1 + _c, _x2, _y2 - _c);
    draw_line(_x2, _y2 - _c, _x2 - _c, _y2);
    draw_line(_x2 - _c, _y2, _x1 + _c, _y2);
    draw_line(_x1 + _c, _y2, _x1, _y2 - _c);
    draw_line(_x1, _y2 - _c, _x1, _y1 + _c);
    draw_line(_x1, _y1 + _c, _x1 + _c, _y1);
}

/// one toast, centred on _cx with its top at _y. INVENTORY STYLE: a near-black slate card with pixel-rounded corners,
/// a 1 px grey-blue edge and a soft glow in the toast's colour, then
///   [ LABEL chip ]  message  ( time pill )  x2
/// The LABEL (the leading CAPS / number words: "DEBUFF", "+25 EXP", "LEVEL UP!") sits on a chip filled with the colour.
/// The message is coloured word by word: the name before a ":" in a light tint of the colour, numbers / % in gold,
/// CAPS words in the colour, the player after "vs" in light blue, the rest white. A "(5s)" / "(permanent)" goes
/// into a small grey pill on the right. A thin bar along the bottom runs down as the toast's time runs out.
/// It drops in + fades in, and fades out at the end. Returns its height.
function kd_toast_draw(_ts, _cx, _y)
{
    var _big = variable_struct_exists(_ts, "big") && _ts.big;
    var _tch = kd_touch_on();
    var _small = variable_struct_exists(_ts, "small") && _ts.small;          // buffs / debuffs: compact
    var _H = _big ? (_tch ? 54 : 42) : (_small ? (_tch ? 36 : 28) : (_tch ? 46 : 38));
    var _life = _big ? KD_TOAST_LIFE + 80 : KD_TOAST_LIFE;
    var _age = _life - _ts.t;
    var _in  = clamp(_age / 14, 0, 1);
    var _e   = 1 - power(1 - _in, 3);                                  // ease out
    var _a   = min(_e, clamp(_ts.t / 30, 0, 1));                       // fade in, and out at the end
    if (_a <= 0.01) return _H;
    var _col = _ts.col;
    var _sat = max(colour_get_red(_col), colour_get_green(_col), colour_get_blue(_col)) - min(colour_get_red(_col), colour_get_green(_col), colour_get_blue(_col));
    if (_sat < 40) _col = KD_INV_GREEN;                                // plain white / grey -> teal
    var _gold = make_colour_rgb(255, 214, 90), _blue = make_colour_rgb(150, 220, 255), _wh = make_colour_rgb(238, 240, 246);

    // ---- split: LABEL (leading caps / number words) + message + "(...)" pill
    var _txt = string(_ts.text), _label = "", _rest = _txt, _pill = "";
    var _words = string_split(_txt, " ");
    var _n = 0;
    for (var i = 0; i < array_length(_words); i++)
    {
        var _w = _words[i];
        if (_w == "") { if (_n > 0) _n = i + 1; continue; }
        var _lt = string_letters(_w), _first = string_char_at(_w, 1);
        var _caps = string_length(_lt) >= 2 && string_upper(_lt) == _lt;
        var _num  = (_first == "+" || _first == "-" || string_digits(_first) != "") && string_digits(_w) != "";
        if ((_caps || _num) && i < 4) _n = i + 1; else break;
    }
    if (_n > 0)
    {
        for (var i = 0; i < _n; i++) _label += _words[i] + " ";
        _rest = string_delete(_txt, 1, string_length(_label));
        _label = string_trim(_label);
    }
    _rest = string_trim(_rest);
    var _pp = string_last_pos("(", _rest);
    if (_pp > 0 && string_char_at(_rest, string_length(_rest)) == ")" && string_length(_rest) - _pp < 16)
    {
        _pill = string_copy(_rest, _pp + 1, string_length(_rest) - _pp - 1);
        _rest = string_trim(string_copy(_rest, 1, _pp - 1));
    }
    var _cnt = (variable_struct_exists(_ts, "n") && _ts.n > 1) ? "x" + string(_ts.n) : "";

    // ---- the message as coloured words
    var _toks = string_split(_rest, " "), _tc = [], _before = (string_pos(":", _rest) > 0), _vs = false;
    for (var i = 0; i < array_length(_toks); i++)
    {
        var _w = _toks[i], _c = _wh;
        if (_w == "") { array_push(_tc, _c); continue; }
        var _lt = string_letters(_w);
        if (_before) _c = merge_colour(_col, c_white, 0.45);                              // the name before the ":"
        if (string_digits(_w) != "") _c = _gold;                                          // numbers, %, +/-
        else if (string_length(_lt) >= 2 && string_upper(_lt) == _lt) _c = _col;          // CAPS words
        if (_vs) _c = _blue;                                                              // the player after "vs"
        _vs = (string_lower(_w) == "vs");
        if (string_pos(":", _w) > 0) _before = false;
        array_push(_tc, _c);
    }

    // ---- sizes
    draw_set_font(KD_FONT_TEXT);
    var _sc  = _big ? (_tch ? 1.25 : 1.0) : (_small ? (_tch ? 0.95 : 0.7) : (_tch ? 1.2 : 0.92));
    var _lsc = _sc * 0.82, _psc = _sc * 0.75;
    var _lw  = (_label == "") ? 0 : string_width(_label) * _lsc + 18;
    var _rw  = string_width(_rest) * _sc;
    var _pw  = (_pill == "") ? 0 : string_width(_pill) * _psc + 14;
    var _cw  = (_cnt == "") ? 0 : string_width(_cnt) * _psc + 12;
    var _iw  = 12 + _lw + ((_lw > 0) ? 10 : 0) + _rw + ((_pw > 0) ? 10 + _pw : 0) + ((_cw > 0) ? 8 + _cw : 0) + 14;
    if (_iw > 1220) { var _k = 1220 / _iw; _sc *= _k; _lsc *= _k; _psc *= _k; _lw *= _k; _rw *= _k; _pw *= _k; _cw *= _k; _iw = 1220; }
    var _x1 = round(_cx - _iw / 2), _x2 = round(_cx + _iw / 2);
    var _y1 = _y + round((1 - _e) * -10), _y2 = _y1 + _H;
    var _my = (_y1 + _y2) div 2;

    // ---- the card: glow, near-black fill with pixel-rounded corners, sheen, edge, a colour stripe on the left
    draw_set_alpha(_a);
    kd_glow_rect(_x1, _y1, _x2, _y2, _col, (_big ? 0.9 : 0.6) * _a);
    draw_set_alpha(0.94 * _a);
    draw_set_colour(KD_INV_INK);
    draw_rectangle(_x1 + 2, _y1, _x2 - 2, _y2, false);
    draw_rectangle(_x1, _y1 + 2, _x2, _y2 - 2, false);
    draw_rectangle(_x1 + 1, _y1 + 1, _x2 - 1, _y2 - 1, false);
    draw_set_alpha(0.5 * _a); draw_set_colour(KD_INV_PANEL);
    draw_rectangle(_x1 + 2, _y1 + 1, _x2 - 2, _my, false);
    draw_set_alpha(_a);
    draw_set_colour(KD_INV_LINE);
    draw_rectangle(_x1 + 2, _y1, _x2 - 2, _y1, false); draw_rectangle(_x1 + 2, _y2, _x2 - 2, _y2, false);
    draw_rectangle(_x1, _y1 + 2, _x1, _y2 - 2, false); draw_rectangle(_x2, _y1 + 2, _x2, _y2 - 2, false);
    draw_point(_x1 + 1, _y1 + 1); draw_point(_x2 - 1, _y1 + 1); draw_point(_x1 + 1, _y2 - 1); draw_point(_x2 - 1, _y2 - 1);
    draw_rectangle_colour(_x1 + 2, _y1 + 3, _x1 + 3, _y2 - 3, _col, _col, merge_colour(_col, KD_INV_INK, 0.6), merge_colour(_col, KD_INV_INK, 0.6), false);
    // corner brackets in the colour (top-left + bottom-right)
    draw_set_colour(_col);
    draw_rectangle(_x1 - 2, _y1 - 2, _x1 + 6, _y1 - 2, false); draw_rectangle(_x1 - 2, _y1 - 2, _x1 - 2, _y1 + 6, false);
    draw_rectangle(_x2 - 6, _y2 + 2, _x2 + 2, _y2 + 2, false); draw_rectangle(_x2 + 2, _y2 - 6, _x2 + 2, _y2 + 2, false);
    // the time left: a thin bar along the bottom edge
    var _left = clamp(_ts.t / _life, 0, 1);
    draw_set_alpha(0.85 * _a);
    draw_rectangle(_x1 + 4, _y2 - 2, _x1 + 4 + round((_x2 - _x1 - 8) * _left), _y2 - 2, false);
    draw_set_alpha(_a);

    var _tx = _x1 + 12;
    draw_set_valign(fa_middle);
    draw_set_halign(fa_left);
    // ---- the LABEL chip: filled with the colour, dark text, a glow
    if (_lw > 0)
    {
        var _ch = string_height("A") * _lsc + 8, _cy1 = _my - _ch / 2, _cy2 = _my + _ch / 2;
        gpu_set_blendmode(bm_add);
        draw_set_alpha(0.25 * _a); draw_set_colour(_col);
        draw_rectangle(_tx - 2, _cy1 - 2, _tx + _lw + 2, _cy2 + 2, false);
        gpu_set_blendmode(bm_normal);
        draw_set_alpha(_a); draw_set_colour(_col);
        draw_rectangle(_tx + 1, _cy1, _tx + _lw - 1, _cy2, false); draw_rectangle(_tx, _cy1 + 1, _tx + _lw, _cy2 - 1, false);
        draw_set_colour(merge_colour(_col, c_white, 0.5)); draw_rectangle(_tx + 1, _cy1, _tx + _lw - 1, _cy1, false);   // bright top edge
        draw_set_colour(KD_INV_INK);
        draw_text_transformed(_tx + 9, _my + 1, _label, _lsc, _lsc, 0);
        _tx += _lw + 10;
    }
    // ---- the message, word by word (hard shadow under it)
    var _sp = string_width(" ") * _sc;
    for (var i = 0; i < array_length(_toks); i++)
    {
        var _w = _toks[i];
        if (_w != "")
        {
            draw_set_colour(c_black); draw_text_transformed(_tx + 1, _my + 1, _w, _sc, _sc, 0);
            if (_tc[i] == _gold || _tc[i] == _col) kd_glow_text(_tx, _my, _w, _tc[i], _sc, 0.5);
            else { draw_set_colour(_tc[i]); draw_text_transformed(_tx, _my, _w, _sc, _sc, 0); }
            _tx += string_width(_w) * _sc;
        }
        _tx += _sp;
    }
    // ---- the "(5s)" pill
    if (_pw > 0)
    {
        var _ph = string_height("A") * _psc + 6, _px1 = _tx + 4;
        draw_set_colour(merge_colour(KD_INV_LINE, KD_INV_INK, 0.4));
        draw_rectangle(_px1 + 1, _my - _ph / 2, _px1 + _pw - 1, _my + _ph / 2, false); draw_rectangle(_px1, _my - _ph / 2 + 1, _px1 + _pw, _my + _ph / 2 - 1, false);
        draw_set_colour(KD_INV_DIM);
        draw_set_halign(fa_center);
        draw_text_transformed(_px1 + _pw / 2, _my + 1, _pill, _psc, _psc, 0);
        draw_set_halign(fa_left);
        _tx = _px1 + _pw + 4;
    }
    // ---- repeats: "x2" in a small pill in the colour
    if (_cw > 0)
    {
        var _qh = string_height("A") * _psc + 6, _qx1 = _x2 - 10 - _cw;
        draw_set_colour(merge_colour(_col, KD_INV_INK, 0.7));
        draw_rectangle(_qx1, _my - _qh / 2, _qx1 + _cw, _my + _qh / 2, false);
        draw_set_colour(_col);
        draw_rectangle(_qx1, _my - _qh / 2, _qx1 + _cw, _my + _qh / 2, true);
        draw_set_halign(fa_center);
        draw_text_transformed(_qx1 + _cw / 2, _my + 1, _cnt, _psc, _psc, 0);
        draw_set_halign(fa_left);
    }
    draw_set_valign(fa_top);
    draw_set_alpha(1);
    draw_set_colour(c_white);
    return _H;
}

// ---------------- CHAT ----------------
function kd_chat_add(_name, _text, _col)
{
    if (is_string(_text)) _text = kd_keys_txt(_text);
    array_push(global.kd_chat_log, { name : _name, text : _text, col : _col });
    if (array_length(global.kd_chat_log) > 30) array_delete(global.kd_chat_log, 0, 1);
    global.kd_chat_log_timer = 60 * 10;
}

/// word-wrap a chat line: first line is _w1 wide, the rest _w (current font, at scale _s)
function kd_chat_wrap(_str, _s, _w1, _w)
{
    var _out = [], _cur = "", _lim = _w1;
    var _words = string_split(string(_str), " ");
    for (var _i = 0; _i < array_length(_words); _i++)
    {
        var _wd = _words[_i];
        var _try = (_cur == "") ? _wd : _cur + " " + _wd;
        if (string_width(_try) * _s <= _lim) { _cur = _try; continue; }
        if (_cur != "") { array_push(_out, _cur); _lim = _w; _cur = ""; }
        // a single word longer than the line: chop it
        while (string_width(_wd) * _s > _lim && string_length(_wd) > 1)
        {
            var _k = string_length(_wd);
            while (_k > 1 && string_width(string_copy(_wd, 1, _k)) * _s > _lim) _k--;
            array_push(_out, string_copy(_wd, 1, _k));
            _wd = string_delete(_wd, 1, _k);
            _lim = _w;
        }
        _cur = _wd;
    }
    if (_cur != "" || array_length(_out) == 0) array_push(_out, _cur);
    return _out;
}

function kd_has(_text, _word)
{
    return string_pos(_word, _text) > 0;
}

/// NPC answers based on keywords in the player's message
function kd_npc_reply(_msg, _npc_name)
{
    var _m = " " + string_lower(_msg) + " ";

    if (kd_has(_m, "bount"))
        return "Check the Bounty Board in the basement! Builders get paid directly, KD takes 0%.";
    if (kd_has(_m, "guild"))
        return "There are 26 guilds now. Open the Guild Directory terminal in the office!";
    if (kd_has(_m, " xp") || kd_has(_m, "exp") || kd_has(_m, "level"))
        return "Ship stuff to earn EXP. Level 2 needs 100 EXP, Level 3 needs 400.";
    if (kd_has(_m, "school") || kd_has(_m, "class") || kd_has(_m, " ai "))
        return "AI Builder School has free classes every Monday. Jom join!";
    if (kd_has(_m, "lab"))
        return "KD Labs has 25 seats. You move up by shipping code, launches or sales.";
    if (kd_has(_m, "join") || kd_has(_m, "discord") || kd_has(_m, "free"))
        return "It's free to join, no experience gate. Join the Discord!";
    if (kd_has(_m, "event") || kd_has(_m, "hackathon"))
        return "29 events run so far. Hackathons are where the magic happens.";
    if (kd_has(_m, "how many") || kd_has(_m, "stat") || kd_has(_m, "builder"))
        return "3,775 builders and 594 projects shipped! See the big screen in the control room.";
    if (kd_has(_m, "name") || kd_has(_m, "who are"))
        return "I'm " + _npc_name + ". Just a builder trying to ship.";
    if (kd_has(_m, " hi ") || kd_has(_m, "hai") || kd_has(_m, "hello") || kd_has(_m, "salam") || kd_has(_m, " hey"))
        return "Hai! Welcome to KrackedDevs. Learn. Build. Ship.";
    if (kd_has(_m, "thank") || kd_has(_m, "terima kasih"))
        return "Sama-sama! Keep building.";

    var _r = [
        "Nice! What are you building?",
        "Jom ship something today!",
        "Have you checked the Guild Directory yet?",
        "Learn. Build. Ship. That's the way.",
        "Ask me about bounties, guilds, EXP or the AI school."
    ];
    return _r[irandom(array_length(_r) - 1)];
}

// ---------------- BUBBLES (drawn in Draw GUI) ----------------
#macro KD_BUBBLE_RISE   0.06    // GUI px the text drifts up per step (very slow: ~18 px over 5 seconds)
#macro KD_BUBBLE_HOLD   240     // steps the text stays fully visible (240 = 4 seconds)
#macro KD_BUBBLE_FADE   60      // then it fades out over this many steps (60 = 1 second)

/// (runs inside the speaker, in Draw GUI) the speaker's speech text: white Minecraft-font text on a black box,
/// no arrow. It drifts slowly upward while it shows and fades out at the end. A new line starts from the bottom.
function kd_speaker_bubble()
{
    if (!variable_instance_exists(id, "bub_age")) { bub_age = 0; bub_prev = 0; }
    if (bubble_timer > bub_prev)
    {
        // the timer jumped up = a new line: it stays fully visible for KD_BUBBLE_HOLD, then fades over KD_BUBBLE_FADE
        bub_age = 0;
        bubble_timer = max(bubble_timer, KD_BUBBLE_HOLD + KD_BUBBLE_FADE);
    }
    else bub_age += 1;
    bub_prev = bubble_timer;
    if (bubble_timer <= 0) return;
    var _a = min(1, bubble_timer / KD_BUBBLE_FADE) * min(1, bub_age / 6);     // solid, then a slow fade at the end
    kd_draw_bubble(x, y - 36, bubble_text, _a, bub_age * KD_BUBBLE_RISE, 1);
}

/// draws a line of speech above a world position, converted to GUI space. _rise = GUI px it has drifted up.
function kd_draw_bubble(_wx, _wy, _text, _alpha, _rise = 0, _scale = 1)
{
    var _cam = view_camera[0];
    var _s   = 1280 / camera_get_view_width(_cam);
    var _gx  = (_wx - camera_get_view_x(_cam)) * _s;
    var _gy  = (_wy - camera_get_view_y(_cam)) * _s - _rise;

    draw_set_font(KD_FONT_TEXT);                        // Minecraft (scr_kd_fonts)
    var _maxw = 280;
    var _tw = min(string_width(_text), _maxw) * _scale;
    var _th = string_height_ext(_text, -1, _maxw) * _scale;
    var _px = 6 * _scale, _py = 4 * _scale;
    var _x1 = round(_gx - _tw / 2 - _px);
    var _x2 = round(_gx + _tw / 2 + _px);
    var _y2 = round(_gy - 8);                           // shrinks toward its bottom edge
    var _y1 = round(_y2 - _th - _py * 2);

    draw_set_alpha(_alpha * 0.8);
    draw_set_colour(c_black);
    draw_rectangle(_x1, _y1, _x2, _y2, false);          // plain black box, no arrow
    draw_set_alpha(_alpha);
    draw_set_colour(c_white);
    draw_set_halign(fa_center);
    draw_set_valign(fa_top);
    draw_text_ext_transformed(round(_gx), _y1 + _py, _text, -1, _maxw, _scale, _scale, 0);
    draw_set_halign(fa_left);
    draw_set_alpha(1);
}

// ---------------- STATIONS ----------------
/// returns the info panel content for a station id
function kd_station_info(_id)
{
    var _i = {
        title  : "",
        sub    : "",
        tiles  : [],
        lines  : [],
        cols   : [],
        xp     : 20,
        reason : "",
        feed   : false,
        discord: false
    };

    switch (_id)
    {
        case "about":
            _i.title  = "<KD/>  KrackedDevs";
            _i.sub    = "Malaysia's builder ecosystem   |   Learn. Build. Ship.";
            _i.lines  = [
                "A community, a school and a product lab, run by builders.",
                "Free for builders to join. No experience gate.",
                "",
                "## What we run",
                "- Community: guilds, weekly classes, hackathons, bounties and KD Square.",
                "  Members earn EXP for shipping.",
                "- AI Builder School: free Monday classes and a Builders Sandbox.",
                "- KD Labs: a 25-seat builder programme. You move up by shipping.",
                "",
                "## Products",
                "Jalan Malaysia, Kuntum & Embun, JomQR, MyPeta, KD Wiki, Fluid",
                "",
                "krackeddevs.com"
            ];
            _i.reason = "Discovered KrackedDevs";
            break;

        case "guilds":
            _i.title  = "Guild Directory";
            _i.sub    = "26 guilds - find your people, or create your own.";
            _i.cols   = [
                "XMUM SDC Hackathon", "MSU.zip", "MATA", "D'Blox Studio", "KrackedDev HerOps",
                "Hang TuAI", "KrackedDev HerStacks", "KrackedPUO", "HACKDEV MY", "UTM KRACKS",
                "Rekt", "K.D BORNEO", "PeakyBuildr!",
                "VibeKualaLumpur", "rea-pers", "KrackedDevs X Sabah", "SIDEQUEST",
                "Sunway Kracked Devs Club", "HomeLAB.my", "Sunway DealFlow Club", "KAGE ALLIENCES",
                "Malaysia Asset Digital Community", "Vibekoder", "BELANTIK", "VibeKedah", "K.D Official Guild"
            ];
            _i.reason = "Browsed the Guild Directory";
            break;

        case "stats":
            _i.title  = "Community Stats";
            _i.sub    = "Live numbers from krackeddevs.com (31 Oct 2026)";
            _i.tiles  = [ ["3,775", "Builders"], ["594", "Projects shipped"], ["26", "Guilds"], ["29", "Events run"] ];
            _i.lines  = [
                "## Builders by state",
                "Selangor 352   |   Kuala Lumpur 201   |   Johor 62",
                "",
                "## Bounties",
                "RM3,550 paid across 13 completed bounties.",
                "",
                "## Partners",
                "MyDIGITAL, UiTM, UTM, APU, Sunway University, Hostinger, IBM, Xsolla Curine Academy"
            ];
            _i.reason = "Checked the community stats";
            break;

        case "bounty":
            _i.title  = "Bounty Board";
            _i.sub    = "Real tasks from real companies. Get paid to build.";
            _i.lines  = [
                "- Companies post a bounty with a MYR budget.",
                "- Builders are paid directly. KD takes 0%.",
                "- RM3,550 paid across 13 completed bounties so far.",
                "",
                "## Bounty EXP",
                "Submission ............ +20 EXP",
                "Honorable mention ..... +50 EXP",
                "Win ................... 100 + (reward / 10) EXP",
                "",
                "Find open bounties on the Bounty Board at krackeddevs.com"
            ];
            _i.reason = "Bounty submission";
            break;

        case "discord":
            _i.title   = "KD Discord";
            _i.sub     = "Talk to real builders - the KrackedDevs community lives on Discord.";
            _i.discord = true;
            var _bridge = "OFF - set KD_DISCORD_WEBHOOK in scr_kd_discord to post in-game chat to the channel.";
            if (kd_discord_bridge_on()) _bridge = "ON - your in-game chat is also posted to the channel.";
            _i.lines   = [
                "Press ENTER (or click) to open the KD channel in Discord.",
                "",
                "## In the game",
                "- The Discord button (top right) opens the same channel any time.",
                "- Chat bridge: " + _bridge,
                "",
                "Free to join, no experience gate. Learn. Build. Ship."
            ];
            _i.reason  = "Found the KD Discord";
            break;

        case "feed":
            _i.title  = "KD Feed";
            _i.sub    = "@krackeddev - events";
            _i.feed   = true;
            _i.reason = "Checked the KD feed";
            break;

        case "exp":
            _i.title  = "How to earn EXP";
            _i.sub    = "Ship, help others and show up - level up your builder profile.";
            _i.lines  = [
                "## Community & knowledge",
                "Daily login +10   |   Answer accepted +100   |   Upvote received +5   |   Poll vote +10",
                "## Development & open source",
                "GitHub contribution +5/day   |   Bounty submission +20   |   Bounty win 100 + reward/10",
                "## Bonuses",
                "Profile completion +30   |   Login streak: 7 days +50, 30 days +200, 90 days +500",
                "",
                "## Levels",
                "Level 2 = 100 EXP   |   Level 3 = 400   |   Level 4 = 900   |   Level 5 = 1,600",
                "Higher levels unlock badges, early access and more visibility to employers."
            ];
            _i.xp     = 30;
            _i.reason = "Profile completion";
            break;
    }
    return _i;
}

/// display name for the interaction prompt
function kd_station_name(_id)
{
    if (room == rm_lobby && _id == "door_lab")   return "Character Lab";
    if (_id == "door_lobby") return "KD Lobby";
    if (room == rm_select && _id == "door_lab")  return "Showcase Hall";
    if (room == rm_showcase && _id == "door_select") return "Character Lab";
    if (room == rm_showcase && _id == "door_lab")    return "Out to Kuala Lumpur";
    if (room == rm_main && _id == "door_select") return "Out to the street (KL)";
    if (room == rm_kl && _id == "door_select")   return "Showcase Hall";
    if (_id == "door_dungeon") return "Enter the Neon Dungeon";
    if (_id == "pets") return "Robot Pet Bay";
    if (_id == "shop") return "KD Item Shop";
    switch (_id)
    {
        case "about":  return "KrackedDevs";
        case "guilds": return "Guild Directory";
        case "stats":  return "Community Stats";
        case "bounty": return "Bounty Board";
        case "exp":    return "EXP Guide";
        case "feed":   return "Computer - KD Feed";
        case "discord": return "KD Discord terminal";
        case "select": return "Character Select";
        case "door_lab":    return "Enter the KD Lab";
        case "door_select": return "Back to the Character Lab";
        case "door_range":  return "Training Range";
        case "door_roof":   return "Rooftop";
        case "door_back":   return "Back to the KD Lab";
    }
    return "Look";
}

// ---------------- DATE ----------------
/// today as a number yyyymmdd (e.g. 20261031) - easy to compare
function kd_today_key()
{
    return current_year * 10000 + current_month * 100 + current_day;
}

/// "Saturday, 31 October 2026"
function kd_date_text()
{
    var _days   = ["Sunday", "Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday"];
    var _months = ["January", "February", "March", "April", "May", "June", "July",
                   "August", "September", "October", "November", "December"];
    return _days[current_weekday] + ", " + string(current_day) + " " + _months[current_month - 1] + " " + string(current_year);
}

/// "7:08 PM"
function kd_time_text()
{
    var _h = current_hour mod 12;
    if (_h == 0) _h = 12;
    var _m = string(current_minute);
    if (current_minute < 10) _m = "0" + _m;
    var _ampm = "AM";
    if (current_hour >= 12) _ampm = "PM";
    return string(_h) + ":" + _m + " " + _ampm;
}

// ---------------- EVENTS (KD Feed on the computer) ----------------
/// Events from krackeddevs.com/events (October 2026).
/// img = the poster sprite. To use a real Instagram post: open the sprite in GameMaker,
/// Import your image (any size - it is scaled to fit). Add new events by copying a line.
/// start / finish = yyyymmdd numbers, used for LIVE / UPCOMING / ENDED.
function kd_events()
{
    return [
        { title : "Hacktoberfest Hack Day KL 2026", tag : "AI Hack Sprint", date : "30 - 31 October 2026", time : "",
          place : "Kuala Lumpur", host : "KrackedDevs", start : 20261030, finish : 20261031, img : spr_kd_event_hacktoberfest,
          desc : "A free, in-person AI hack sprint focused on open-source and open-weight AI - held in Malaysia for the first time." },

        { title : "KD Girlies - Zero to Website Building Session", tag : "KD HerStacks", date : "Friday, 30 October 2026", time : "9:30 PM (MYT)",
          place : "Discord server: GirlyOnly", host : "KD HerStacks // KrackedDevs", start : 20261030, finish : 20261030, img : spr_kd_event_girlies_web,
          desc : "Girls-only, hands-on session led by Tyra: build a website with AI and customise your portfolio. No coding experience needed." },

        { title : "XMUM SDC Hackathon", tag : "Hackathon", date : "28 - 29 October 2026", time : "",
          place : "XMUM", host : "XMUM SDC Hackathon guild", start : 20261028, finish : 20261029, img : spr_kd_event_xmum,
          desc : "Official SDC Hackathon at XMUM - finalist teams build their projects with KrackedDev credits." },

        { title : "AI Builder Foundation - How to Start Your First Project", tag : "AI Builder Foundation", date : "26 October 2026", time : "Evening, about 2.5 hours",
          place : "In person", host : "KrackedDevs", start : 20261026, finish : 20261026, img : spr_kd_event_first_project,
          desc : "Workshop: take your first project from idea to a working start, building step by step with AI." },

        { title : "AI Builder Foundation: Introduction to Vibe Coding", tag : "AI Builder Foundation", date : "19 October 2026", time : "",
          place : "Weekly workshop", host : "KrackedDevs", start : 20261019, finish : 20261019, img : spr_kd_event_vibe_intro,
          desc : "Build a working app for one real problem using AI, one step at a time." },

        { title : "KD Girlies - Build Fast, Think Secure", tag : "KD HerStacks", date : "Saturday, 17 October 2026", time : "9:30 PM (MYT)",
          place : "Online", host : "KD HerStacks // KrackedDevs, with Mia", start : 20261017, finish : 20261017, img : spr_kd_event_girlies_secure,
          desc : "Vibe coding session: build your portfolio website step by step - plus a surprise extra segment." },

        { title : "Builder Sandbox", tag : "Co-work + Jam", date : "14 October 2026", time : "",
          place : "Kracked Labs", host : "Kracked Labs", start : 20261014, finish : 20261014, img : spr_kd_event_sandbox,
          desc : "Open co-working and jam space for founders, developers and creators to work on side projects or new ideas." },

        { title : "Vibe Coding 101: Build Real Apps Without Writing Code", tag : "KrackedDevs", date : "5 October 2026", time : "",
          place : "", host : "KrackedDevs", start : 20261005, finish : 20261005, img : spr_kd_event_vibe101,
          desc : "Learn to build real apps with AI tools - no code needed." }
    ];
}

/// "LIVE TODAY", "UPCOMING" or "ENDED" compared with the real date on your computer
function kd_event_status(_ev)
{
    var _today = kd_today_key();
    if (_today < _ev.start) return "UPCOMING";
    if (_today > _ev.finish) return "ENDED";
    return "LIVE TODAY";
}
