//! The button module defines zui's button widget, an interactive label that reports clicks and holds.
const std = @import("std");

const raylib = @import("raylib");

const zui = @import("root.zig");

pub const Options = struct {
    label: [:0]const u8,

    font_size: ?f32 = null,
    font_spacing: ?f32 = null,
    visible_glyph_centering: bool = false,

    background_color: ?raylib.Color = null,
    background_hovered_color: ?raylib.Color = null,
    background_active_color: ?raylib.Color = null,

    label_color: ?raylib.Color = null,
    label_hovered_color: ?raylib.Color = null,
    label_active_color: ?raylib.Color = null,
    label_alignment: zui.text.Alignment = .center,
    underline_color: ?raylib.Color = null,
};

pub const Result = struct {
    /// A click action happened (raylib.isMouseButtonReleased).
    clicked: bool = false,
    /// A hold action happened (raylib.isMouseButtonDown).
    held: bool = false,
};

pub fn render(orchestrator: *zui.Orchestrator, rectangle: raylib.Rectangle, options: Options) Result {
    std.debug.assert(std.math.isFinite(rectangle.x));
    std.debug.assert(rectangle.x >= 0);
    std.debug.assert(std.math.isFinite(rectangle.y));
    std.debug.assert(rectangle.y >= 0);
    std.debug.assert(std.math.isFinite(rectangle.width));
    std.debug.assert(rectangle.width >= 0);
    std.debug.assert(std.math.isFinite(rectangle.height));
    std.debug.assert(rectangle.height >= 0);

    const label_font_size: f32 = options.font_size orelse orchestrator.theme.typography.size;
    std.debug.assert(std.math.isFinite(label_font_size));
    std.debug.assert(label_font_size > 0);
    const label_font_spacing: f32 = options.font_spacing orelse orchestrator.theme.typography.spacing;
    std.debug.assert(std.math.isFinite(label_font_spacing));
    std.debug.assert(label_font_spacing >= 0);
    const label_color: raylib.Color = options.label_color orelse orchestrator.theme.palette.accent_link;
    const label_hovered_color: raylib.Color = options.label_hovered_color orelse label_color;
    const label_active_color: raylib.Color = options.label_active_color orelse orchestrator.theme.palette.accent_link_active;

    const id: zui.Id = orchestrator.get_id(options.label);
    const item_state: zui.ItemState = orchestrator.update_item(rectangle, id, .{});

    if (item_state.hovered) {
        orchestrator.request_cursor(.pointing_hand);
    }

    // handles the mouse action.
    var result: Result = .{};
    if (item_state.claimed) {
        if (item_state.hovered) result.clicked = orchestrator.mouse_state.released;

        result.held = orchestrator.mouse_state.held;
    }

    // draws the background for the current interaction state, if configured.
    var background_color: ?raylib.Color = options.background_color;
    if (item_state.claimed) {
        background_color = options.background_active_color orelse background_color;
    } else {
        if (item_state.hovered) {
            background_color = options.background_hovered_color orelse background_color;
        }
    }
    if (background_color) |resolved_background_color| {
        raylib.drawRectangleRec(rectangle, resolved_background_color);
    }

    // buttons are but a colored text on an optional background right now.
    var color: raylib.Color = label_color;
    if (item_state.claimed) {
        color = label_active_color;
    } else {
        if (item_state.hovered) {
            color = label_hovered_color;
        }
    }
    zui.text.render(orchestrator, rectangle, .{
        .text = options.label,
        .color = color,
        .alignment = options.label_alignment,
        .font_size = label_font_size,
        .font_spacing = label_font_spacing,
        .visible_glyph_centering = options.visible_glyph_centering,
    });

    if (item_state.hovered) {
        // if hovered and the option is enabled, draw the underline below the button's label, slightly offset to the right.
        if (options.underline_color) |underline_color| {
            const label_size: raylib.Vector2 = raylib.measureTextEx(orchestrator.theme.typography.font, options.label, label_font_size, label_font_spacing);
            const underline_x: f32 = switch (options.label_alignment) {
                .left => rectangle.x,
                .center => rectangle.x + @max((rectangle.width - label_size.x) / 2, 0),
                .right => rectangle.x + @max(rectangle.width - label_size.x, 0),
            };

            const label_y: f32 = rectangle.y + @max((rectangle.height - label_size.y) / 2, 0);
            const underline_y: f32 = @round(label_y + label_size.y) + 1;

            const underline_start_x: f32 = @round(underline_x) + 4;
            const underline_end_x: f32 = @round(underline_x + label_size.x) + 4;

            raylib.drawLineV(
                .{ .x = underline_start_x, .y = underline_y },
                .{ .x = underline_end_x, .y = underline_y },
                underline_color,
            );
        }
    }

    return result;
}

// TODO: implement tests
