//! The main layout constants of the application.

const std = @import("std");

const raylib = @import("raylib");

pub const raylib_config_flags: raylib.ConfigFlags = .{
    .window_resizable = false,
    .window_undecorated = true,
    .window_transparent = true,
};
pub const raylib_target_fps: i32 = 144;
pub const content_background_alpha: u8 = 220;

pub const window_width: i32 = 600;
pub const window_height: i32 = 600;
pub const window_title: [:0]const u8 = "meryl.moe";

pub const font_embed: []const u8 = @embedFile("assets/0xProtoNerdFont-Regular.ttf");
pub const font_size: f32 = 32;

pub const header_height: f32 = 36;
pub const header_action_width: f32 = 32;
pub const header_action_spacing: f32 = 0;

comptime {
    std.debug.assert(raylib_target_fps > 0);
    std.debug.assert(content_background_alpha > 0);
    std.debug.assert(content_background_alpha < 255);

    std.debug.assert(window_width > 0);
    std.debug.assert(window_height > 0);
    std.debug.assert(window_title.len > 0);

    std.debug.assert(font_embed.len > 0);
    std.debug.assert(font_size > 0);

    std.debug.assert(header_height > font_size);

    std.debug.assert(header_action_width > 0);
    std.debug.assert(header_action_spacing >= 0);
}
