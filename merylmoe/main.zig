//! The main function of the application.

const std = @import("std");

const raylib = @import("raylib");
const zui = @import("zui");

const constants = @import("constants.zig");
const font = @import("font.zig");
const strings = @import("strings.zig");

pub fn main() !void {
    raylib.setConfigFlags(constants.raylib_config_flags);
    raylib.setTargetFPS(constants.raylib_target_fps);

    raylib.initWindow(constants.window_width, constants.window_height, strings.window_title);
    defer raylib.closeWindow();

    // loads the embedded font and, if it fails, falls back to raylib's default font.
    const loaded_font = font.load() catch |err| loaded: {
        std.log.warn("[merylmoe:main] embedded font load failed: {s}, falling back to the default font", .{@errorName(err)});
        break :loaded try raylib.getFontDefault();
    };
    defer raylib.unloadFont(loaded_font);
    std.debug.assert(loaded_font.texture.id != 0);
    std.debug.assert(loaded_font.baseSize > 0);

    var orchestrator: zui.Orchestrator = .{};
    const theme: zui.theme.Theme = zui.theme.default(loaded_font);

    var header_theme: zui.theme.Theme = theme;
    header_theme.layout = .{
        .widget_size = .{
            .x = constants.header_action_width,
            .y = theme.layout.widget_size.y,
        },
        .widget_spacing = constants.header_action_spacing,
    };

    var content_background = theme.palette.background;
    content_background.a = constants.content_background_alpha;

    while (!raylib.windowShouldClose()) {
        raylib.beginDrawing();

        raylib.clearBackground(content_background);

        // main window page.
        const page: raylib.Rectangle = .{
            .x = 0,
            .y = 0,
            .width = @as(f32, @floatFromInt(raylib.getScreenWidth())),
            .height = @as(f32, @floatFromInt(raylib.getScreenHeight())),
        };
        orchestrator.update_start(page);

        // main window header.
        orchestrator.declare_layout_row(&.{.{ .fill = 1 }}, constants.header_height);
        zui.header.render(&orchestrator, orchestrator.next_layout(&theme.layout), &header_theme, .{
            .title = strings.window_title,
            .minimize_label = strings.minimize_label,
            .exit_label = strings.exit_label,
        });
        orchestrator.update_finish();

        raylib.endDrawing();
    }
}
