//! The theme module defines zui's appearance model. Typography, layout defaults, and the color palette are defined here
//! and bundled into a `Theme` struct.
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

pub const Layout = struct {
    widget_size: raylib.Vector2,
    widget_spacing: f32,
};

const default_layout: Layout = .{
    .widget_size = .{ .x = 160, .y = 28 },
    .widget_spacing = 8,
};

comptime {
    std.debug.assert(default_layout.widget_size.x > 0);
    std.debug.assert(default_layout.widget_size.y > 0);
    std.debug.assert(default_layout.widget_spacing >= 0);
}

pub const Palette = struct {
    background: raylib.Color,
    surface: raylib.Color,
    surface_hover: raylib.Color,
    surface_active: raylib.Color,

    text_primary: raylib.Color,
    accent_link: raylib.Color,
    accent_confirm: raylib.Color,
    accent_danger: raylib.Color,
};

const default_palette: Palette = .{
    .background = .{ .r = 0, .g = 0, .b = 0, .a = 255 },
    .surface = .{ .r = 13, .g = 13, .b = 13, .a = 255 },
    .surface_hover = .{ .r = 22, .g = 22, .b = 22, .a = 255 },
    .surface_active = .{ .r = 30, .g = 30, .b = 30, .a = 255 },

    .text_primary = .{ .r = 206, .g = 199, .b = 178, .a = 255 },
    .accent_link = .{ .r = 166, .g = 94, .b = 110, .a = 255 },
    .accent_confirm = .{ .r = 178, .g = 92, .b = 131, .a = 255 },
    .accent_danger = .{ .r = 255, .g = 107, .b = 107, .a = 255 },
};

pub const Theme = struct {
    typography: Typography,
    layout: Layout,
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
        .layout = default_layout,
        .palette = default_palette,
    };
}
