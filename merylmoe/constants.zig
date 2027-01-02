//! The main layout constants of the application.

const std = @import("std");

const raylib = @import("raylib");

const font = @import("font.zig");

pub const raylib_config_flags: raylib.ConfigFlags = .{
    .window_resizable = false,
    .window_undecorated = true,
    .window_transparent = true,
};
pub const raylib_target_fps: i32 = 144;

pub const window_width: i32 = 480;
pub const window_height: i32 = 300;

pub const header_height: f32 = 28;
pub const header_action_width: f32 = 32;
pub const header_action_spacing: f32 = 0;

pub const login_input_width: f32 = 180;
pub const login_input_height: f32 = 23;
pub const login_button_height: f32 = 28;

comptime {
    std.debug.assert(raylib_target_fps > 0);

    std.debug.assert(window_width > 0);
    std.debug.assert(window_height > 0);

    std.debug.assert(header_height > @as(f32, @floatFromInt(font.size)));

    std.debug.assert(header_action_width > 0);
    std.debug.assert(header_action_spacing >= 0);

    std.debug.assert(login_input_width > 0);
    std.debug.assert(login_input_width <= @as(f32, @floatFromInt(window_width)));
    std.debug.assert(login_input_height > 0);
    std.debug.assert(login_button_height > 0);
}
