
function normalizeHex(raw) {
    var s = String(raw === undefined || raw === null ? "" : raw).trim().replace(/^#/, "");
    if (!/^[0-9a-fA-F]+$/.test(s))
        return "";
    if (s.length === 8)
        s = s.slice(0, 6);
    if (s.length !== 6)
        return "";
    return "#" + s.toUpperCase();
}

function shotScript() {
    return [
        'kind=$1; dir=$2; out=$3',
        'if [ -z "$dir" ]; then',
        '    base=$(xdg-user-dir PICTURES 2>/dev/null)',
        '    [ -n "$base" ] || base="$HOME/Pictures"',
        '    dir="$base/Screenshots"',
        'fi',
        'mkdir -p -- "$dir" || exit 1',
        'file="$dir/Screenshot_$(date +%Y-%m-%d_%H-%M-%S).png"',
        '[ -e "$file" ] && file="${file%.png}-$$.png"',
        'if [ "$kind" = "region" ]; then',
        '    geom=$(slurp -f "%x,%y %wx%h" </dev/null) || exit 0',
        '    grim -g "$geom" -t png "$file" || exit 1',
        'elif [ -n "$out" ]; then',
        '    grim -o "$out" -t png "$file" || exit 1',
        'else',
        '    grim -t png "$file" || exit 1',
        'fi',
        'wl-copy -t image/png < "$file" >/dev/null 2>&1 || true',
        'printf "%s" "$file"'
    ].join("\n");
}

function colorScript() {
    return [
        'geom=$(slurp -p -f "%x,%y 1x1" </dev/null) || exit 0',
        'hex=$(grim -g "$geom" -t ppm - | magick ppm:- -format "%[hex:p{0,0}]" info:) || exit 1',
        '[ -n "$hex" ] || exit 1',
        'printf "%s" "$hex" | wl-copy >/dev/null 2>&1 || true',
        'printf "%s" "$hex"'
    ].join("\n");
}

if (typeof module !== "undefined" && module.exports)
    module.exports = {
        normalizeHex: normalizeHex,
        shotScript: shotScript,
        colorScript: colorScript
    };
