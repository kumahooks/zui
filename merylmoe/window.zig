//! The window module defines merylmoe's window state and OS window actions.
const std = @import("std");

const raylib = @import("raylib");
const zui = @import("zui");

pub const Window = struct {
    const Self = @This();

    /// Whether a exit action was requested.
    exit_requested: bool = false,

    /// Resolves the header result to the window.
    pub fn resolve_header_result(self: *Self, result: zui.header.Result, mouse_state: *const zui.mouse.MouseState) void {
        std.debug.assert(std.math.isFinite(mouse_state.position.x));
        std.debug.assert(std.math.isFinite(mouse_state.position.y));

        if (result.minimize_clicked) {
            raylib.minimizeWindow();
        }
        if (result.exit_clicked) {
            self.exit_requested = true;
        }
        if (result.drag_start_position) |drag_start_position| {
            Self.move_window(drag_start_position, mouse_state);
        }
    }

    fn move_window(drag_start_position: raylib.Vector2, mouse_state: *const zui.mouse.MouseState) void {
        std.debug.assert(std.math.isFinite(drag_start_position.x));
        std.debug.assert(std.math.isFinite(drag_start_position.y));
        std.debug.assert(std.math.isFinite(mouse_state.position.x));
        std.debug.assert(std.math.isFinite(mouse_state.position.y));

        // TODO: there's a very annoying problem with raylib where it only updates the mouse position on cursor events.
        // on X11, if the pointer moves by exactly the same displacement as the window in one frame, the local coordinate
        // is then unchanged, and the frame is skipped, with the window lagging until the next pointer movement corrects it.
        // reference: https://github.com/raysan5/raylib/issues/4664
        if (!mouse_state.moved) return;

        const window_position: raylib.Vector2 = raylib.getWindowPosition();
        std.debug.assert(std.math.isFinite(window_position.x));
        std.debug.assert(std.math.isFinite(window_position.y));

        const target_window_position: raylib.Vector2 = .{
            .x = window_position.x + mouse_state.position.x - drag_start_position.x,
            .y = window_position.y + mouse_state.position.y - drag_start_position.y,
        };
        std.debug.assert(std.math.isFinite(target_window_position.x));
        std.debug.assert(std.math.isFinite(target_window_position.y));

        const target_x: i32 = @intFromFloat(@round(target_window_position.x));
        const target_y: i32 = @intFromFloat(@round(target_window_position.y));
        const current_x: i32 = @intFromFloat(@round(window_position.x));
        const current_y: i32 = @intFromFloat(@round(window_position.y));
        if (target_x != current_x or target_y != current_y) {
            raylib.setWindowPosition(target_x, target_y);
        }
    }
};
