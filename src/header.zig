//! The header module defines zui's header widget, a line on top of the given rectangle.
const std = @import("std");

const raylib = @import("raylib");

const zui = @import("root.zig");

pub const Options = struct {
    title: ?[:0]const u8 = null,
    left_padding: ?f32 = null,
    title_color: ?raylib.Color = null,

    minimize: bool = false,
    maximize: bool = false,
    exit: bool = false,

    background_color: ?raylib.Color = null,
};

const defaults = struct {
    const left_padding: f32 = 8;
    const slot_capacity: u8 = 4;
};

pub fn render(orchestrator: *zui.Orchestrator, rectangle: raylib.Rectangle, theme: *const zui.theme.Theme, options: Options) void {
    std.debug.assert(std.math.isFinite(rectangle.x));
    std.debug.assert(rectangle.x >= 0);
    std.debug.assert(std.math.isFinite(rectangle.y));
    std.debug.assert(rectangle.y >= 0);
    std.debug.assert(std.math.isFinite(rectangle.width));
    std.debug.assert(rectangle.width >= 0);
    std.debug.assert(std.math.isFinite(rectangle.height));
    std.debug.assert(rectangle.height > 0);

    const background_color: raylib.Color = options.background_color orelse theme.palette.background_header;
    raylib.drawRectangleRec(rectangle, background_color);

    const left_padding: f32 = options.left_padding orelse defaults.left_padding;
    std.debug.assert(std.math.isFinite(left_padding));
    std.debug.assert(left_padding >= 0);

    const has_title: bool = options.title != null;
    const has_actions: bool = options.minimize or options.maximize or options.exit;
    if (has_title or has_actions) {
        var slot_widths: [defaults.slot_capacity]zui.layout.SlotWidth = @splat(.default);
        var slot_count: u8 = 0;

        // with or without title, the fill space from the left must remain.
        slot_widths[slot_count] = .{ .fill = 1 };
        slot_count += 1;

        if (options.minimize) {
            slot_widths[slot_count] = .default;
            slot_count += 1;
        }
        if (options.maximize) {
            slot_widths[slot_count] = .default;
            slot_count += 1;
        }
        if (options.exit) {
            slot_widths[slot_count] = .default;
            slot_count += 1;
        }

        const inner_rectangle: raylib.Rectangle = .{
            .x = rectangle.x + left_padding,
            .y = rectangle.y,
            .width = @max(0, rectangle.width - left_padding),
            .height = rectangle.height,
        };

        orchestrator.push_layout(inner_rectangle);
        orchestrator.push_id("header");
        orchestrator.declare_layout_row(slot_widths[0..slot_count], inner_rectangle.height);

        const title_rectangle: raylib.Rectangle = orchestrator.next_layout(&theme.layout);
        if (options.title) |title| {
            zui.text.render(title, title_rectangle, theme, .{ .color = options.title_color, .alignment = .left });
        }

        if (options.minimize) {
            const minimize_rectangle: raylib.Rectangle = orchestrator.next_layout(&theme.layout);
            _ = zui.button.render(orchestrator, "-", minimize_rectangle, theme, .{});
        }
        if (options.maximize) {
            const maximize_rectangle: raylib.Rectangle = orchestrator.next_layout(&theme.layout);
            _ = zui.button.render(orchestrator, "O", maximize_rectangle, theme, .{});
        }
        if (options.exit) {
            const exit_rectangle: raylib.Rectangle = orchestrator.next_layout(&theme.layout);
            _ = zui.button.render(orchestrator, "X", exit_rectangle, theme, .{});
        }

        orchestrator.pop_id();
        orchestrator.pop_layout();
    }
}

// TODO: implement tests
