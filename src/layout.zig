//! The layout module defines zui's row layout engine. Callers describe a row with a list of slot widths, one shared height,
//! and the row's layout metrics. The engine then hands out those slots left to right from a single x cursor until the row is exhausted.
//!
//! The y cursor is carried separately as `next_row_y`, so the next row starts below the tallest previous row plus spacing.
//! Widths are either `exact`, `fill`, or `default`.
//!
//! -----------------------------------------------------------------------------------------
//!     slot_position.y = row top
//!     slot_position.x = next slot
//!
//!     +---------+---------+---------------+
//!     | slot 0  | slot 1  | slot 2 (.fill)|
//!     +---------+---------+---------------+
//!     ^                   ^
//!     x = 0               slot_position.x
//!
//!     next_layout: slot_position.x += width + spacing
//!                  next_row_y = max(next_row_y, slot_position.y + slot_height + spacing)
//!     start_row:   slot_position = (0, next_row_y)
//! -----------------------------------------------------------------------------------------
//!
const std = @import("std");

const raylib = @import("raylib");

/// Maximum slots in one row.
const slot_width_capacity: u8 = 32;

comptime {
    std.debug.assert(slot_width_capacity > 0);
}

pub const SlotWidth = union(enum) {
    /// Exactly this many pixels.
    exact: f32,

    /// Absorbs the space left, after dividing it into parts.
    fill: f32,

    /// The default widget width.
    default,
};

pub const Metrics = struct {
    /// Width used by `.default` slots and fill resolution.
    widget_width: f32,
    /// Height used when a row declares a zero slot height.
    widget_height: f32,
    /// Gap between slots and before the next row.
    spacing: f32,
};

pub fn default_metrics() Metrics {
    return .{
        .widget_width = 64,
        .widget_height = 28,
        .spacing = 8,
    };
}

pub const Layout = struct {
    const Self = @This();

    /// The content body this layout draws into.
    body_rectangle: raylib.Rectangle = .{ .x = 0, .y = 0, .height = 0, .width = 0 },

    /// Local position of where the next slot starts. While slots are built, only x advances.
    slot_position: raylib.Vector2 = .{ .x = 0, .y = 0 },

    /// Layout metrics defined on row declaration, if any.
    metrics: Metrics = .{ .widget_width = 0, .widget_height = 0, .spacing = 0 },

    /// Slots within a row.
    slot_widths: [slot_width_capacity]SlotWidth = @splat(.default),
    /// Width of each "fill" slot type, resolved lazily by next_layout.
    fill_part_width: ?f32 = null,
    slot_height: f32 = 0,
    slot_count: u8 = 0,
    slot_next: u8 = 0,

    /// Local y of where the next row starts.
    next_row_y: f32 = 0,

    /// Declares a row, starting it at `next_row_y`.
    pub fn declare_row(self: *Self, slot_widths: []const SlotWidth, slot_height: f32, layout_metrics: Metrics) void {
        std.debug.assert(slot_widths.len <= slot_width_capacity);
        std.debug.assert(slot_widths.len > 0);
        std.debug.assert(std.math.isFinite(slot_height));
        std.debug.assert(slot_height >= 0);
        std.debug.assert(std.math.isFinite(layout_metrics.widget_width));
        std.debug.assert(layout_metrics.widget_width > 0);
        std.debug.assert(std.math.isFinite(layout_metrics.widget_height));
        std.debug.assert(layout_metrics.widget_height > 0);
        std.debug.assert(std.math.isFinite(layout_metrics.spacing));
        std.debug.assert(layout_metrics.spacing >= 0);
        for (slot_widths) |slot_width| {
            switch (slot_width) {
                .exact => |exact_width| {
                    std.debug.assert(std.math.isFinite(exact_width));
                    std.debug.assert(exact_width >= 0);
                },
                .fill => |parts| {
                    std.debug.assert(std.math.isFinite(parts));
                    std.debug.assert(parts > 0);
                },
                .default => {},
            }
        }

        @memcpy(self.slot_widths[0..slot_widths.len], slot_widths);
        self.metrics = layout_metrics;
        self.fill_part_width = null;
        self.slot_count = @intCast(slot_widths.len);
        self.slot_height = slot_height;
        self.start_row();
    }

    /// Starts a row at its left edge, at `next_row_y`.
    pub fn start_row(self: *Self) void {
        std.debug.assert(self.slot_count > 0);

        self.slot_next = 0;
        self.slot_position = .{ .x = 0, .y = self.next_row_y };
    }
};
