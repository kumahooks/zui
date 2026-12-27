//! The button module defines zui's button widget, an interactive label that reports clicks and holds.
const std = @import("std");

const raylib = @import("raylib");

const zui = @import("root.zig");

pub const Options = struct {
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
};

pub const Result = struct {
    /// A click action happened (raylib.isMouseButtonReleased).
    clicked: bool = false,
    /// A hold action happened (raylib.isMouseButtonDown).
    held: bool = false,
};

pub fn render(orchestrator: *zui.Orchestrator, label: [:0]const u8, rectangle: raylib.Rectangle, theme: *const zui.theme.Theme, options: Options) Result {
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

    const label_size: f32 = options.font_size orelse theme.typography.size;
    const label_spacing: f32 = options.font_spacing orelse theme.typography.spacing;
    const label_color: raylib.Color = options.label_color orelse theme.palette.accent_link;
    const label_hovered_color: raylib.Color = options.label_hovered_color orelse theme.palette.text_primary;
    const label_active_color: raylib.Color = options.label_active_color orelse theme.palette.text_strong;

    std.debug.assert(std.math.isFinite(label_size));
    std.debug.assert(label_size > 0);
    std.debug.assert(std.math.isFinite(label_spacing));
    std.debug.assert(label_spacing >= 0);

    const id: zui.Id = orchestrator.get_id(label);
    // updates the hovered and claimed status based on mouse position and the button's slot area.
    const item_state: zui.ItemState = orchestrator.update_item(rectangle, id);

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
    zui.text.render(label, rectangle, theme, .{
        .color = color,
        .alignment = options.label_alignment,
        .font_size = label_size,
        .font_spacing = label_spacing,
        .visible_glyph_centering = options.visible_glyph_centering,
    });

    return result;
}

// TODO: implement tests
