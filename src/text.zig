//! The text module defines zui's text primitive.
const std = @import("std");

const raylib = @import("raylib");

const zui = @import("root.zig");

pub const Alignment = enum { left, center, right };

pub const Options = struct {
    font_size: ?f32 = null,
    font_spacing: ?f32 = null,
    visible_glyph_centering: bool = false,

    color: ?raylib.Color = null,
    alignment: Alignment = .left,
};

pub fn render(text: [:0]const u8, rectangle: raylib.Rectangle, theme: *const zui.theme.Theme, options: Options) void {
    std.debug.assert(theme.typography.font.texture.id != 0);
    std.debug.assert(theme.typography.font.baseSize > 0);
    std.debug.assert(std.math.isFinite(rectangle.x));
    std.debug.assert(rectangle.x >= 0);
    std.debug.assert(std.math.isFinite(rectangle.y));
    std.debug.assert(rectangle.y >= 0);
    std.debug.assert(std.math.isFinite(rectangle.width));
    std.debug.assert(rectangle.width >= 0);
    std.debug.assert(std.math.isFinite(rectangle.height));
    std.debug.assert(rectangle.height >= 0);

    const font_size: f32 = options.font_size orelse theme.typography.size;
    const font_spacing: f32 = options.font_spacing orelse theme.typography.spacing;
    const color: raylib.Color = options.color orelse theme.palette.text_primary;

    std.debug.assert(std.math.isFinite(font_size));
    std.debug.assert(font_size > 0);
    std.debug.assert(std.math.isFinite(font_spacing));
    std.debug.assert(font_spacing >= 0);

    // TODO: `raylib.measureTextEx` could become expensive eventually, probably needs to be improved at some point.
    const size: raylib.Vector2 = raylib.measureTextEx(theme.typography.font, text, font_size, font_spacing);

    var text_width: f32 = size.x;
    var visible_glyph_offset_x: f32 = 0;
    if (options.visible_glyph_centering and options.alignment != .left) {
        const codepoint_count: i32 = raylib.getCodepointCount(text);
        std.debug.assert(codepoint_count >= 0);

        if (codepoint_count == 1) {
            const font_scale: f32 = font_size / @as(f32, @floatFromInt(theme.typography.font.baseSize));
            std.debug.assert(std.math.isFinite(font_scale));
            std.debug.assert(font_scale > 0);

            var codepoint_size: i32 = 0;
            const codepoint: i32 = raylib.getCodepoint(text, &codepoint_size);
            std.debug.assert(codepoint_size > 0);

            const glyph: raylib.GlyphInfo = raylib.getGlyphInfo(theme.typography.font, codepoint);
            if (glyph.value == codepoint) {
                const glyph_rectangle: raylib.Rectangle = raylib.getGlyphAtlasRec(theme.typography.font, codepoint);

                visible_glyph_offset_x = @as(f32, @floatFromInt(glyph.offsetX)) * font_scale;
                text_width = glyph_rectangle.width * font_scale;
            }
        }
    }

    const x: f32 = switch (options.alignment) {
        .left => rectangle.x,
        .center => rectangle.x + @max((rectangle.width - text_width) / 2, 0) - visible_glyph_offset_x,
        .right => rectangle.x + @max(rectangle.width - text_width, 0) - visible_glyph_offset_x,
    };
    const y: f32 = rectangle.y + @max((rectangle.height - size.y) / 2, 0);

    const draw_x: f32 = @round(x);
    const draw_y: f32 = @round(y);
    std.debug.assert(std.math.isFinite(draw_x));
    std.debug.assert(std.math.isFinite(draw_y));

    raylib.drawTextEx(theme.typography.font, text, .{ .x = draw_x, .y = draw_y }, font_size, font_spacing, color);
}
