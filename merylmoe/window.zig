//! The window module defines merylmoe's window state and OS window actions.
const raylib = @import("raylib");
const zui = @import("zui");

pub const Window = struct {
    const Self = @This();

    /// Whether a exit action was requested.
    exit_requested: bool = false,

    /// Resolves the header result to the window.
    pub fn resolve_header_result(self: *Self, result: zui.header.Result) void {
        if (result.minimize_clicked) {
            raylib.minimizeWindow();
        }
        if (result.exit_clicked) {
            self.exit_requested = true;
        }
    }
};
