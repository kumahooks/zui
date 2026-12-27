//! The main function of the application.

const std = @import("std");

const raylib = @import("raylib");
const zui = @import("zui");

const constants = @import("constants.zig");

pub fn main() !void {
    raylib.setConfigFlags(constants.raylib_config_flags);
    raylib.setTargetFPS(constants.raylib_target_fps);

    raylib.initWindow(constants.window_width, constants.window_height, constants.window_title);
    defer raylib.closeWindow();

    // Loads the embedded font and, if it fails, falls back to raylib's default font.
    const font = raylib.loadFontFromMemory(".ttf", constants.font_embed, constants.font_size, null) catch |err| font: {
        std.log.warn("[merylmoe:main] embedded font load failed: {s}, falling back to the default font", .{@errorName(err)});
        break :font try raylib.getFontDefault();
    };
    defer raylib.unloadFont(font);
    std.debug.assert(font.texture.id != 0);
    std.debug.assert(font.baseSize > 0);

    var orchestrator: zui.Orchestrator = .{};
    const theme: zui.theme.Theme = zui.theme.default(font);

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
            .title = constants.window_title,
            .minimize = true,
            .exit = true,
        });
        orchestrator.update_finish();

        raylib.endDrawing();
    }
}
