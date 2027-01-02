//! The main function of the application.
const std = @import("std");

const raylib = @import("raylib");

const Application = @import("application.zig").Application;
const constants = @import("constants.zig");
const font = @import("font.zig");
const strings = @import("strings.zig");

pub fn main() !void {
    raylib.setConfigFlags(constants.raylib_config_flags);
    raylib.setTargetFPS(constants.raylib_target_fps);

    raylib.initWindow(constants.window_width, constants.window_height, strings.window_title);
    defer raylib.closeWindow();

    // the window framebuffer is transparent, so the alpha channel needs separate blend factors.
    // references:
    // - https://github.com/raysan5/raylib/issues/1121
    // - https://github.com/raysan5/raylib/pull/2717
    // - https://github.com/raysan5/raylib/pull/2741
    raylib.gl.rlSetBlendFactorsSeparate(
        raylib.gl.rl_src_alpha,
        raylib.gl.rl_one_minus_src_alpha,
        raylib.gl.rl_one,
        raylib.gl.rl_one_minus_src_alpha,
        raylib.gl.rl_func_add,
        raylib.gl.rl_func_add,
    );
    raylib.gl.rlSetBlendMode(@backingInt(raylib.gl.rlBlendMode.rl_blend_custom_separate));

    // loads the embedded font and, if it fails, falls back to raylib's default font.
    const loaded_font = font.load() catch |err| loaded: {
        std.log.warn("[merylmoe:main] embedded font load failed: {s}, falling back to the default font", .{@errorName(err)});
        break :loaded try raylib.getFontDefault();
    };
    defer raylib.unloadFont(loaded_font);
    std.debug.assert(loaded_font.texture.id != 0);
    std.debug.assert(loaded_font.baseSize > 0);

    var application: Application = Application.init(loaded_font);
    while (!application.should_exit() and !raylib.windowShouldClose()) {
        application.frame();
    }
}
