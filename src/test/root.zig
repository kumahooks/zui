const std = @import("std");

const raylib = @import("raylib");
const zui = @import("zui");

fn test_metrics() zui.layout.Metrics {
    return .{
        .widget_width = 32,
        .widget_height = 32,
        .spacing = 8,
    };
}

fn test_theme() zui.theme.Theme {
    const test_font: raylib.Font = .{
        .baseSize = 16,
        .glyphCount = 0,
        .glyphPadding = 0,
        .texture = .{
            .id = 1,
            .width = 0,
            .height = 0,
            .mipmaps = 0,
            .format = .uncompressed_grayscale,
        },
        .recs = null,
        .glyphs = null,
    };

    return zui.theme.default(test_font);
}

fn test_orchestrator() zui.Orchestrator {
    return .{
        .layout_metrics = test_metrics(),
        .theme = test_theme(),
    };
}

fn push_test_layout(orchestrator: *zui.Orchestrator) void {
    std.debug.assert(orchestrator.layout_stack_length == 0);
    orchestrator.push_layout(.{ .x = 0, .y = 0, .width = 1, .height = 1 });
}

test "Orchestrator.id_stack scopes correctly" {
    var orchestrator: zui.Orchestrator = test_orchestrator();

    try std.testing.expectEqual(0, orchestrator.id_stack_length);

    const owo_id: zui.Id = orchestrator.get_id("owo");
    try std.testing.expectEqual(std.hash.Wyhash.hash(std.math.maxInt(zui.Id), "owo"), owo_id);

    orchestrator.push_id("owo");
    try std.testing.expectEqual(1, orchestrator.id_stack_length);
    try std.testing.expectEqual(std.hash.Wyhash.hash(owo_id, "leaf"), orchestrator.get_id("leaf"));
    try std.testing.expect(owo_id != orchestrator.get_id("owo"));

    const x_1: zui.Id = orchestrator.get_id("x");
    orchestrator.push_id("uwu");
    const x_2: zui.Id = orchestrator.get_id("x");
    orchestrator.push_id("ovo");
    try std.testing.expect(x_2 != orchestrator.get_id("x"));
    orchestrator.pop_id();
    try std.testing.expectEqual(x_2, orchestrator.get_id("x"));
    orchestrator.pop_id();
    try std.testing.expectEqual(x_1, orchestrator.get_id("x"));

    orchestrator.pop_id();
    try std.testing.expectEqual(0, orchestrator.id_stack_length);
    try std.testing.expectEqual(owo_id, orchestrator.get_id("owo"));
}

test "Orchestrator scopes depend on parent id and label" {
    var orchestrator: zui.Orchestrator = test_orchestrator();

    // despite sharing the same label, under different parents, the ids are different.
    orchestrator.push_id("owo");
    orchestrator.push_id("lain");
    var first_lain: zui.Id = orchestrator.get_id("leaf");
    orchestrator.pop_id();
    orchestrator.pop_id();

    orchestrator.push_id("uwu");
    orchestrator.push_id("lain");
    var second_lain: zui.Id = orchestrator.get_id("leaf");
    orchestrator.pop_id();
    orchestrator.pop_id();

    try std.testing.expect(first_lain != second_lain);
    try std.testing.expectEqual(0, orchestrator.id_stack_length);

    // now, with the same parent, the ids are the same.
    orchestrator.push_id("owo");
    orchestrator.push_id("lain");
    first_lain = orchestrator.get_id("leaf");
    orchestrator.pop_id();

    orchestrator.push_id("lain");
    second_lain = orchestrator.get_id("leaf");
    orchestrator.pop_id();
    orchestrator.pop_id();

    try std.testing.expectEqual(first_lain, second_lain);
    try std.testing.expectEqual(0, orchestrator.id_stack_length);
}

test "Orchestrator.get_id derives different ids for different bytes" {
    var orchestrator: zui.Orchestrator = test_orchestrator();

    try std.testing.expect(orchestrator.get_id("alpha") != orchestrator.get_id("beta"));
    try std.testing.expect(orchestrator.get_id("") != zui.id_none);
}

test "Orchestrator.push_id fills the stack then Orchestrator.pop_id clears it" {
    var orchestrator: zui.Orchestrator = test_orchestrator();
    const capacity: u8 = @intCast(orchestrator.id_stack.len);

    while (orchestrator.id_stack_length < capacity) {
        orchestrator.push_id("lain");
    }

    try std.testing.expectEqual(capacity, orchestrator.id_stack_length);
    for (orchestrator.id_stack) |slot| {
        try std.testing.expect(slot != zui.id_none);
    }

    while (orchestrator.id_stack_length > 0) {
        orchestrator.pop_id();
    }

    try std.testing.expectEqual(0, orchestrator.id_stack_length);
    for (orchestrator.id_stack) |slot| {
        try std.testing.expectEqual(zui.id_none, slot);
    }
}

test "Orchestrator.is_mouse_in" {
    var orchestrator: zui.Orchestrator = test_orchestrator();
    const rectangle: raylib.Rectangle = .{ .x = 10, .y = 10, .width = 10, .height = 10 };

    const cases = [_]struct {
        name: []const u8,
        position: raylib.Vector2,
        expect: bool,
    }{
        .{ .name = "inside", .position = .{ .x = 14, .y = 14 }, .expect = true },

        .{ .name = "top-left is inclusive", .position = .{ .x = 10, .y = 10 }, .expect = true },
        .{ .name = "outside of top-left from x", .position = .{ .x = 9, .y = 10 }, .expect = false },
        .{ .name = "outside of top-left from y", .position = .{ .x = 10, .y = 9 }, .expect = false },

        .{ .name = "bottom-left includes x, excludes y", .position = .{ .x = 10, .y = 19 }, .expect = true },
        .{ .name = "outside of bottom-left from y", .position = .{ .x = 10, .y = 20 }, .expect = false },

        .{ .name = "top-right excludes x, includes y", .position = .{ .x = 19, .y = 10 }, .expect = true },
        .{ .name = "outside of top-right from x", .position = .{ .x = 20, .y = 10 }, .expect = false },

        .{ .name = "bottom-right excludes x and y", .position = .{ .x = 19, .y = 19 }, .expect = true },
        .{ .name = "outside of bottom-right from x and y", .position = .{ .x = 20, .y = 20 }, .expect = false },
    };

    for (cases) |case| {
        orchestrator.mouse_state.position = case.position;

        std.testing.expectEqual(case.expect, orchestrator.is_mouse_in(rectangle)) catch |err| {
            std.testing.failPrint("case: {s} at ({d}, {d})\n", .{ case.name, case.position.x, case.position.y });
            return err;
        };
    }

    orchestrator.mouse_state.position = .{ .x = 10, .y = 15 };
    try std.testing.expectEqual(false, orchestrator.is_mouse_in(.{ .x = 10, .y = 10, .width = 0, .height = 10 }));
}

test "Orchestrator.update_item hover ownership" {
    var orchestrator: zui.Orchestrator = test_orchestrator();

    const id: zui.Id = orchestrator.get_id("owo");
    const rectangle: raylib.Rectangle = .{
        .x = 15,
        .y = 15,
        .width = 10,
        .height = 10,
    };

    // outside `rectangle`, with no action being done, both `claimed` and `hovered` are false.
    var item_state: zui.ItemState = orchestrator.update_item(rectangle, id, .{});
    try std.testing.expectEqual(false, item_state.claimed);
    try std.testing.expectEqual(false, item_state.hovered);
    try std.testing.expectEqual(zui.id_none, orchestrator.claimed_item_id);
    try std.testing.expectEqual(zui.id_none, orchestrator.hover_item_id);

    // once calling `update_item` with the mouse position inside `rectangle`, `hovered` is expected to be true.
    orchestrator.mouse_state.position = .{ .x = 16, .y = 16 };
    item_state = orchestrator.update_item(rectangle, id, .{});
    try std.testing.expectEqual(false, item_state.claimed);
    try std.testing.expectEqual(true, item_state.hovered);
    try std.testing.expectEqual(zui.id_none, orchestrator.claimed_item_id);
    try std.testing.expectEqual(id, orchestrator.hover_item_id);

    // leaving the rectangle without an action lets the owner clear its own hover.
    orchestrator.mouse_state.position = .{ .x = 100, .y = 100 };
    item_state = orchestrator.update_item(rectangle, id, .{});
    try std.testing.expectEqual(false, item_state.claimed);
    try std.testing.expectEqual(false, item_state.hovered);
    try std.testing.expectEqual(zui.id_none, orchestrator.hover_item_id);
}

test "Orchestrator.update_item press and hold lifecycle" {
    var orchestrator: zui.Orchestrator = test_orchestrator();
    orchestrator.mouse_state.position = .{ .x = 16, .y = 16 };

    const id: zui.Id = orchestrator.get_id("owo");
    const rectangle: raylib.Rectangle = .{
        .x = 15,
        .y = 15,
        .width = 10,
        .height = 10,
    };

    // when just hovering inside the rectangle, the claimed state remains false.
    var item_state: zui.ItemState = orchestrator.update_item(rectangle, id, .{});
    try std.testing.expectEqual(false, item_state.claimed);
    try std.testing.expectEqual(true, item_state.hovered);

    // with a mouse press and hold, `claimed` becomes true.
    orchestrator.mouse_state.pressed = true;
    orchestrator.mouse_state.held = true;
    item_state = orchestrator.update_item(rectangle, id, .{});
    try std.testing.expectEqual(true, item_state.claimed);
    try std.testing.expectEqual(true, item_state.hovered);
    try std.testing.expectEqual(id, orchestrator.claimed_item_id);

    // while holding, the state remains the same.
    orchestrator.mouse_state.pressed = false;
    item_state = orchestrator.update_item(rectangle, id, .{});
    try std.testing.expectEqual(true, item_state.claimed);
    try std.testing.expectEqual(true, item_state.hovered);
    try std.testing.expectEqual(id, orchestrator.claimed_item_id);

    // next frame, while `held` is still true, `claimed_item_id` remains the same.
    push_test_layout(&orchestrator);
    orchestrator.update_finish();
    try std.testing.expectEqual(id, orchestrator.claimed_item_id);

    // now the mouse is not inside `rectangle` anymore, while `held` is still true, so `hovered` is false and `claimed` remains.
    orchestrator.mouse_state.position = .{ .x = 16, .y = 35 };
    item_state = orchestrator.update_item(rectangle, id, .{});
    try std.testing.expectEqual(true, item_state.claimed);
    try std.testing.expectEqual(false, item_state.hovered);
    try std.testing.expectEqual(zui.id_none, orchestrator.hover_item_id);

    // when releasing outside, `claimed` survives, and is reset at the end of the frame.
    orchestrator.mouse_state.pressed = false;
    orchestrator.mouse_state.held = false;
    orchestrator.mouse_state.released = true;
    item_state = orchestrator.update_item(rectangle, id, .{});
    try std.testing.expectEqual(true, item_state.claimed);
    try std.testing.expectEqual(false, item_state.hovered);

    push_test_layout(&orchestrator);
    orchestrator.update_finish();
    try std.testing.expectEqual(zui.id_none, orchestrator.claimed_item_id);

    // next frame nothing is claimed or hovered anymore.
    orchestrator.mouse_state.released = false;
    item_state = orchestrator.update_item(rectangle, id, .{});
    try std.testing.expectEqual(false, item_state.claimed);
    try std.testing.expectEqual(false, item_state.hovered);
}

test "Orchestrator.update_item press outside claims nothing" {
    var orchestrator: zui.Orchestrator = test_orchestrator();

    const id: zui.Id = orchestrator.get_id("owo");
    const rectangle: raylib.Rectangle = .{
        .x = 15,
        .y = 15,
        .width = 10,
        .height = 10,
    };

    // with a mouse press and hold, but outside `rectangle`, both `claimed` and `hovered` remain false.
    orchestrator.mouse_state.pressed = true;
    orchestrator.mouse_state.held = true;
    var item_state: zui.ItemState = orchestrator.update_item(rectangle, id, .{});
    try std.testing.expectEqual(false, item_state.claimed);
    try std.testing.expectEqual(false, item_state.hovered);
    try std.testing.expectEqual(zui.id_none, orchestrator.claimed_item_id);

    // `update_finish` with `held` true keeps the empty `claimed_item_id`, as there's nothing below the pointer.
    push_test_layout(&orchestrator);
    orchestrator.update_finish();
    try std.testing.expectEqual(zui.id_none, orchestrator.claimed_item_id);

    // releasing outside also keeps `claimed_item_id` empty.
    orchestrator.mouse_state.pressed = false;
    orchestrator.mouse_state.held = false;
    orchestrator.mouse_state.released = true;
    item_state = orchestrator.update_item(rectangle, id, .{});
    try std.testing.expectEqual(false, item_state.claimed);
    try std.testing.expectEqual(false, item_state.hovered);

    push_test_layout(&orchestrator);
    orchestrator.update_finish();
    try std.testing.expectEqual(zui.id_none, orchestrator.claimed_item_id);
}

test "Orchestrator.update_item state is properly owned by an item on hold" {
    var orchestrator: zui.Orchestrator = test_orchestrator();
    orchestrator.mouse_state.position = .{ .x = 61, .y = 61 };

    const id_first: zui.Id = orchestrator.get_id("owo");
    const rectangle_first: raylib.Rectangle = .{
        .x = 15,
        .y = 15,
        .width = 10,
        .height = 10,
    };
    const id_second: zui.Id = orchestrator.get_id("uwu");
    const rectangle_second: raylib.Rectangle = .{
        .x = 60,
        .y = 60,
        .width = 10,
        .height = 10,
    };

    // inside `rectangle_second`, with no action being done.
    var item_state: zui.ItemState = orchestrator.update_item(rectangle_second, id_second, .{});
    try std.testing.expectEqual(false, item_state.claimed);
    try std.testing.expectEqual(true, item_state.hovered);
    try std.testing.expectEqual(id_second, orchestrator.hover_item_id);

    // pressing inside `rectangle_second`.
    orchestrator.mouse_state.pressed = true;
    orchestrator.mouse_state.held = true;
    item_state = orchestrator.update_item(rectangle_second, id_second, .{});
    try std.testing.expectEqual(true, item_state.claimed);
    try std.testing.expectEqual(true, item_state.hovered);
    try std.testing.expectEqual(id_second, orchestrator.claimed_item_id);

    // next frame, while `held` is still true, `claimed_item_id` remains the same.
    orchestrator.mouse_state.pressed = false;
    push_test_layout(&orchestrator);
    orchestrator.update_finish();
    try std.testing.expectEqual(id_second, orchestrator.claimed_item_id);

    // with the mouse within `rectangle_first`, `rectangle_second` loses the hover when the mouse leaves it.
    // `rectangle_first` can't own it while `held` is true, as the `claimed` state is still owned by `rectangle_second`.
    orchestrator.mouse_state.position = .{ .x = 16, .y = 16 };

    item_state = orchestrator.update_item(rectangle_second, id_second, .{});
    try std.testing.expectEqual(true, item_state.claimed);
    try std.testing.expectEqual(false, item_state.hovered);

    item_state = orchestrator.update_item(rectangle_first, id_first, .{});
    try std.testing.expectEqual(false, item_state.claimed);
    try std.testing.expectEqual(false, item_state.hovered);

    try std.testing.expectEqual(id_second, orchestrator.claimed_item_id);
    try std.testing.expectEqual(zui.id_none, orchestrator.hover_item_id);
}

test "Orchestrator.update_item release over another item" {
    var orchestrator: zui.Orchestrator = test_orchestrator();
    orchestrator.mouse_state.position = .{ .x = 61, .y = 61 };

    const id_first: zui.Id = orchestrator.get_id("owo");
    const rectangle_first: raylib.Rectangle = .{
        .x = 15,
        .y = 15,
        .width = 10,
        .height = 10,
    };
    const id_second: zui.Id = orchestrator.get_id("uwu");
    const rectangle_second: raylib.Rectangle = .{
        .x = 60,
        .y = 60,
        .width = 10,
        .height = 10,
    };

    // inside `rectangle_second`, with no action being done.
    var item_state: zui.ItemState = orchestrator.update_item(rectangle_second, id_second, .{});
    try std.testing.expectEqual(true, item_state.hovered);
    try std.testing.expectEqual(false, item_state.claimed);

    // press and hold within `rectangle_second`.
    orchestrator.mouse_state.pressed = true;
    orchestrator.mouse_state.held = true;
    item_state = orchestrator.update_item(rectangle_second, id_second, .{});
    try std.testing.expectEqual(true, item_state.claimed);

    orchestrator.mouse_state.pressed = false;
    push_test_layout(&orchestrator);
    orchestrator.update_finish();

    // moving the mouse over `rectangle_first`, while `rectangle_second` owns `claimed`.
    orchestrator.mouse_state.position = .{ .x = 16, .y = 16 };

    item_state = orchestrator.update_item(rectangle_second, id_second, .{});
    try std.testing.expectEqual(true, item_state.claimed);
    try std.testing.expectEqual(false, item_state.hovered);

    item_state = orchestrator.update_item(rectangle_first, id_first, .{});
    try std.testing.expectEqual(false, item_state.claimed);
    try std.testing.expectEqual(false, item_state.hovered);

    // `rectangle_second` keeps `claimed` until `update_finish` if the `held` is released on top of `rectangle_first`.
    // after the release, `rectangle_first` owns the hover.
    orchestrator.mouse_state.held = false;
    orchestrator.mouse_state.released = true;

    item_state = orchestrator.update_item(rectangle_second, id_second, .{});
    try std.testing.expectEqual(true, item_state.claimed);
    try std.testing.expectEqual(false, item_state.hovered);

    item_state = orchestrator.update_item(rectangle_first, id_first, .{});
    try std.testing.expectEqual(false, item_state.claimed);
    try std.testing.expectEqual(true, item_state.hovered);

    try std.testing.expectEqual(id_second, orchestrator.claimed_item_id);
    try std.testing.expectEqual(id_first, orchestrator.hover_item_id);

    // at `update_finish`, `claimed_item_id` is reset, as the hold was released. no item had both `claimed` and `hovered`.
    // this is considered a click out-of-bounds.
    push_test_layout(&orchestrator);
    orchestrator.update_finish();
    try std.testing.expectEqual(zui.id_none, orchestrator.claimed_item_id);

    // at the next frame, `rectangle_first` is still hovered.
    orchestrator.mouse_state.released = false;
    item_state = orchestrator.update_item(rectangle_first, id_first, .{});
    try std.testing.expectEqual(false, item_state.claimed);
    try std.testing.expectEqual(true, item_state.hovered);
}

test "Orchestrator.update_item hover transfers without an action" {
    var orchestrator: zui.Orchestrator = test_orchestrator();

    const id_first: zui.Id = orchestrator.get_id("owo");
    const rectangle_first: raylib.Rectangle = .{
        .x = 15,
        .y = 15,
        .width = 10,
        .height = 10,
    };
    const id_second: zui.Id = orchestrator.get_id("uwu");
    const rectangle_second: raylib.Rectangle = .{
        .x = 60,
        .y = 60,
        .width = 10,
        .height = 10,
    };

    // the pointer starts inside `rectangle_second`, which claims the hover.
    orchestrator.mouse_state.position = .{ .x = 61, .y = 61 };
    var item_state: zui.ItemState = orchestrator.update_item(rectangle_second, id_second, .{});
    try std.testing.expectEqual(true, item_state.hovered);
    try std.testing.expectEqual(id_second, orchestrator.hover_item_id);

    // moving into `rectangle_first` without any action transfers the hover ownership.
    orchestrator.mouse_state.position = .{ .x = 16, .y = 16 };
    item_state = orchestrator.update_item(rectangle_first, id_first, .{});
    try std.testing.expectEqual(true, item_state.hovered);
    try std.testing.expectEqual(id_first, orchestrator.hover_item_id);

    item_state = orchestrator.update_item(rectangle_second, id_second, .{});
    try std.testing.expectEqual(false, item_state.hovered);
    try std.testing.expectEqual(id_first, orchestrator.hover_item_id);

    // changing the position then changes the hover ownership.
    orchestrator.mouse_state.position = .{ .x = 61, .y = 61 };
    item_state = orchestrator.update_item(rectangle_second, id_second, .{});
    try std.testing.expectEqual(true, item_state.hovered);

    orchestrator.mouse_state.position = .{ .x = 16, .y = 16 };
    item_state = orchestrator.update_item(rectangle_second, id_second, .{});
    try std.testing.expectEqual(false, item_state.hovered);
    try std.testing.expectEqual(zui.id_none, orchestrator.hover_item_id);

    item_state = orchestrator.update_item(rectangle_first, id_first, .{});
    try std.testing.expectEqual(true, item_state.hovered);
    try std.testing.expectEqual(id_first, orchestrator.hover_item_id);
}

test "Orchestrator.update_item press outside any area claims nothing" {
    var orchestrator: zui.Orchestrator = test_orchestrator();

    const id: zui.Id = orchestrator.get_id("owo");
    const rectangle: raylib.Rectangle = .{
        .x = 15,
        .y = 15,
        .width = 10,
        .height = 10,
    };

    // the press starts outside.
    orchestrator.mouse_state.position = .{ .x = 100, .y = 100 };
    orchestrator.mouse_state.pressed = true;
    orchestrator.mouse_state.held = true;

    var item_state: zui.ItemState = orchestrator.update_item(rectangle, id, .{});
    try std.testing.expectEqual(false, item_state.claimed);
    try std.testing.expectEqual(false, item_state.hovered);
    try std.testing.expectEqual(zui.id_none, orchestrator.claimed_item_id);

    // no claim happens if moving inside while the button is still held from outside.
    orchestrator.mouse_state.position = .{ .x = 16, .y = 16 };
    orchestrator.mouse_state.pressed = false;

    item_state = orchestrator.update_item(rectangle, id, .{});
    try std.testing.expectEqual(false, item_state.claimed);
    try std.testing.expectEqual(false, item_state.hovered);
    try std.testing.expectEqual(zui.id_none, orchestrator.claimed_item_id);
    try std.testing.expectEqual(zui.id_none, orchestrator.hover_item_id);

    // releasing inside restores hover but cannot produce a click, because the press was never claimed.
    orchestrator.mouse_state.held = false;
    orchestrator.mouse_state.released = true;

    item_state = orchestrator.update_item(rectangle, id, .{});
    try std.testing.expectEqual(false, item_state.claimed);
    try std.testing.expectEqual(true, item_state.hovered);
    try std.testing.expectEqual(id, orchestrator.hover_item_id);

    push_test_layout(&orchestrator);
    orchestrator.update_finish();
    try std.testing.expectEqual(zui.id_none, orchestrator.claimed_item_id);
}

test "Orchestrator.next_layout resolves the next layout rectangle correctly" {
    var orchestrator: zui.Orchestrator = test_orchestrator();

    try std.testing.expectEqual(0, orchestrator.layout_stack_length);
    orchestrator.push_layout(.{
        .x = 0,
        .y = 0,
        .width = 480,
        .height = 300,
    });
    try std.testing.expectEqual(1, orchestrator.layout_stack_length);

    const pushedLayout: *zui.layout.Layout = orchestrator.get_current_layout();
    try std.testing.expectEqual(0, pushedLayout.slot_count);

    orchestrator.declare_layout_row(&.{ .{ .exact = 100 }, .{ .fill = 1 } }, 32, null);
    try std.testing.expectEqual(2, orchestrator.get_current_layout().slot_count);
    try std.testing.expectEqual(32, orchestrator.get_current_layout().slot_height);

    const first_rectangle: raylib.Rectangle = orchestrator.next_layout();
    try std.testing.expectEqual(0, first_rectangle.x);
    try std.testing.expectEqual(0, first_rectangle.y);
    try std.testing.expectEqual(100, first_rectangle.width);
    try std.testing.expectEqual(32, first_rectangle.height);

    const second_rectangle: raylib.Rectangle = orchestrator.next_layout();
    try std.testing.expectEqual(100 + test_metrics().spacing, second_rectangle.x);
    try std.testing.expectEqual(0, second_rectangle.y);
    try std.testing.expectEqual(380 - test_metrics().spacing, second_rectangle.width);
    try std.testing.expectEqual(32, second_rectangle.height);
}
