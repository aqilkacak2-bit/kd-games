/// Sound effects. All sounds are in the "Sounds" folder (snd_*), generated for this project.
/// kd_sfx(snd, [pitch_variation], [gain]) plays a one-shot with a little random pitch so repeats don't sound robotic.

/// false while the browser's sound system isn't ready (phones: until the page has been touched, or when the browser
/// suspended it), or after a sound error in the web build - then the game simply carries on without sound
global.kd_audio_broken = false;
function kd_audio_ok()
{
    if (global.kd_audio_broken) return false;
    if (os_browser == browser_not_a_browser) return true;
    return audio_system_is_initialised() && audio_system_is_available();
}
/// a sound call failed (phone browsers can throw "Failed to construct 'AudioBufferSourceNode'"): no more sound,
/// but the game keeps going
function kd_audio_fail(_e)
{
    global.kd_audio_broken = true;
    show_debug_message("Sound turned off after an error: " + string(is_struct(_e) && variable_struct_exists(_e, "message") ? _e.message : _e));
}

function kd_sfx(_snd, _var, _gain)
{
    if (!kd_audio_ok()) return -1;
    if (!variable_global_exists("kd_sfx_vol") || global.kd_sfx_vol <= 0) return -1;
    if (is_undefined(_var))  _var = 0.05;
    if (is_undefined(_gain)) _gain = 1;
    var _i = -1;
    try
    {
        _i = audio_play_sound(_snd, 5, false);
        audio_sound_pitch(_i, 1 + random_range(-_var, _var));
        audio_sound_gain(_i, _gain * global.kd_sfx_vol, 0);
    }
    catch (_e) { kd_audio_fail(_e); return -1; }
    return _i;
}

/// start / stop the looping lab hum to match the setting
function kd_ambience_update()
{
    if (!kd_audio_ok()) return;
    try
    {
        var _g = 0.35 * global.kd_sfx_vol * global.kd_hum_vol;
        var _want = global.kd_hum_on && _g > 0;
        if (_want && !audio_is_playing(snd_lab_hum))
        {
            var _i = audio_play_sound(snd_lab_hum, 1, true);
            audio_sound_gain(_i, _g, 0);
        }
        else if (_want) audio_sound_gain(snd_lab_hum, _g, 0);      // (the Settings slider: re-level it)
        else if (!_want && audio_is_playing(snd_lab_hum))
        {
            audio_stop_sound(snd_lab_hum);
        }
    }
    catch (_e) { kd_audio_fail(_e); }
}

/// like kd_sfx, but around a base pitch (deep shotgun boom, high blaster zap, ...)
function kd_sfx_p(_snd, _pitch, _var, _gain)
{
    var _i = kd_sfx(_snd, _var, _gain);
    if (_i >= 0) { try { audio_sound_pitch(_i, _pitch * (1 + random_range(-_var, _var))); } catch (_e) { kd_audio_fail(_e); } }
    return _i;
}

// ---------------- main soundtrack: Nocturnal Drive ----------------
#macro KD_MUSIC_VOL 0.5             // music loudness (times the Sound volume setting)
global.kd_music_on = true;          // Settings -> Music
global.kd_music_vol = 1;            // Settings -> Music slider (0 .. 1, times the Master volume kd_sfx_vol)
global.kd_hum_vol   = 1;            // Settings -> Lab hum slider (0 .. 1)
if (!variable_global_exists("kd_hum_on")) global.kd_hum_on = true;

/// start / stop / re-level the looping soundtrack to match the settings (it keeps playing between rooms)
function kd_music_update()
{
    if (!variable_global_exists("kd_sfx_vol")) global.kd_sfx_vol = 1;
    if (!kd_audio_ok()) return;
    try
    {
        var _gain = KD_MUSIC_VOL * global.kd_sfx_vol * global.kd_music_vol;
        var _want = global.kd_music_on && _gain > 0;
        if (_want && !audio_is_playing(snd_music_nocturnal_drive))
        {
            var _i = audio_play_sound(snd_music_nocturnal_drive, 10, true);
            audio_sound_gain(_i, 0, 0);
            audio_sound_gain(_i, _gain, 2000);          // fade in over 2 s
        }
        else if (_want) audio_sound_gain(snd_music_nocturnal_drive, _gain, 300);
        else if (audio_is_playing(snd_music_nocturnal_drive)) audio_stop_sound(snd_music_nocturnal_drive);
    }
    catch (_e) { kd_audio_fail(_e); }
}
