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

const Action = struct {
    label: [:0]const u8,
    enabled: bool,
};

const defaults = struct {
    const left_padding: f32 = 8;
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

    const actions = [_]Action{
        .{ .label = "-", .enabled = options.minimize },
        .{ .label = "O", .enabled = options.maximize },
        .{ .label = "X", .enabled = options.exit },
    };

    var enabled_action_count: u8 = 0;
    for (actions) |action| {
        if (action.enabled) {
            enabled_action_count += 1;
        }
    }

    if (options.title == null and enabled_action_count == 0) return;

    // title (empty or not) + quantity of actions enabled.
    const slot_count: u8 = 1 + enabled_action_count;
    var slot_widths: [1 + actions.len]zui.layout.SlotWidth = @splat(.default);
    slot_widths[0] = .{ .fill = 1 }; // title slot.

    const inner_rectangle: raylib.Rectangle = .{
        .x = rectangle.x + left_padding,
        .y = rectangle.y,
        .width = @max(0, rectangle.width - left_padding),
        .height = rectangle.height,
    };

    orchestrator.push_layout(inner_rectangle);
    orchestrator.push_id("header");
    orchestrator.declare_layout_row(slot_widths[0..slot_count], inner_rectangle.height);

    // with or without title, the fill space from the left must remain.
    const title_rectangle: raylib.Rectangle = orchestrator.next_layout(&theme.layout);
    if (options.title) |title| {
        zui.text.render(title, title_rectangle, theme, .{ .color = options.title_color, .alignment = .left });
    }

    for (actions) |action| {
        if (action.enabled) {
            const action_rectangle: raylib.Rectangle = orchestrator.next_layout(&theme.layout);
            // TODO: deal with the action.
            _ = zui.button.render(orchestrator, action.label, action_rectangle, theme, .{});
        }
    }

    orchestrator.pop_id();
    orchestrator.pop_layout();
}

// TODO: implement tests
