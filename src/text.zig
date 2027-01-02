//! The text module defines zui's text primitive.
const std = @import("std");

const raylib = @import("raylib");

const zui = @import("root.zig");

pub const Alignment = enum { left, center, right };

pub const Options = struct {
    text: [:0]const u8,

    font_size: ?f32 = null,
    font_spacing: ?f32 = null,
    visible_glyph_centering: bool = false,

    color: ?raylib.Color = null,
    alignment: Alignment = .left,
};

pub fn render(orchestrator: *const zui.Orchestrator, rectangle: raylib.Rectangle, options: Options) void {
    std.debug.assert(std.math.isFinite(rectangle.x));
    std.debug.assert(rectangle.x >= 0);
    std.debug.assert(std.math.isFinite(rectangle.y));
    std.debug.assert(rectangle.y >= 0);
    std.debug.assert(std.math.isFinite(rectangle.width));
    std.debug.assert(rectangle.width >= 0);
    std.debug.assert(std.math.isFinite(rectangle.height));
    std.debug.assert(rectangle.height >= 0);

    const font_size: f32 = options.font_size orelse orchestrator.theme.typography.size;
    std.debug.assert(std.math.isFinite(font_size));
    std.debug.assert(font_size > 0);
    const font_spacing: f32 = options.font_spacing orelse orchestrator.theme.typography.spacing;
    std.debug.assert(std.math.isFinite(font_spacing));
    std.debug.assert(font_spacing >= 0);
    const color: raylib.Color = options.color orelse orchestrator.theme.palette.text_primary;

    // TODO: `raylib.measureTextEx` could become expensive eventually, probably needs to be improved at some point.
    const size: raylib.Vector2 = raylib.measureTextEx(orchestrator.theme.typography.font, options.text, font_size, font_spacing);

    var text_width: f32 = size.x;
    var visible_glyph_offset_x: f32 = 0;
    if (options.visible_glyph_centering and options.alignment != .left) {
        const codepoint_count: i32 = raylib.getCodepointCount(options.text);
        std.debug.assert(codepoint_count >= 0);

        if (codepoint_count == 1) {
            const font_scale: f32 = font_size / @as(f32, @floatFromInt(orchestrator.theme.typography.font.baseSize));
            std.debug.assert(std.math.isFinite(font_scale));
            std.debug.assert(font_scale > 0);

            var codepoint_size: i32 = 0;
            const codepoint: i32 = raylib.getCodepoint(options.text, &codepoint_size);
            std.debug.assert(codepoint_size > 0);

            const glyph: raylib.GlyphInfo = raylib.getGlyphInfo(orchestrator.theme.typography.font, codepoint);
            if (glyph.value == codepoint) {
                const glyph_rectangle: raylib.Rectangle = raylib.getGlyphAtlasRec(orchestrator.theme.typography.font, codepoint);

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

    raylib.drawTextEx(orchestrator.theme.typography.font, options.text, .{ .x = draw_x, .y = draw_y }, font_size, font_spacing, color);
}
