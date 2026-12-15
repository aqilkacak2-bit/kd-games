# KDlab1 - playable web build

The HTML5 export of the GameMaker project in `../KDlab1` (the same build as https://kdgames.pages.dev).
Serve this folder with any static web server and open `index.html`, for example:

    python -m http.server 8000

Opening `index.html` straight from disk does not work: browsers block the game's files over `file://`.
Saves are kept in the browser per web address, so progress does not carry over between sites.
