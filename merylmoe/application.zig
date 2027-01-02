//! The application module defines merylmoe's per-frame application state and frame orchestration.
const std = @import("std");

const raylib = @import("raylib");
const zui = @import("zui");

const constants = @import("constants.zig");
const strings = @import("strings.zig");
const Window = @import("window.zig").Window;

pub const Application = struct {
    const Self = @This();

    orchestrator: zui.Orchestrator,
    window: Window = .{},

    pub fn init(font: raylib.Font) Self {
        std.debug.assert(font.texture.id != 0);
        std.debug.assert(font.baseSize > 0);

        return .{
            .orchestrator = .{ .layout_metrics = zui.layout.default_metrics(), .theme = zui.theme.default(font) },
        };
    }

    pub fn should_exit(self: *const Self) bool {
        return self.window.exit_requested;
    }

    pub fn frame(self: *Self) void {
        raylib.beginDrawing();
        raylib.clearBackground(self.orchestrator.theme.palette.background_transparent);

        // main window page.
        const page: raylib.Rectangle = .{
            .x = 0,
            .y = 0,
            .width = @as(f32, @floatFromInt(raylib.getScreenWidth())),
            .height = @as(f32, @floatFromInt(raylib.getScreenHeight())),
        };
        self.orchestrator.update_start(page);

        // main window header.
        {
            self.orchestrator.declare_layout_row(&.{.{ .fill = 1 }}, constants.header_height, null);
            const header_rectangle: raylib.Rectangle = self.orchestrator.next_layout();
            const header_result: zui.header.Result = zui.header.render(&self.orchestrator, header_rectangle, .{
                .title = strings.window_title,
                .minimize_label = strings.minimize_label,
                .exit_label = strings.exit_label,
                .action_width = constants.header_action_width,
                .action_spacing = constants.header_action_spacing,
                .draggable = true,
            });

            self.window.resolve_header_result(header_result, &self.orchestrator.mouse_state);
        }

        // login inputs and button.
        // TODO: this should be it's own widget? maybe a local application widget, not zui.
        {
            // TODO: need a better way of centering stuff.
            const content_y: f32 = page.y + constants.header_height + self.orchestrator.layout_metrics.spacing;
            const content_height: f32 = @max(page.height - content_y, 0);
            const login_group_height: f32 = constants.login_input_height * 2 + constants.login_button_height + self.orchestrator.layout_metrics.spacing * 2;

            const content_rectangle: raylib.Rectangle = .{
                .x = page.x + @max((page.width - constants.login_input_width) / 2, 0),
                .y = content_y + @max((content_height - login_group_height) / 2, 0),
                .width = constants.login_input_width,
                .height = login_group_height,
            };
            self.orchestrator.push_layout(content_rectangle);
            defer self.orchestrator.pop_layout();

            self.orchestrator.declare_layout_row(&.{.{ .fill = 1 }}, constants.login_input_height, null);
            const username_input_rectangle: raylib.Rectangle = self.orchestrator.next_layout();
            const username_input_result: zui.text_input.Result = zui.text_input.render(&self.orchestrator, username_input_rectangle, .{
                .label = strings.username_label,
            });
            _ = username_input_result; // autofix

            self.orchestrator.declare_layout_row(&.{.{ .fill = 1 }}, constants.login_input_height, null);
            const password_input_rectangle: raylib.Rectangle = self.orchestrator.next_layout();
            const password_input_result: zui.text_input.Result = zui.text_input.render(&self.orchestrator, password_input_rectangle, .{
                .label = strings.password_label,
            });
            _ = password_input_result; // autofix

            self.orchestrator.declare_layout_row(&.{.{ .fill = 1 }}, constants.login_button_height, null);
            const login_button_rectangle: raylib.Rectangle = self.orchestrator.next_layout();
            const login_button_result: zui.button.Result = zui.button.render(&self.orchestrator, strings.login_label, login_button_rectangle, .{
                .underline_color = self.orchestrator.theme.palette.accent_link,
            });
            _ = login_button_result; // autofix
        }

        self.orchestrator.update_finish();

        raylib.endDrawing();
    }
};
