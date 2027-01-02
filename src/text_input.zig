//! The text_input module defines zui's text input widget, an interactive widget that accepts keyboard inputs.
const std = @import("std");

const raylib = @import("raylib");

const zui = @import("root.zig");

pub const Options = struct {
    font_size: ?f32 = null,
    font_spacing: ?f32 = null,

    label: ?[:0]const u8 = null,
};

pub const Result = struct {
    /// A click action happened (raylib.isMouseButtonReleased).
    clicked: bool = false,
    /// A hold action happened (raylib.isMouseButtonDown).
    held: bool = false,
};

// TODO: actual text input buffer.
pub fn render(orchestrator: *zui.Orchestrator, rectangle: raylib.Rectangle, options: Options) Result {
    std.debug.assert(std.math.isFinite(rectangle.x));
    std.debug.assert(rectangle.x >= 0);
    std.debug.assert(std.math.isFinite(rectangle.y));
    std.debug.assert(rectangle.y >= 0);
    std.debug.assert(std.math.isFinite(rectangle.width));
    std.debug.assert(rectangle.width >= 0);
    std.debug.assert(std.math.isFinite(rectangle.height));
    std.debug.assert(rectangle.height >= 0);
    if (options.label) |label| {
        std.debug.assert(label.len > 0);
    }

    const label_size: f32 = options.font_size orelse orchestrator.theme.typography.size;
    std.debug.assert(std.math.isFinite(label_size));
    std.debug.assert(label_size > 0);
    const label_spacing: f32 = options.font_spacing orelse orchestrator.theme.typography.spacing;
    std.debug.assert(std.math.isFinite(label_spacing));
    std.debug.assert(label_spacing >= 0);

    // TODO: once the text buffer is actually implemented, the ID can be derived from it's address instead of this.
    const identity: []const u8 = options.label orelse "input_text";
    const id: zui.Id = orchestrator.get_id(identity);
    const item_state: zui.ItemState = orchestrator.update_item(rectangle, id, .{ .hold_claim = true });

    if (item_state.hovered) {
        orchestrator.request_cursor(.ibeam);
    }

    var result: Result = .{};
    if (item_state.claimed) {
        if (item_state.hovered) result.clicked = orchestrator.mouse_state.released;

        result.held = orchestrator.mouse_state.held;
    }

    if (options.label) |label| {
        // text input label is only rendered if the item is not claimed (it renders as a hint within the input box).
        if (!item_state.claimed) {
            zui.text.render(orchestrator, rectangle, .{
                .text = label,
                .color = orchestrator.theme.palette.text_muted,
                .font_size = label_size,
                .font_spacing = label_spacing,
            });
        }
    }

    // if claimed, a blinking cursor is drawn.
    // TODO: this cursor position will need to change based on text buffer size.
    if (item_state.claimed) {
        const time_now: f64 = raylib.getTime();
        std.debug.assert(std.math.isFinite(time_now));

        const cursor_visible: bool = @mod(time_now, 0.5 * 2) < 0.5;
        if (cursor_visible) {
            const cursor_x: f32 = @round(rectangle.x);
            const cursor_y: f32 = @round(rectangle.y + @max((rectangle.height - label_size) / 2, 0));

            raylib.drawLineV(
                .{ .x = cursor_x, .y = cursor_y },
                .{ .x = cursor_x, .y = cursor_y + label_size },
                orchestrator.theme.palette.accent_link_active,
            );
        }
    }

    // the text input always has a line below it, which changes color depending on claimed status.
    var line_color: raylib.Color = orchestrator.theme.palette.text_muted;
    if (item_state.claimed or item_state.hovered) line_color = orchestrator.theme.palette.accent_link_active;
    raylib.drawLineV(
        .{ .x = rectangle.x, .y = rectangle.y + rectangle.height },
        .{ .x = rectangle.x + rectangle.width, .y = rectangle.y + rectangle.height },
        line_color,
    );

    return result;
}
