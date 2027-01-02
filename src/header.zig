//! The header module defines zui's header widget, a line on top of the given rectangle.
const std = @import("std");

const raylib = @import("raylib");

const zui = @import("root.zig");

pub const Options = struct {
    title: ?[:0]const u8 = null,
    title_color: ?raylib.Color = null,
    left_padding: ?f32 = null,

    action_width: ?f32 = null,
    action_spacing: ?f32 = null,

    minimize_label: ?[:0]const u8 = null,
    exit_label: ?[:0]const u8 = null,

    background_color: ?raylib.Color = null,
};

pub const Result = struct {
    /// The minimize action was clicked.
    minimize_clicked: bool = false,
    /// The exit action was clicked.
    exit_clicked: bool = false,
};

const ActionKind = enum {
    minimize,
    exit,
};

const Action = struct {
    kind: ActionKind,
    label: ?[:0]const u8,
};

const defaults = struct {
    const left_padding: f32 = 8;
};

pub fn render(orchestrator: *zui.Orchestrator, rectangle: raylib.Rectangle, options: Options) Result {
    std.debug.assert(std.math.isFinite(rectangle.x));
    std.debug.assert(rectangle.x >= 0);
    std.debug.assert(std.math.isFinite(rectangle.y));
    std.debug.assert(rectangle.y >= 0);
    std.debug.assert(std.math.isFinite(rectangle.width));
    std.debug.assert(rectangle.width >= 0);
    std.debug.assert(std.math.isFinite(rectangle.height));
    std.debug.assert(rectangle.height >= 1);

    const theme: zui.theme.Theme = orchestrator.theme;
    const background_color: raylib.Color = options.background_color orelse theme.palette.surface;
    raylib.drawRectangleRec(rectangle, background_color);

    const divider_rectangle: raylib.Rectangle = .{
        .x = rectangle.x,
        .y = rectangle.y + rectangle.height - 1,
        .width = rectangle.width,
        .height = 1,
    };
    std.debug.assert(std.math.isFinite(divider_rectangle.y));
    std.debug.assert(divider_rectangle.y >= 0);
    defer raylib.drawRectangleRec(divider_rectangle, theme.palette.background);

    const left_padding: f32 = options.left_padding orelse defaults.left_padding;
    std.debug.assert(std.math.isFinite(left_padding));
    std.debug.assert(left_padding >= 0);

    const actions = [_]Action{
        .{ .kind = .minimize, .label = options.minimize_label },
        .{ .kind = .exit, .label = options.exit_label },
    };

    var enabled_action_count: u8 = 0;
    for (actions) |action| {
        if (action.label) |label| {
            std.debug.assert(label.len > 0);
            enabled_action_count += 1;
        }
    }

    const has_content: bool = options.title != null or enabled_action_count > 0;
    var result: Result = .{};

    // exit early if there's nothing to draw.
    if (!has_content) return result;

    orchestrator.push_id("header");
    defer orchestrator.pop_id();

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
    defer orchestrator.pop_layout();

    var action_metrics: zui.layout.Metrics = orchestrator.layout_metrics;
    if (options.action_width) |action_width| action_metrics.widget_width = action_width;
    if (options.action_spacing) |action_spacing| action_metrics.spacing = action_spacing;

    orchestrator.declare_layout_row(slot_widths[0..slot_count], inner_rectangle.height, action_metrics);

    // with or without title, the fill space from the left must remain.
    const title_rectangle: raylib.Rectangle = orchestrator.next_layout();
    if (options.title) |title| {
        zui.text.render(orchestrator, title_rectangle, .{
            .text = title,
            .color = options.title_color orelse theme.palette.accent_link,
            .alignment = .left,
        });
    }

    for (actions) |action| {
        const label: [:0]const u8 = action.label orelse continue;

        const action_rectangle: raylib.Rectangle = orchestrator.next_layout();

        const background_hovered_color: raylib.Color = switch (action.kind) {
            .minimize => theme.palette.surface_hover,
            .exit => theme.palette.accent_error,
        };
        const background_active_color: raylib.Color = switch (action.kind) {
            .minimize => theme.palette.surface_active,
            .exit => theme.palette.accent_error_active,
        };

        orchestrator.push_id(@tagName(action.kind));
        defer orchestrator.pop_id();
        const action_result: zui.button.Result = zui.button.render(orchestrator, action_rectangle, .{
            .label = label,
            .background_hovered_color = background_hovered_color,
            .background_active_color = background_active_color,
            .label_hovered_color = theme.palette.text_primary,
            .label_active_color = theme.palette.text_primary,
            .visible_glyph_centering = true,
        });

        switch (action.kind) {
            .minimize => result.minimize_clicked = action_result.clicked,
            .exit => result.exit_clicked = action_result.clicked,
        }
    }

    return result;
}

// TODO: implement tests
