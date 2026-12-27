//! The button module defines zui's button widget, an interactive label that reports clicks and holds.
const std = @import("std");

const raylib = @import("raylib");

const zui = @import("root.zig");

pub const Options = struct {
    font_size: ?f32 = null,
    font_spacing: ?f32 = null,

    label_color: ?raylib.Color = null,
    label_hovered_color: ?raylib.Color = null,
    label_active_color: ?raylib.Color = null,
    label_alignment: zui.text.Alignment = .center,
};

pub fn render(orchestrator: *zui.Orchestrator, label: [:0]const u8, rectangle: raylib.Rectangle, theme: *const zui.theme.Theme, options: Options) zui.WidgetResult {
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
    const label_color: raylib.Color = options.label_color orelse theme.palette.text;
    const label_hovered_color: raylib.Color = options.label_hovered_color orelse theme.palette.text_hovered;
    const label_active_color: raylib.Color = options.label_active_color orelse theme.palette.text_active;

    std.debug.assert(std.math.isFinite(label_size));
    std.debug.assert(label_size > 0);
    std.debug.assert(std.math.isFinite(label_spacing));
    std.debug.assert(label_spacing >= 0);

    const id: zui.Id = orchestrator.get_id(label);
    // updates the hovered and claimed status based on mouse position and the button's slot area.
    const item_state: zui.ItemState = orchestrator.update_item(rectangle, id);

    // handles the mouse action.
    var result: zui.WidgetResult = .{};
    if (item_state.claimed) {
        if (item_state.hovered) result.clicked = orchestrator.mouse_state.released;

        result.held = orchestrator.mouse_state.held;
    }

    // buttons are but a colored text right now.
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
    });

    return result;
}

// TODO: implement tests
