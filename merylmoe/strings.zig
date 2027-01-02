//! The strings module is where all of the user-facing text are centralized at.

const std = @import("std");

pub const window_title: [:0]const u8 = "meryl.moe";
pub const minimize_label: [:0]const u8 = "\u{2014}";
pub const exit_label: [:0]const u8 = "\u{f467}";
pub const username_label: [:0]const u8 = "username";
pub const password_label: [:0]const u8 = "password";
pub const login_label: [:0]const u8 = "login";

pub const all = [_][:0]const u8{
    window_title,
    minimize_label,
    exit_label,
    username_label,
    password_label,
    login_label,
};

comptime {
    std.debug.assert(window_title.len > 0);
    std.debug.assert(minimize_label.len > 0);
    std.debug.assert(exit_label.len > 0);
    std.debug.assert(login_label.len > 0);
    std.debug.assert(username_label.len > 0);
    std.debug.assert(password_label.len > 0);
    std.debug.assert(all.len > 0);
}
