/**
 * Utility-surface helpers: the screenshot/colour shell scripts and the hex
 * cleanup the colour picker needs. The scripts stay in one place so the surface
 * only passes argv (`kind`, directory, output) and never builds shell text
 * around user data; every value arrives as `$1`..`$4`.
 *
 * `shotScript` saves under `Screenshots/` with a second-resolution timestamp,
 * adds a suffix when two captures land in the same second, then copies the PNG
 * to the clipboard. `colorScript` picks one pixel with slurp, reads its hex and
 * copies it. Both print their result on stdout, which the surface turns into a
 * notification and its last-result row.
 */

function normalizeHex(raw) {
    var s = String(raw === undefined || raw === null ? "" : raw).trim().replace(/^#/, "");
    if (!/^[0-9a-fA-F]+$/.test(s))
        return "";
    /* ImageMagick can append an alpha pair; the picker only wants RGB. */
    if (s.length === 8)
        s = s.slice(0, 6);
    if (s.length !== 6)
        return "";
    return "#" + s.toUpperCase();
}

function shotScript() {
    return [
        'kind=$1; dir=$2; out=$3',
        'mkdir -p -- "$dir" || exit 1',
        'file="$dir/Screenshot_$(date +%Y-%m-%d_%H-%M-%S).png"',
        '[ -e "$file" ] && file="${file%.png}-$$.png"',
        'if [ "$kind" = "region" ]; then',
        '    geom=$(slurp -f "%x,%y %wx%h") || exit 0',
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
        'geom=$(slurp -p -f "%x,%y 1x1") || exit 0',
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
