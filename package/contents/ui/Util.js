.pragma library

// Ruta local a partir de una URL file:// (deshace el %-encoding)
function localPath(url) {
    return decodeURIComponent(String(url).replace(/^file:\/\//, ""));
}

// URL file:// segura a partir de una ruta (espacios, #, ?, tildes...)
function fileUrl(path) {
    return "file://" + path.split("/").map(encodeURIComponent).join("/");
}

// Entrecomilla un argumento para el shell
function shQuote(s) {
    return "'" + String(s).replace(/'/g, "'\\''") + "'";
}

// Interpreta la salida de themes.sh -> { userDir, themes: [{id, name, dir, images: [url...]}] }
function parseThemes(stdout) {
    var result = { userDir: "", themes: [] };
    var lines = String(stdout).split("\n");
    for (var i = 0; i < lines.length; ++i) {
        var line = lines[i];
        if (line === "") continue;
        var cols = line.split("\t");
        if (cols[0] === "#user") {
            result.userDir = cols[1] || "";
            continue;
        }
        if (cols.length < 3) continue;
        var dir = cols[1];
        var images = [];
        for (var j = 2; j < cols.length; ++j) {
            if (cols[j] !== "") images.push(fileUrl(dir + "/" + cols[j]));
        }
        if (images.length > 0) {
            result.themes.push({ id: cols[0], name: cols[0], dir: dir, images: images });
        }
    }
    result.themes.sort(function (a, b) { return a.name.localeCompare(b.name); });
    return result;
}

// Elige el tema configurado; si ya no existe, "default" o el primero
function pickTheme(themes, id) {
    var fallback = null;
    for (var i = 0; i < themes.length; ++i) {
        if (themes[i].id === id) return themes[i];
        if (themes[i].id === "default") fallback = themes[i];
    }
    return fallback || (themes.length > 0 ? themes[0] : null);
}
