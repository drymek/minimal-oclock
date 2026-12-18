import Toybox.Graphics;
import Toybox.Lang;

class BitmapText {
    private var _atlas as Graphics.BitmapType;
    private var _glyphs as Dictionary<Number, Array<Number>>;

    function initialize(atlas as Graphics.BitmapType, glyphs as Dictionary<Number, Array<Number>>) {
        _atlas = atlas;
        _glyphs = glyphs;
    }

    function width(text as String) as Number {
        var advance = 0;
        var chars = text.toCharArray();
        for (var i = 0; i < chars.size(); i += 1) {
            advance += glyph(chars[i])[6];
        }
        return advance;
    }

    function drawTabularCentered(dc as Graphics.Dc, y as Number, text as String,
            tightening as Array<Number>?) as Void {
        var chars = text.toCharArray();
        var advance = 0;
        for (var i = 0; i < chars.size(); i += 1) {
            advance += glyphAdvance(glyph(chars[i]), i, tightening);
        }
        // Tabular advances and a fixed origin keep every digit slot on the same baseline.
        drawGlyphs(dc, (dc.getWidth() - advance) / 2, y, chars, tightening);
    }

    function draw(dc as Graphics.Dc, x as Number, y as Number, text as String) as Void {
        drawGlyphs(dc, x, y, text.toCharArray(), null);
    }

    private function drawGlyphs(dc as Graphics.Dc, x as Number, y as Number,
            chars as Array<Char>, tightening as Array<Number>?) as Void {
        for (var i = 0; i < chars.size(); i += 1) {
            var g = glyph(chars[i]);
            if (g[2] > 0) {
                var gx = x + g[4];
                var gy = y + g[5];
                dc.setClip(gx, gy, g[2], g[3]);
                dc.drawBitmap(gx - g[0], gy - g[1], _atlas);
            }
            x += glyphAdvance(g, i, tightening);
        }
        dc.clearClip();
    }

    private function glyphAdvance(g as Array<Number>, index as Number, tightening as Array<Number>?) as Number {
        return g[6] - (tightening == null ? 0 : tightening[index]);
    }

    private function glyph(ch as Char) as Array<Number> {
        return _glyphs[ch.toNumber()] as Array<Number>;
    }
}
