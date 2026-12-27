//! The application module defines merylmoe's per-frame application state and frame orchestration.
const std = @import("std");

const raylib = @import("raylib");
const zui = @import("zui");

const constants = @import("constants.zig");
const strings = @import("strings.zig");
const Window = @import("window.zig").Window;

pub const Application = struct {
    const Self = @This();

    orchestrator: zui.Orchestrator = .{},
    theme: zui.theme.Theme,
    header_theme: zui.theme.Theme,
    window: Window = .{},

    pub fn init(font: raylib.Font) Self {
        std.debug.assert(font.texture.id != 0);
        std.debug.assert(font.baseSize > 0);

        const theme: zui.theme.Theme = zui.theme.default(font);
        // TODO: the fact it's necessary to define header_theme here for a library that is supposed to have my opinions...
        // this is wrong and shouldn't be necessary.
        var header_theme: zui.theme.Theme = theme;
        header_theme.layout = .{
            .widget_size = .{
                .x = constants.header_action_width,
                .y = theme.layout.widget_size.y,
            },
            .widget_spacing = constants.header_action_spacing,
        };

        return .{
            .theme = theme,
            .header_theme = header_theme,
        };
    }

    pub fn should_exit(self: *const Self) bool {
        return self.window.exit_requested;
    }

    pub fn frame(self: *Self) void {
        raylib.beginDrawing();
        raylib.clearBackground(self.theme.palette.background_transparent);

        // main window page.
        const page: raylib.Rectangle = .{
            .x = 0,
            .y = 0,
            .width = @as(f32, @floatFromInt(raylib.getScreenWidth())),
            .height = @as(f32, @floatFromInt(raylib.getScreenHeight())),
        };
        self.orchestrator.update_start(page);

        // main window header.
        self.orchestrator.declare_layout_row(&.{.{ .fill = 1 }}, constants.header_height);
        const header_rectangle: raylib.Rectangle = self.orchestrator.next_layout(&self.theme.layout);
        const header_result: zui.header.Result = zui.header.render(&self.orchestrator, header_rectangle, &self.header_theme, .{
            .title = strings.window_title,
            .minimize_label = strings.minimize_label,
            .exit_label = strings.exit_label,
            .draggable = true,
        });
        self.window.resolve_header_result(header_result, &self.orchestrator.mouse_state);

        self.orchestrator.update_finish();

        raylib.endDrawing();
    }
};
