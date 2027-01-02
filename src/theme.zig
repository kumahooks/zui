//! The theme module defines zui's appearance model. Typography and the color palette are defined here into a `Theme` struct.
const std = @import("std");

const raylib = @import("raylib");

pub const Typography = struct {
    font: raylib.Font,
    size: f32,
    spacing: f32,
};

const default_typography_spacing: f32 = 1;

comptime {
    std.debug.assert(default_typography_spacing >= 0);
}

pub const Palette = struct {
    background: raylib.Color,
    background_transparent: raylib.Color,
    surface: raylib.Color,
    surface_hover: raylib.Color,
    surface_active: raylib.Color,

    text_primary: raylib.Color,
    text_muted: raylib.Color,
    text_strong: raylib.Color,
    accent_link: raylib.Color,
    accent_link_active: raylib.Color,
    accent_error: raylib.Color,
    accent_error_active: raylib.Color,
};

const default_palette: Palette = .{
    .background = .{ .r = 0, .g = 0, .b = 0, .a = 255 },
    .background_transparent = .{ .r = 0, .g = 0, .b = 0, .a = 248 },
    .surface = .{ .r = 13, .g = 13, .b = 13, .a = 255 },
    .surface_hover = .{ .r = 30, .g = 30, .b = 30, .a = 255 },
    .surface_active = .{ .r = 41, .g = 41, .b = 41, .a = 255 },

    .text_primary = .{ .r = 206, .g = 199, .b = 178, .a = 255 },
    .text_muted = .{ .r = 96, .g = 96, .b = 96, .a = 255 },
    .text_strong = .{ .r = 255, .g = 255, .b = 255, .a = 255 },
    .accent_link = .{ .r = 166, .g = 94, .b = 110, .a = 255 },
    .accent_link_active = .{ .r = 166, .g = 94, .b = 110, .a = 255 },
    .accent_error = .{ .r = 138, .g = 45, .b = 56, .a = 255 },
    .accent_error_active = .{ .r = 162, .g = 54, .b = 66, .a = 255 },
};

pub const Theme = struct {
    typography: Typography,
    palette: Palette,
};

pub fn default(font: raylib.Font) Theme {
    std.debug.assert(font.texture.id != 0);
    std.debug.assert(font.baseSize > 0);

    return .{
        .typography = .{
            .font = font,
            .size = @floatFromInt(font.baseSize),
            .spacing = default_typography_spacing,
        },
        .palette = default_palette,
    };
}
