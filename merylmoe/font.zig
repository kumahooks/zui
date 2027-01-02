//! The font module defines the embedded font asset, its requested glyphs, and loading.

const std = @import("std");

const raylib = @import("raylib");

const strings = @import("strings.zig");

pub const embed: []const u8 = @embedFile("assets/HackNerdFont-Regular.ttf");
pub const file_type: [:0]const u8 = ".ttf";
pub const size: i32 = 22;

const input_codepoint_min: i32 = 32;
const input_codepoint_max: i32 = 126;
const input_codepoint_count: u16 = @intCast(input_codepoint_max - input_codepoint_min + 1);
const codepoint_capacity: u16 = 256;
const unicode_codepoint_limit: u21 = 0x110000; // range from U+0000 to U+10FFFF

const CodepointSet = struct {
    values: [codepoint_capacity]i32,
    count: u16,
};

const codepoint_set: CodepointSet = collect_codepoints();
const codepoints: []const i32 = codepoint_set.values[0..codepoint_set.count];

comptime {
    std.debug.assert(embed.len > 0);
    std.debug.assert(file_type.len > 0);
    std.debug.assert(size > 0);

    std.debug.assert(input_codepoint_min > 0);
    std.debug.assert(input_codepoint_min <= input_codepoint_max);
    std.debug.assert(input_codepoint_max < @as(i32, unicode_codepoint_limit));

    std.debug.assert(codepoint_set.count >= input_codepoint_count);
    std.debug.assert(codepoint_set.count <= codepoint_capacity);
    for (codepoint_set.values[0..codepoint_set.count]) |codepoint| {
        std.debug.assert(codepoint > 0);
        std.debug.assert(codepoint < @as(i32, unicode_codepoint_limit));
    }
}

pub fn load() error{LoadFont}!raylib.Font {
    const font = try raylib.loadFontFromMemory(file_type, embed, size, codepoints);
    std.debug.assert(font.glyphCount > 0);
    std.debug.assert(font.baseSize > 0);

    return font;
}

fn collect_codepoints() CodepointSet {
    std.debug.assert(input_codepoint_min > 0);
    std.debug.assert(input_codepoint_min <= input_codepoint_max);

    var result: CodepointSet = .{ .values = @splat(0), .count = 0 };

    // fills result with a ASCII codepoint range from 32..126.
    var input_index: u16 = 0;
    while (input_index < input_codepoint_count) : (input_index += 1) {
        const codepoint_value: i32 = input_codepoint_min + @as(i32, @intCast(input_index));

        std.debug.assert(result.count < codepoint_capacity);

        result.values[result.count] = codepoint_value;
        result.count += 1;
    }

    // appends result with every additional glyph referenced by the application, skipping duplicates.
    for (strings.all) |string| {
        const view = std.unicode.Utf8View.init(string) catch @compileError("invalid UTF-8 in strings.all");

        var iterator = view.iterator();
        while (iterator.nextCodepoint()) |codepoint| {
            const codepoint_value: i32 = @intCast(codepoint);
            if (std.mem.indexOfScalar(i32, result.values[0..result.count], codepoint_value) != null) continue;

            std.debug.assert(result.count < codepoint_capacity);
            result.values[result.count] = codepoint_value;
            result.count += 1;
        }
    }

    return result;
}
