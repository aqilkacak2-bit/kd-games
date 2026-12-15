// kd_img: lets the player pick a picture (web only). It's shrunk to a small PNG data URL the game loads
// with sprite_add and shows above the player's head (and sends to the other players online).
var kd_img_data = "", kd_img_new = 0, kd_img_want = 0, kd_img_inp = null, kd_img_wt = null;
function kd_img_make_input()
{
    if (kd_img_inp) return kd_img_inp;
    var i = document.createElement("input");
    i.type = "file"; i.accept = "image/*"; i.style.display = "none";
    i.addEventListener("change", function () { kd_img_want = 0; var f = i.files && i.files[0]; if (f) kd_img_read(f); i.value = ""; });
    i.addEventListener("cancel", function () { kd_img_want = 0; });
    document.body.appendChild(i);
    kd_img_inp = i;
    return i;
}
function kd_img_read(f)
{
    var r = new FileReader();
    r.onload = function ()
    {
        var im = new Image();
        im.onload = function ()
        {
            var sizes = [128, 112, 96, 80, 64, 48], out = "";   // head image: sharp (sent in pieces online)
            for (var k = 0; k < sizes.length; k++)
            {
                var S = sizes[k], sc = S / Math.max(im.width, im.height);
                var w = Math.max(1, Math.round(im.width * sc)), h = Math.max(1, Math.round(im.height * sc));
                var c = document.createElement("canvas"); c.width = w; c.height = h;
                var g = c.getContext("2d"); g.imageSmoothingEnabled = true; g.drawImage(im, 0, 0, w, h);
                out = c.toDataURL("image/png");
                if (out.length <= 16000) break;
                var wp = c.toDataURL("image/webp", 0.85);
                if (wp.indexOf("data:image/webp") == 0 && wp.length <= 16000) { out = wp; break; }
            }
            if (out.length <= 16000) { kd_img_data = out; kd_img_new = 1; }
        };
        im.src = r.result;
    };
    r.readAsDataURL(f);
}
// a tap that the browser didn't count as a click (some phones): open the picker on the next tap instead
document.addEventListener("pointerup", function () { if (kd_img_want) { kd_img_want = 0; try { kd_img_make_input().click(); } catch (e) {} } }, true);
window.addEventListener("blur", function () { kd_img_want = 0; });
function kd_img_pick()
{
    kd_img_want = 1;
    clearTimeout(kd_img_wt); kd_img_wt = setTimeout(function () { kd_img_want = 0; }, 4000);
    try { kd_img_make_input().click(); } catch (e) { }
    return 0;
}
function kd_img_ready() { if (kd_img_new) { kd_img_new = 0; return 1; } return 0; }
function kd_img_get() { return kd_img_data; }


// ======================================================================= PHOTO IN CHAT
// kd_photo_pick(): pick a picture to send in chat. It's shrunk (up to 96 px) to fit one online message.
var kd_photo_data = "", kd_photo_new = 0, kd_photo_inp = null;
function kd_photo_shrink(im)
{
    var sizes = [320, 288, 256, 224, 192, 160, 128, 96], out = "";   // chat photo: sharp (sent in pieces online)
    for (var k = 0; k < sizes.length; k++)
    {
        var S = sizes[k], sc = Math.min(1, S / Math.max(im.width, im.height));
        var w = Math.max(1, Math.round(im.width * sc)), h = Math.max(1, Math.round(im.height * sc));
        var c = document.createElement("canvas"); c.width = w; c.height = h;
        var g = c.getContext("2d"); g.imageSmoothingEnabled = true; g.drawImage(im, 0, 0, w, h);
        var wp = c.toDataURL("image/webp", 0.8);
        if (wp.indexOf("data:image/webp") == 0 && wp.length <= 40000) return wp;
        var jp = c.toDataURL("image/jpeg", 0.8);
        if (jp.length <= 40000) return jp;
        out = "";
    }
    return out;
}
function kd_photo_pick()
{
    if (Date.now() - kd_photo_direct < 1500) return 0;   // (already opened by the tap itself)
    if (!kd_photo_inp)
    {
        var i = document.createElement("input");
        i.type = "file"; i.accept = "image/*"; i.style.display = "none";
        i.addEventListener("change", function ()
        {
            var f = i.files && i.files[0]; i.value = "";
            if (!f) return;
            var r = new FileReader();
            r.onload = function () { var im = new Image(); im.onload = function () { var o = kd_photo_shrink(im); if (o) { kd_photo_data = o; kd_photo_new = 1; } }; im.src = r.result; };
            r.readAsDataURL(f);
        });
        document.body.appendChild(i);
        kd_photo_inp = i;
    }
    kd_photo_want = 1; setTimeout(function () { kd_photo_want = 0; }, 4000);
    try { kd_photo_inp.click(); } catch (e) { }
    return 0;
}
// (some phones don't count the game's tap as a click: open the picker on the next tap)
var kd_photo_want = 0;
document.addEventListener("pointerup", function () { if (kd_photo_want && kd_photo_inp) { kd_photo_want = 0; try { kd_photo_inp.click(); } catch (e) {} } }, true);
function kd_photo_ready() { if (kd_photo_new) { kd_photo_new = 0; return 1; } return 0; }
function kd_photo_get() { return kd_photo_data; }

// ======================================================================= VOICE CHAT
// The mic is recorded, cut to 8000 Hz, packed as 8-bit mu-law (telephone quality) and handed to the game in
// ~200 ms chunks (base64) that go through the online lobby like any other message. Other players' chunks are
// played back one after another per player. Silence isn't sent.
var KD_VR = 8000;
var kd_vc = { ctx: null, stream: null, node: null, src: null, state: 0, buf: [], level: 0, hang: 0, play: {} };
function kd_vc_ctx()
{
    if (!kd_vc.ctx) { var AC = window.AudioContext || window.webkitAudioContext; if (!AC) return null; kd_vc.ctx = new AC(); }
    if (kd_vc.ctx.state == "suspended") { try { kd_vc.ctx.resume(); } catch (e) { } }
    return kd_vc.ctx;
}
// browsers only let sound start after a tap / key: wake the audio on the first one
["pointerdown", "keydown", "touchstart"].forEach(function (ev) { document.addEventListener(ev, function () { if (kd_vc.ctx && kd_vc.ctx.state == "suspended") { try { kd_vc.ctx.resume(); } catch (e) { } } }, true); });

function kd_mulaw_enc(s)
{
    var BIAS = 0x84, CLIP = 32635, sign = 0;
    s = Math.max(-32768, Math.min(32767, Math.round(s * 32767)));
    if (s < 0) { s = -s; sign = 0x80; }
    if (s > CLIP) s = CLIP;
    s += BIAS;
    var exp = 7;
    for (var m = 0x4000; (s & m) == 0 && exp > 0; m >>= 1) exp--;
    var man = (s >> (exp + 3)) & 0x0F;
    return (~(sign | (exp << 4) | man)) & 0xFF;
}
var kd_mulaw_tab = (function () { var t = new Float32Array(256); for (var i = 0; i < 256; i++) { var u = ~i & 0xFF, sign = u & 0x80, exp = (u >> 4) & 7, man = u & 0x0F; var s = (((man << 3) + 0x84) << exp) - 0x84; t[i] = (sign ? -s : s) / 32768; } return t; })();

// The mic is set up ONCE and then kept: turning voice off only pauses it (the track is disabled and nothing is
// sent), turning it on again just resumes. (Building a new recorder every time could leave two running at once -
// doubled, garbled audio - and made phones ask for the mic again.)
function kd_voice_start()
{
    if (kd_vc.state == 2) return 0;
    if (kd_vc.node && kd_vc.stream)                                   // already set up: just resume
    {
        kd_vc.stream.getTracks().forEach(function (t) { t.enabled = true; });
        kd_vc.buf = []; kd_vc.hang = 0; kd_vc.paused = false;
        kd_vc_ctx();
        kd_vc.state = 2;
        return 0;
    }
    if (kd_vc.state == 1) { kd_vc.paused = false; return 0; }          // still asking for the mic: just want it on
    var ctx = kd_vc_ctx();
    if (!ctx || !navigator.mediaDevices || !navigator.mediaDevices.getUserMedia) { kd_vc.state = -1; return 0; }
    kd_vc.state = 1; kd_vc.paused = false;
    var gen = (kd_vc.gen = (kd_vc.gen || 0) + 1);
    navigator.mediaDevices.getUserMedia({ audio: { echoCancellation: true, noiseSuppression: true, autoGainControl: true, channelCount: 1 } }).then(function (st)
    {
        if (gen != kd_vc.gen || kd_vc.node) { st.getTracks().forEach(function (t) { t.stop(); }); return; }   // (an older request)
        kd_vc.stream = st;
        kd_vc.src = ctx.createMediaStreamSource(st);
        var node = ctx.createScriptProcessor(2048, 1, 1);
        var step = ctx.sampleRate / KD_VR, pos = 0;
        node.onaudioprocess = function (e)
        {
            var o = e.outputBuffer.getChannelData(0); for (var k = 0; k < o.length; k++) o[k] = 0;
            if (kd_vc.paused) { pos = 0; kd_vc.level = 0; return; }
            var d = e.inputBuffer.getChannelData(0), peak = 0;
            for (var i = 0; i < d.length; i++) { var a = Math.abs(d[i]); if (a > peak) peak = a; }
            kd_vc.level = Math.max(peak, kd_vc.level * 0.85);
            while (pos < d.length)
            {
                var a0 = Math.floor(pos), a1 = Math.min(d.length, Math.floor(pos + step)), sum = 0, n = 0;
                for (var j = a0; j < Math.max(a0 + 1, a1); j++) { sum += d[j]; n++; }
                kd_vc.buf.push(kd_mulaw_enc(sum / n * 1.4));
                pos += step;
            }
            pos -= d.length;
            if (kd_vc.buf.length > KD_VR * 2) kd_vc.buf.splice(0, kd_vc.buf.length - KD_VR);
        };
        kd_vc.src.connect(node);
        node.connect(ctx.destination);
        kd_vc.node = node;
        if (kd_vc.paused) { st.getTracks().forEach(function (t) { t.enabled = false; }); kd_vc.state = 0; }   // turned off while asking
        else kd_vc.state = 2;
    }).catch(function () { if (gen == kd_vc.gen) kd_vc.state = -1; });
    return 0;
}
function kd_voice_stop()
{
    kd_vc.paused = true;
    if (kd_vc.stream) kd_vc.stream.getTracks().forEach(function (t) { t.enabled = false; });
    kd_vc.buf = []; kd_vc.level = 0; kd_vc.hang = 0;
    if (kd_vc.state == 2) kd_vc.state = 0;
    return 0;
}
/// 0 off, 1 asking for the mic, 2 on, -1 not allowed / no mic
function kd_voice_state() { return kd_vc.state; }
function kd_voice_level() { return kd_vc.level; }
/// the next ~200 ms of my voice as base64 ("" = nothing to send yet, or silence)
function kd_voice_take()
{
    if (kd_vc.state != 2 || kd_vc.paused || kd_vc.buf.length < 1600) return "";
    var ch = kd_vc.buf.splice(0, 1600);
    var loud = 0;
    for (var i = 0; i < ch.length; i += 4) { var v = Math.abs(kd_mulaw_tab[ch[i]]); if (v > loud) loud = v; }
    kd_stt_feed(ch, loud);                                             // (captions)
    if (loud > 0.04) kd_vc.hang = 3; else if (kd_vc.hang > 0) kd_vc.hang--; else return "";   // talking (+ a short tail), else don't send
    var s = ""; for (var k = 0; k < ch.length; k++) s += String.fromCharCode(ch[k]);
    return btoa(s);
}
/// play a chunk from player _id (queued after their previous chunk)
function kd_voice_play(id, b64)
{
    var ctx = kd_vc_ctx();
    if (!ctx || ctx.state != "running") return 0;
    var raw; try { raw = atob(b64); } catch (e) { return 0; }
    if (raw.length < 8 || raw.length > 4000) return 0;
    var buf = ctx.createBuffer(1, raw.length, KD_VR), d = buf.getChannelData(0);
    for (var i = 0; i < raw.length; i++) d[i] = kd_mulaw_tab[raw.charCodeAt(i)];
    var src = ctx.createBufferSource(); src.buffer = buf;
    var p = kd_vc.play[id] || (kd_vc.play[id] = { t: 0, g: null });
    if (!p.g) { p.g = ctx.createGain(); p.g.gain.value = 1.3; p.g.connect(ctx.destination); }
    src.connect(p.g);
    var now = ctx.currentTime;
    if (p.t < now + 0.05 || p.t > now + 1.2) p.t = now + 0.15;   // first chunk / fell behind / too far ahead: a small buffer
    src.start(p.t);
    p.t += buf.duration;
    return 0;
}

// Phones only open a file picker from inside the tap itself, and the game reacts a frame later - so the game tells
// us where the PHOTO button is (GUI 1280 x 720) and a tap there opens the picker right away.
var kd_photo_zone = null, kd_photo_direct = 0;
function kd_photo_zone_set(x1, y1, x2, y2) { kd_photo_zone = (x2 > x1) ? [x1, y1, x2, y2] : null; return 0; }
document.addEventListener("pointerup", function (e)
{
    if (!kd_photo_zone) return;
    var cv = document.getElementById("canvas") || document.querySelector("canvas");
    if (!cv) return;
    var r = cv.getBoundingClientRect();
    if (r.width < 1 || r.height < 1) return;
    var gx = (e.clientX - r.left) / r.width * 1280, gy = (e.clientY - r.top) / r.height * 720, z = kd_photo_zone;
    if (gx >= z[0] && gx <= z[2] && gy >= z[1] && gy <= z[3]) { kd_photo_pick(); kd_photo_direct = Date.now(); }
}, true);


// ======================================================================= PHONE TYPING BAR
// Replaces the browser's plain pop-up box (get_string_async) on the web: a chat bar in the game's style that sits
// just above the phone keyboard - a big text field, a character counter, SEND and X, and quick-message chips.
// kd_txt_open(title, text, maxlen, chips) -> kd_txt_state(): 1 open, 2 sent (kd_txt_get()), 3 cancelled
var kd_txt = { el: null, inp: null, ttl: null, cnt: null, chips: null, state: 0, val: "" };
var KD_TXT_QUICK = ["Hi!", "GG", "Duel?", "Nice!", "LOL", "Wait for me", "Follow me", "Thanks!", "Let's go!", "Bye!"];
function kd_txt_build()
{
    if (kd_txt.el) return;
    var st = document.createElement("style");
    st.textContent =
        "#kdtxt{position:fixed;left:50%;top:50%;transform:translate(-50%,-50%);width:min(620px,calc(100vw - 24px));box-sizing:border-box;z-index:2147483000;display:none;padding:10px 12px;" +
        "background:#0b0c12f2;border:2px solid #4ed6c8;border-radius:6px;box-shadow:0 0 0 100vmax #0006,0 0 24px #4ed6c866;font-family:'Courier New',monospace;}" +
        "#kdtxt .row{display:flex;gap:8px;align-items:center}" +
        "#kdtxt .ttl{color:#eef0f6;font-weight:bold;font-size:13px;letter-spacing:2px;text-shadow:0 0 6px #4ed6c8;white-space:nowrap}" +
        "#kdtxt .cnt{color:#585e72;font-size:12px;margin-left:auto}" +
        "#kdtxt input{flex:1;min-width:0;font-size:18px;font-family:inherit;font-weight:bold;color:#fff;background:#0b0c12;border:1px solid #485062;" +
        "border-radius:3px;padding:10px 10px;outline:none;caret-color:#4ed6c8}" +
        "#kdtxt input:focus{border-color:#4ed6c8;box-shadow:0 0 0 1px #4ed6c8,0 0 12px #4ed6c866}" +
        "#kdtxt button{font-family:inherit;font-weight:bold;font-size:16px;border-radius:3px;padding:10px 14px;background:#0b0c12;cursor:pointer}" +
        "#kdtxt .send{color:#0b0c12;background:#4ed6c8;border:1px solid #4ed6c8;box-shadow:0 0 10px #4ed6c866}" +
        "#kdtxt .x{color:#f0607c;border:1px solid #aa4660}" +
        "#kdtxt .chips{display:flex;gap:6px;overflow-x:auto;padding:6px 0 2px;scrollbar-width:none}" +
        "#kdtxt .chips::-webkit-scrollbar{display:none}" +
        "#kdtxt .chip{flex:none;font-size:14px;padding:6px 10px;color:#b8bece;border:1px solid #485062;background:#161822}" +
        "#kdtxt .chip:active{color:#0b0c12;background:#4ed6c8;border-color:#4ed6c8}";
    document.head.appendChild(st);
    var el = document.createElement("div"); el.id = "kdtxt";
    el.innerHTML = '<div class="row" style="margin-bottom:6px"><span class="ttl"></span><span class="cnt"></span></div>' +
        '<div class="row"><input type="text" autocomplete="off" autocorrect="on" spellcheck="false" enterkeyhint="send"><button class="send">SEND</button><button class="x">&#x2715;</button></div>' +
        '<div class="chips"></div>';
    document.body.appendChild(el);
    kd_txt.el = el; kd_txt.inp = el.querySelector("input"); kd_txt.ttl = el.querySelector(".ttl"); kd_txt.cnt = el.querySelector(".cnt"); kd_txt.chips = el.querySelector(".chips");
    var inp = kd_txt.inp;
    // keys typed here are for the text field only - the game must not see them (it would move / shoot / open menus)
    ["keydown", "keyup", "keypress"].forEach(function (ev)
    {
        inp.addEventListener(ev, function (e)
        {
            e.stopPropagation();
            if (ev == "keydown" && e.key == "Enter") { e.preventDefault(); kd_txt_finish(2); }
            if (ev == "keydown" && e.key == "Escape") { e.preventDefault(); kd_txt_finish(3); }
        });
    });
    inp.addEventListener("input", function () { kd_txt.cnt.textContent = inp.value.length + "/" + inp.maxLength; });
    ["pointerdown", "pointerup", "touchstart", "touchend", "mousedown", "mouseup", "click"].forEach(function (ev) { el.addEventListener(ev, function (e) { e.stopPropagation(); }); });
    el.querySelector(".send").addEventListener("click", function () { kd_txt_finish(2); });
    el.querySelector(".x").addEventListener("click", function () { kd_txt_finish(3); });
    // keep the bar just above the phone keyboard
    if (window.visualViewport)
    {
        var place = function () { if (!kd_txt.el) return; var vv = window.visualViewport; kd_txt.el.style.top = (vv.offsetTop + vv.height / 2) + "px"; };   // the middle of what's visible above the keyboard
        window.visualViewport.addEventListener("resize", place); window.visualViewport.addEventListener("scroll", place);
    }
}
function kd_txt_finish(st)
{
    if (kd_txt.state != 1) return;
    kd_txt.val = kd_txt.inp.value.slice(0, kd_txt.inp.maxLength);
    kd_txt.state = st;
    kd_txt.el.style.display = "none";
    try { kd_txt.inp.blur(); } catch (e) { }
}
function kd_txt_open(title, text, maxlen, chips)
{
    kd_txt_build();
    kd_txt.state = 1; kd_txt.val = "";
    kd_txt.ttl.textContent = String(title).toUpperCase();
    kd_txt.inp.maxLength = Math.max(1, maxlen | 0);
    kd_txt.inp.value = String(text || "");
    kd_txt.cnt.textContent = kd_txt.inp.value.length + "/" + kd_txt.inp.maxLength;
    kd_txt.chips.innerHTML = "";
    kd_txt.chips.style.display = chips ? "flex" : "none";
    if (chips) KD_TXT_QUICK.forEach(function (q)
    {
        var b = document.createElement("button"); b.className = "chip"; b.textContent = q;
        b.addEventListener("click", function () { kd_txt.inp.value = q; kd_txt_finish(2); });
        kd_txt.chips.appendChild(b);
    });
    kd_txt.el.style.display = "block";
    try { kd_txt.inp.focus(); kd_txt.inp.select(); } catch (e) { }
    return 0;
}
function kd_txt_state() { return kd_txt.state; }
function kd_txt_get() { var v = kd_txt.val; kd_txt.state = 0; return v; }
function kd_txt_close() { if (kd_txt.state == 1) kd_txt_finish(3); kd_txt.state = 0; return 0; }
// (the bar is open but the keyboard didn't come up - some phones only allow that from a tap: the next tap on the game focuses it)
document.addEventListener("pointerup", function () { if (kd_txt.state == 1 && document.activeElement != kd_txt.inp) { try { kd_txt.inp.focus(); } catch (e) { } } }, true);

// ======================================================================= VOICE -> TEXT (live captions)
// While the mic is on, each spoken sentence (from the same audio voice chat sends) is cut out at the pause after it,
// made into a small WAV and sent to the game's speech-to-text worker (Cloudflare Workers AI, Whisper).
// Works the same in every browser and on phones (no second use of the mic).
// kd_stt_take() gives the next sentence ("" = none); kd_stt_state(): 0 idle, 1 hearing speech, 2 waiting for text, -1 failing
var KD_STT_URL = "https://kd-stt.out22.workers.dev/";
var kd_stt = { seg: [], quiet: 0, talk: 0, q: [], busy: 0, fails: 0 };
function kd_stt_feed(ch, loud)
{
    if (loud > 0.04) { kd_stt.seg.push(ch); kd_stt.quiet = 0; kd_stt.talk++; }
    else if (kd_stt.seg.length) { kd_stt.seg.push(ch); kd_stt.quiet++; }
    // a pause of ~0.8 s ends the sentence (or it's cut at 12 s)
    if (kd_stt.seg.length && (kd_stt.quiet >= 4 || kd_stt.seg.length >= 60))
    {
        var seg = kd_stt.seg, talk = kd_stt.talk;
        kd_stt.seg = []; kd_stt.quiet = 0; kd_stt.talk = 0;
        if (talk >= 2) kd_stt_send(seg);                       // (at least ~0.4 s of real speech)
    }
}
function kd_stt_send(seg)
{
    if (kd_stt.busy > 2 || kd_stt.fails > 6) return;
    var n = 0; seg.forEach(function (c) { n += c.length; });
    var wav = new DataView(new ArrayBuffer(44 + n * 2));
    var w = function (o, t) { for (var k = 0; k < t.length; k++) wav.setUint8(o + k, t.charCodeAt(k)); };
    w(0, "RIFF"); wav.setUint32(4, 36 + n * 2, true); w(8, "WAVEfmt "); wav.setUint32(16, 16, true); wav.setUint16(20, 1, true); wav.setUint16(22, 1, true);
    wav.setUint32(24, KD_VR, true); wav.setUint32(28, KD_VR * 2, true); wav.setUint16(32, 2, true); wav.setUint16(34, 16, true); w(36, "data"); wav.setUint32(40, n * 2, true);
    var o = 44;
    seg.forEach(function (c) { for (var k = 0; k < c.length; k++) { var v = Math.max(-1, Math.min(1, kd_mulaw_tab[c[k]])); wav.setInt16(o, v * 32767, true); o += 2; } });
    kd_stt.busy++;
    fetch(KD_STT_URL + "?l=" + encodeURIComponent((navigator.language || "").slice(0, 2)), { method: "POST", headers: { "Content-Type": "audio/wav" }, body: wav.buffer })
        .then(function (r) { return r.json(); })
        .then(function (j) { kd_stt.busy--; kd_stt.fails = 0; var t = String((j && j.text) || "").trim(); if (t) kd_stt.q.push(t.slice(0, 120)); })
        .catch(function () { kd_stt.busy--; kd_stt.fails++; });
}
function kd_stt_take() { return kd_stt.q.length ? kd_stt.q.shift() : ""; }
function kd_stt_state() { return kd_stt.fails > 6 ? -1 : (kd_stt.busy ? 2 : (kd_stt.seg.length ? 1 : 0)); }
