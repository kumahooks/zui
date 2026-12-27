//! The mouse module defines zui's per-frame mouse state and gestures.
const std = @import("std");

const raylib = @import("raylib");

/// The mouse snapshot across frames.
pub const MouseState = struct {
    const Self = @This();

    position: raylib.Vector2,
    pressed: bool,
    held: bool,
    released: bool,
    moved: bool,

    drag_start_position: ?raylib.Vector2 = null,

    pub fn update(self: *Self) void {
        self.position = raylib.getMousePosition();

        const mouse_delta: raylib.Vector2 = raylib.getMouseDelta();
        self.moved = mouse_delta.x != 0 or mouse_delta.y != 0;

        // TODO: this left mouse button is completely arbitrary and hardcoded. if more than an action is supported for this,
        // it will be necessary to expand from here.
        self.pressed = raylib.isMouseButtonPressed(raylib.MouseButton.left);
        self.held = raylib.isMouseButtonDown(raylib.MouseButton.left);
        self.released = raylib.isMouseButtonReleased(raylib.MouseButton.left);
    }

    /// Starts a drag at the current pointer position for the current claim.
    pub fn start_drag(self: *Self) void {
        // TODO: this drag API is window-wide. sliders and other widgets with local drag offsets will need a better solution.
        std.debug.assert(self.pressed);
        std.debug.assert(self.drag_start_position == null);
        std.debug.assert(std.math.isFinite(self.position.x));
        std.debug.assert(std.math.isFinite(self.position.y));

        self.drag_start_position = self.position;
    }

    /// Returns the active drag's grab offset while the mouse is held or on the release frame.
    pub fn dragging(self: *Self) ?raylib.Vector2 {
        const drag_start_position: raylib.Vector2 = self.drag_start_position orelse return null;

        // ends the drag once the release frame has passed.
        if (!self.held and !self.released) {
            self.end_drag();
            return null;
        }

        return drag_start_position;
    }

    /// Ends the active drag and clears the state.
    pub fn end_drag(self: *Self) void {
        self.drag_start_position = null;
    }
};
