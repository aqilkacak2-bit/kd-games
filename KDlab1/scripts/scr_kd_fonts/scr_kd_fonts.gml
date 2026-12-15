/// KDlab1 fonts - the WHOLE game reads these three lines.
/// Three pixel fonts, shipped as Included Files (datafiles/) and loaded the first time they are used:
///   BoldPixels     - titles, panel titles, menu buttons, the boss name banner ("BoldPixels by YukiPixels", CC BY-SA 4.0)
///   (Alagard is still included: kd_font_get("alagard.ttf", 12, fnt_name))
///   Minecraft      - the MAIN font: normal text (HUD, chat, prompts, menus, name plates, minimap)
///   Press Start 2P - numbers that pop (damage numbers)
///   (Pixeled is also included: kd_font_get("pixeled.ttf", 7.5, fnt_name_2) = 10 px)
/// To use another font asset instead, put its name here (e.g. #macro KD_FONT_TITLE fnt_name).
#macro KD_FONT_TITLE kd_font_get("boldpixels.ttf",   18,  fnt_name)     // 18 pt = 24 px: capitals 12 px tall, about Alagard's 11
// (before: #macro KD_FONT_TITLE kd_font_get("alagard.ttf", 12, fnt_name)   // 12 pt = Alagard's native 16 px)
#macro KD_FONT_TEXT  kd_font_get("minecraft.ttf",    12,  fnt_name_2)   // 12 pt = 16 px (Minecraft at 2x)
#macro KD_FONT_NUM   kd_font_get("pressstart2p.ttf", 12,  fnt_name)     // 12 pt = 16 px (Press Start 2P at 2x)
// (the old fonts: #macro KD_FONT_TITLE fnt_name  and  #macro KD_FONT_TEXT fnt_name_2)

/// a .ttf from the Included Files, loaded once (no anti-aliasing, so the pixels stay sharp).
/// If the file is missing, or in a browser (HTML5), it returns _fallback (a normal font asset) instead.
function kd_font_get(_file, _size, _fallback)
{
    static cache = {};
    var _key = _file + "@" + string(_size);
    if (!variable_struct_exists(cache, _key))
    {
        var _f = -1;
        // the HTML5 / web build can't use a .ttf loaded while the game runs (font_add gives a font that draws
        // NOTHING - every text would vanish), so in a browser always use the built-in font asset instead
        // (KD_WEBFONT=1 in the environment: a desktop test run uses the web fonts too, to check web layouts)
        if (os_browser == browser_not_a_browser && file_exists(_file) && environment_get_variable("KD_WEBFONT") != "1")
        {
            font_add_enable_aa(false);
            _f = font_add(_file, _size, false, false, 32, 255);
            font_add_enable_aa(true);
        }
        variable_struct_set(cache, _key, _f);
    }
    var _font = variable_struct_get(cache, _key);
    if (_font == -1 || !font_exists(_font)) return _fallback;
    return _font;
}

/// draw a title with the title font, then go back to the text font
function kd_title_text(_x, _y, _str, _xs, _ys, _ang)
{
    draw_set_font(KD_FONT_TITLE);
    draw_text_transformed(_x, _y, _str, _xs, _ys, _ang);
    draw_set_font(KD_FONT_TEXT);
}

/// the scale to draw _str at: _scale, or smaller if that would be wider than _maxw (current font)
function kd_fit_scale(_str, _scale, _maxw)
{
    var _w = string_width(_str) * _scale;
    if (_w <= _maxw || _w <= 0) return _scale;
    return _scale * _maxw / _w;
}

/// a text scale, made more readable on a phone: with the touch controls on (phones / tablets) small text is
/// lifted halfway to full size (0.6 -> 0.8, 0.75 -> 0.875) - the 1280 x 720 screen is only ~400 px tall there.
/// On PC (no touch) it returns _s unchanged, so the desktop layout stays exactly as it was.
function kd_ts(_s)
{
    if (_s >= 1 || !kd_touch_on()) return _s;
    return _s + (1 - _s) * 0.75;          // phones: small text goes most of the way to full size (readable on a small screen)
}
