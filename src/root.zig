//! The root module is zui's public surface and per-frame orchestrator.
//!
//! `Orchestrator` owns the only state that survives between frames:
//!     - the mouse snapshot and gestures;
//!     - fixed-capacity layout and identity stacks;
//!     - the ids owning hover and the current claim/focus.
//!
//! Nothing is allocated. A frame is basically:
//!     1. update_start(page)                       -> push_layout(page), mouse_state.update()
//!         a. push_layout(body)                    -> nested body rectangle
//!         b. declare_layout_row(widths, height, options)
//!         c. next_layout()                        -> screen rectangle from the row snapshot
//!         d. update_item(rectangle, id, options)  -> ItemState
//!         e. pop_layout()
//!     2. update_finish()                          -> asserts stacks are balanced and releases the claimed item
//!
const std = @import("std");

const raylib = @import("raylib");

pub const button = @import("button.zig");
pub const header = @import("header.zig");
pub const layout = @import("layout.zig");
pub const mouse = @import("mouse.zig");
pub const text = @import("text.zig");
pub const text_input = @import("text_input.zig");
pub const theme = @import("theme.zig");

/// An item identity, derived from given bytes.
pub const Id = u64;
/// The value hover_item_id and claimed_item_id hold when no item owns them.
pub const id_none: Id = 0;
/// Seed for root-level items.
const id_root_seed: Id = std.math.maxInt(Id);
/// Fixed length of the widget identity stack.
const id_stack_capacity: u8 = 32;

/// Fixed length of the layout stack.
const layout_stack_capacity: u8 = 32;

comptime {
    std.debug.assert(id_root_seed != id_none);
    std.debug.assert(id_stack_capacity > 0);
    std.debug.assert(layout_stack_capacity > 0);
}

/// The hover and claim/focus ownership of one item.
pub const ItemState = struct {
    /// The item owns the mouse pointer hovering over it.
    hovered: bool,
    /// The item owns the mouse click.
    claimed: bool,
};

/// The item interaction options.
pub const ItemOptions = struct {
    /// Hold the claimed focus after a completed click until another item claims or the focus is cleared.
    hold_claim: bool = false,
};

pub const Orchestrator = struct {
    const Self = @This();

    theme: theme.Theme,

    /// Layout scopes.
    layout_stack: [layout_stack_capacity]layout.Layout = @splat(.{}),
    layout_stack_length: u8 = 0,
    layout_metrics: layout.Metrics,

    /// Widget identity scopes.
    id_stack: [id_stack_capacity]Id = @splat(id_none),
    id_stack_length: u8 = 0,
    /// Item owning hover, or `id_none`. Written only by `update_item`.
    hover_item_id: Id = id_none,
    /// Item owning the current press/focus, or `id_none`. Written by `update_item` and released by `update_finish`.
    claimed_item_id: Id = id_none,
    /// Whether the claimed item persists the focus after mouse-up.
    claimed_item_hold_active: bool = false,
    /// Whether the claimed item called `update_item` while owning the claim this frame. Cleared by `update_finish`.
    claimed_item_active_this_frame: bool = false,

    /// Desired cursor for the current frame. Cleared on `update_start` and `update_finish`.
    requested_cursor: ?raylib.MouseCursor = null,
    /// Last cursor applied to raylib, cached across frames.
    applied_cursor: raylib.MouseCursor = .default,

    mouse_state: mouse.MouseState = .{
        .position = .{ .x = 0, .y = 0 },
        .pressed = false,
        .held = false,
        .released = false,
        .moved = false,
    },

    /// Begins a frame, gathering input.
    ///
    /// Every `push_id` ran between this call and `update_finish` must have an equivalent `pop_id`.
    pub fn update_start(self: *Self, page: raylib.Rectangle) void {
        std.debug.assert(self.id_stack_length == 0);
        std.debug.assert(self.layout_stack_length == 0);
        std.debug.assert(std.math.isFinite(page.x));
        std.debug.assert(page.x >= 0);
        std.debug.assert(std.math.isFinite(page.y));
        std.debug.assert(page.y >= 0);
        std.debug.assert(std.math.isFinite(page.width));
        std.debug.assert(page.width >= 0);
        std.debug.assert(std.math.isFinite(page.height));
        std.debug.assert(page.height >= 0);

        self.requested_cursor = null;

        // defines the app's root page layout, which represents the whole window screen.
        self.push_layout(page);

        self.mouse_state.update();
    }

    /// Ends a frame, releasing claims and clearing focus that was not refreshed this frame.
    pub fn update_finish(self: *Self) void {
        std.debug.assert(self.id_stack_length == 0);
        std.debug.assert(self.layout_stack_length == 1); // only the app's root page layout should remain here.

        self.layout_stack_length = 0;

        // releases the claim of items that stopped rendering.
        if (self.claimed_item_id != id_none and !self.claimed_item_active_this_frame) {
            self.claimed_item_id = id_none;
            self.claimed_item_hold_active = false;
        }
        self.claimed_item_active_this_frame = false;

        // resolves the desired cursor for this frame and calls into raylib only on change.
        const desired_cursor: raylib.MouseCursor = self.requested_cursor orelse .default;
        if (desired_cursor != self.applied_cursor) {
            raylib.setMouseCursor(desired_cursor);
            self.applied_cursor = desired_cursor;
        }
        self.requested_cursor = null;

        // nothing to be done anymore if the mouse is being held down.
        if (self.mouse_state.held) return;

        // clears claims that does not persist focus across frames.
        if (!self.claimed_item_hold_active) {
            self.claimed_item_id = id_none;
        }

        self.mouse_state.end_drag();
    }

    /// Updates hover and claimed/focus ownership for the item occupying `rectangle`, and reports what the item now owns.
    ///
    /// Must run after `update_start` and before `update_finish`, within a widget renderer.
    pub fn update_item(self: *Self, rectangle: raylib.Rectangle, id: Id, options: ItemOptions) ItemState {
        std.debug.assert(id != id_none);
        std.debug.assert(std.math.isFinite(rectangle.x));
        std.debug.assert(rectangle.x >= 0);
        std.debug.assert(std.math.isFinite(rectangle.y));
        std.debug.assert(rectangle.y >= 0);
        std.debug.assert(std.math.isFinite(rectangle.width));
        std.debug.assert(rectangle.width >= 0);
        std.debug.assert(std.math.isFinite(rectangle.height));
        std.debug.assert(rectangle.height >= 0);

        const is_mouse_pointer_inside: bool = self.is_mouse_in(rectangle);

        // hover is owned: while an action is held it stays with the item while the pointer is above it.
        if (is_mouse_pointer_inside and !self.mouse_state.held) {
            self.hover_item_id = id;
        } else {
            if (!is_mouse_pointer_inside and self.hover_item_id == id) {
                // only the owner of the hover clears it.
                self.hover_item_id = id_none;
            }
        }

        // pressing outside the claimed item clears its focus.
        if (self.claimed_item_id == id and self.mouse_state.pressed and !is_mouse_pointer_inside) {
            self.claimed_item_id = id_none;
            self.claimed_item_hold_active = false;
            self.claimed_item_active_this_frame = false;
        }

        // the area where the press happened claims the item under the pointer.
        if (self.mouse_state.pressed and is_mouse_pointer_inside) {
            // drops the previous claim's drag before taking ownership of this new item.
            if (self.claimed_item_id != id) {
                self.mouse_state.end_drag();
                self.claimed_item_hold_active = false;
            }

            self.claimed_item_id = id;
        }

        const is_hovered: bool = self.hover_item_id == id;
        if (self.claimed_item_id == id) {
            self.claimed_item_active_this_frame = true;

            // a completed click decides whether this claim persists after mouse-up.
            if (is_hovered and self.mouse_state.released) {
                self.claimed_item_hold_active = options.hold_claim;
            } else if (self.claimed_item_hold_active and !options.hold_claim and !self.mouse_state.held) {
                self.claimed_item_id = id_none;
                self.claimed_item_hold_active = false;
                self.claimed_item_active_this_frame = false;
            }
        }

        return .{
            .hovered = is_hovered,
            .claimed = self.claimed_item_id == id,
        };
    }

    /// Requests a mouse cursor for the current frame.
    ///
    /// The last request wins. Requests are resolved once in `update_finish` and only reach raylib when the cursor changes.
    pub fn request_cursor(self: *Self, cursor: raylib.MouseCursor) void {
        self.requested_cursor = cursor;
    }

    /// Returns whether `mouse_state.position` is within `rectangle`.
    ///
    /// `rectangle` must be finite with a non-negative width and height.
    pub fn is_mouse_in(self: *const Self, rectangle: raylib.Rectangle) bool {
        std.debug.assert(std.math.isFinite(self.mouse_state.position.x));
        std.debug.assert(std.math.isFinite(self.mouse_state.position.y));
        std.debug.assert(std.math.isFinite(rectangle.x));
        std.debug.assert(rectangle.x >= 0);
        std.debug.assert(std.math.isFinite(rectangle.y));
        std.debug.assert(rectangle.y >= 0);
        std.debug.assert(std.math.isFinite(rectangle.width));
        std.debug.assert(rectangle.width >= 0);
        std.debug.assert(std.math.isFinite(rectangle.height));
        std.debug.assert(rectangle.height >= 0);

        if (self.mouse_state.position.x >= rectangle.x and self.mouse_state.position.x < rectangle.x + rectangle.width) {
            if (self.mouse_state.position.y >= rectangle.y and self.mouse_state.position.y < rectangle.y + rectangle.height) {
                return true;
            }
        }

        return false;
    }

    /// Returns the identity for `bytes` in the current scope. Identical bytes (in the same scope) always result the same ID.
    pub fn get_id(self: *const Self, bytes: []const u8) Id {
        std.debug.assert(self.id_stack_length <= self.id_stack.len);

        const id: Id = std.hash.Wyhash.hash(self.get_current_scope_id(), bytes);
        if (id == id_none) return id_none + 1;

        return id;
    }

    /// Pushes a child scope for `bytes`.
    ///
    /// It's necessary to use this to disambiguate widgets with identical labels within the same scope.
    pub fn push_id(self: *Self, bytes: []const u8) void {
        std.debug.assert(self.id_stack_length < self.id_stack.len);

        const id: Id = self.get_id(bytes);
        std.debug.assert(id != id_none);

        self.id_stack[self.id_stack_length] = id;
        self.id_stack_length += 1;
    }

    /// Pops the innermost scope, while asserting that one is open.
    ///
    /// Every call must be matched by a previously called `push_id`, and before `update_finish`.
    pub fn pop_id(self: *Self) void {
        std.debug.assert(self.id_stack_length > 0);

        self.id_stack[self.id_stack_length - 1] = id_none;
        self.id_stack_length -= 1;
    }

    fn get_current_scope_id(self: *const Self) Id {
        std.debug.assert(self.id_stack_length <= self.id_stack.len);

        if (self.id_stack_length > 0) {
            const id: Id = self.id_stack[self.id_stack_length - 1];
            std.debug.assert(id != id_none);

            return id;
        }

        return id_root_seed;
    }

    /// Pushes an empty layout for `body_rectangle` and makes it the current one.
    ///
    /// The next call for `next_layout` must have a `declare_layout_row` preceding it, as a row must exist before a rectangle is given.
    /// `body_rectangle` represents the current screen coordinates.
    ///
    /// The layout stack is cleared by `update_finish`. Pushed layouts should be popped between `update_start` and `update_finish`.
    pub fn push_layout(self: *Self, body_rectangle: raylib.Rectangle) void {
        std.debug.assert(std.math.isFinite(body_rectangle.x));
        std.debug.assert(body_rectangle.x >= 0);
        std.debug.assert(std.math.isFinite(body_rectangle.y));
        std.debug.assert(body_rectangle.y >= 0);
        std.debug.assert(std.math.isFinite(body_rectangle.width));
        std.debug.assert(body_rectangle.width >= 0);
        std.debug.assert(std.math.isFinite(body_rectangle.height));
        std.debug.assert(body_rectangle.height >= 0);
        std.debug.assert(self.layout_stack_length < layout_stack_capacity);

        var element: layout.Layout = .{};
        element.body_rectangle = body_rectangle;

        self.layout_stack[self.layout_stack_length] = element;
        self.layout_stack_length += 1;
    }

    pub fn pop_layout(self: *Self) void {
        std.debug.assert(self.layout_stack_length > 1); // root layout shouldn't be popped.

        self.layout_stack[self.layout_stack_length - 1] = .{};
        self.layout_stack_length -= 1;
    }

    /// Calculates and returns the next slot rectangle in screen coordinates.
    ///
    /// When the current row ended, it starts a new row below the lowest row with `start_row`.
    ///
    /// Always requires a layout pushed by `push_layout`, and rows declared by `declare_layout_row`.
    pub fn next_layout(self: *Self) raylib.Rectangle {
        var current_layout: *layout.Layout = self.get_current_layout();
        std.debug.assert(current_layout.slot_count > 0);
        std.debug.assert(current_layout.slot_next <= current_layout.slot_count);

        const layout_metrics: layout.Metrics = current_layout.metrics;
        std.debug.assert(std.math.isFinite(layout_metrics.widget_width));
        std.debug.assert(layout_metrics.widget_width > 0);
        std.debug.assert(std.math.isFinite(layout_metrics.widget_height));
        std.debug.assert(layout_metrics.widget_height > 0);
        std.debug.assert(std.math.isFinite(layout_metrics.spacing));
        std.debug.assert(layout_metrics.spacing >= 0);

        // if every slot in the row has been used, start a new row below the last one.
        if (current_layout.slot_next == current_layout.slot_count) {
            current_layout.start_row();
        }

        // the slot starts at the body origin plus its local position. `x` is the current column, while `y` is the current row.
        var rectangle_result: raylib.Rectangle = .{ .x = 0, .y = 0, .width = 0, .height = 0 };
        rectangle_result.x = current_layout.body_rectangle.x + current_layout.slot_position.x;
        rectangle_result.y = current_layout.body_rectangle.y + current_layout.slot_position.y;

        // resolves the fill share once per declared row and reuses it for the remaining slots.
        if (current_layout.fill_part_width == null) {
            var total_fixed_width: f32 = 0;
            var total_fill_parts: f32 = 0;
            for (current_layout.slot_widths[0..current_layout.slot_count]) |slot_width| {
                switch (slot_width) {
                    .exact => |exact_width| total_fixed_width += exact_width,
                    .fill => |parts| total_fill_parts += parts,
                    .default => total_fixed_width += layout_metrics.widget_width,
                }
            }

            std.debug.assert(std.math.isFinite(total_fixed_width));
            std.debug.assert(std.math.isFinite(total_fill_parts));

            const remaining_space: f32 = @max(
                // total width - total fixed width of other slots - spacing between slots * (total slots-1).
                current_layout.body_rectangle.width - total_fixed_width - layout_metrics.spacing * (current_layout.slot_count - 1),
                0,
            );
            std.debug.assert(std.math.isFinite(remaining_space));

            const fill_part_width: f32 = if (total_fill_parts > 0) remaining_space / total_fill_parts else 0;
            std.debug.assert(std.math.isFinite(fill_part_width));
            std.debug.assert(fill_part_width >= 0);

            current_layout.fill_part_width = fill_part_width;
        }

        // calculate the width of the current slot based on `slot_widths[slot_next]`.
        const width: f32 = switch (current_layout.slot_widths[current_layout.slot_next]) {
            .exact => |exact_width| exact_width,
            .fill => |parts| current_layout.fill_part_width.? * parts,
            .default => layout_metrics.widget_width,
        };
        std.debug.assert(std.math.isFinite(width));
        std.debug.assert(width >= 0);

        rectangle_result.width = width;

        // calculate the height of the new slot. it's either defined as `slot_height` or falls back to the row's `widget_height`.
        const height: f32 = if (current_layout.slot_height == 0) layout_metrics.widget_height else current_layout.slot_height;
        rectangle_result.height = height;

        // advance the `slot_next` index and `x` position based on the current one.
        current_layout.slot_next += 1;
        current_layout.slot_position.x += width + layout_metrics.spacing;
        current_layout.next_row_y = @max(
            // keep the lowest point from the earlier rows.
            current_layout.next_row_y,
            // bottom of this row plus the gap before the next row.
            current_layout.slot_position.y + height + layout_metrics.spacing,
        );

        return rectangle_result;
    }

    pub fn get_current_layout(self: *Self) *layout.Layout {
        std.debug.assert(self.layout_stack_length <= self.layout_stack.len);
        std.debug.assert(self.layout_stack_length > 0);

        return &self.layout_stack[self.layout_stack_length - 1];
    }

    pub fn declare_layout_row(self: *Self, slot_widths: []const layout.SlotWidth, slot_height: f32, custom_layout_metrics: ?layout.Metrics) void {
        const layout_metrics: layout.Metrics = custom_layout_metrics orelse self.layout_metrics;
        return self.get_current_layout().declare_row(slot_widths, slot_height, layout_metrics);
    }

    pub fn content_rectangle(self: *Self) raylib.Rectangle {
        std.debug.assert(self.layout_stack_length > 0);
        return self.layout_stack[self.layout_stack_length - 1].body_rectangle;
    }
};
