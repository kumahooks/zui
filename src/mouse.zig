//! The mouse module defines zui's per-frame mouse state.
const raylib = @import("raylib");

/// The mouse snapshot across frames.
pub const MouseState = struct {
    const Self = @This();

    position: raylib.Vector2,
    pressed: bool,
    held: bool,
    released: bool,

    pub fn update(self: *Self) void {
        self.position = raylib.getMousePosition();

        // TODO: this left mouse button is completely arbitrary and hardcoded. if more than an action is supported for this,
        // it will be necessary to expand from here.
        self.pressed = raylib.isMouseButtonPressed(raylib.MouseButton.left);
        self.held = raylib.isMouseButtonDown(raylib.MouseButton.left);
        self.released = raylib.isMouseButtonReleased(raylib.MouseButton.left);
    }
};
