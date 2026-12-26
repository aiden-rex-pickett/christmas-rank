const std = @import("std");
const Io = std.Io;

const Self = @This();

pub fn main(init: std.process.Init) !void {
    var inBuf: [4096]u8 = undefined;
    var outBuf: [4096]u8 = undefined;
    var stdinReader = std.Io.File.stdin().readerStreaming(init.io, &inBuf);
    var stdoutWriter = std.Io.File.stdout().writer(init.io, &outBuf);

    const line = getWishList(&stdoutWriter, &stdinReader) catch |err| if (err == error.NoWishListGiven) return else return err;

    var stringRefArena = std.heap.ArenaAllocator.init(std.heap.page_allocator);
    defer stringRefArena.deinit();
    const stringArenaInterface = init.arena.allocator();
    var stringRefList = try std.ArrayList(startEnd).initCapacity(stringRefArena.allocator(), 10);
    var stringList = try std.ArrayList(u8).initCapacity(stringArenaInterface, 10);

    var it = std.mem.tokenizeScalar(u8, line, ',');
    var start: u32 = 0;
    while (it.next()) |wish| {
        try stringList.appendSlice(stringArenaInterface, wish);
        const length = @as(u32, @intCast(wish.len));
        try stringRefList.append(stringRefArena.allocator(), .{ .start = start, .len = length });
        start += length;
    }

    var list: []u32 = try stringRefArena.allocator().alloc(u32, stringRefList.items.len);
    var aux: []u32 = try stringRefArena.allocator().alloc(u32, stringRefList.items.len);
    for (0..list.len) |i| {
        list[i] = @intCast(i);
        aux[i] = @intCast(i);
    }

    try mergesort(.{ .writer = &stdoutWriter.interface, .reader = &stdinReader.interface, .stringRefList = &stringRefList, .stringList = &stringList }, list, aux, 0, list.len - 1);

    _ = try stdoutWriter.interface.write("Your preference list is the following:\n");
    for (aux, 1..) |result, place| {
        try stdoutWriter.interface.print("{d:<3} {s}\n", .{ place, stringList.items[stringRefList.items[result].start .. stringRefList.items[result].start + stringRefList.items[result].len] });
    }
    try stdoutWriter.flush();
}

const startEnd = struct { start: u32, len: u32 };

const IoStuff = struct {
    writer: *Io.Writer,
    reader: *Io.Reader,
    stringRefList: *std.ArrayList(startEnd),
    stringList: *std.ArrayList(u8),
};

fn getWishList(stdoutWriter: *std.Io.File.Writer, stdinReader: *std.Io.File.Reader) ![]const u8 {
    _ = try stdoutWriter.interface.write("Enter a comma-seperated wish list\n");
    try stdoutWriter.flush();

    const line: []u8 = while (try stdinReader.interface.takeDelimiter('\n')) |input| {
        if (input.len != 0) break input else {
            _ = try stdoutWriter.interface.write("Empty input\n");
            try stdoutWriter.flush();
        }
    } else {
        _ = try stdoutWriter.interface.write("EOF reached, exiting\n");
        try stdoutWriter.flush();
        return error.NoWishListGiven;
    };

    return line;
}

fn mergesort(ioStuff: IoStuff, src: []u32, dst: []u32, left: usize, right: usize) !void {
    if (left >= right) return;
    const mid = (right + left) / 2;
    try mergesort(ioStuff, dst, src, left, mid); // Sort left half into src
    try mergesort(ioStuff, dst, src, mid + 1, right); // Sort right half into src
    try merge(ioStuff, src, dst, left, right); // merge from src back into dst
}

fn merge(ioStuff: IoStuff, src: []u32, dst: []u32, left: usize, right: usize) !void {
    const mid = (right + left) / 2;
    var leftPtr = left;
    var rightPtr = mid + 1;
    var dstPtr = left;

    while (leftPtr <= mid and rightPtr <= right) {
        if (try compare(ioStuff, src[leftPtr], src[rightPtr]) < 1) { // "Less than or equal to"
            dst[dstPtr] = src[leftPtr];
            leftPtr += 1;
        } else {
            dst[dstPtr] = src[rightPtr];
            rightPtr += 1;
        }
        dstPtr += 1;
    }

    while (leftPtr <= mid) {
        dst[dstPtr] = src[leftPtr];
        leftPtr += 1;
        dstPtr += 1;
    }

    while (rightPtr <= right) {
        dst[dstPtr] = src[rightPtr];
        rightPtr += 1;
        dstPtr += 1;
    }
}

fn compare(ioStuff: IoStuff, a0: usize, a1: usize) !i2 {
    const a0Ref = ioStuff.stringRefList.items[a0];
    const a1Ref = ioStuff.stringRefList.items[a1];
    try ioStuff.writer.print("Do you prefer {s} or {s} more? type l for the first, r for the second, or d if you dont care\n", .{ ioStuff.stringList.items[a0Ref.start .. a0Ref.start + a0Ref.len], ioStuff.stringList.items[a1Ref.start .. a1Ref.start + a1Ref.len] });
    try ioStuff.writer.flush();

    const response = while (try ioStuff.reader.takeDelimiter('\n')) |input| {
        if (input.len != 0 and (input[0] == 'l' or input[0] == 'r' or input[0] == 'd')) break input else {
            _ = try ioStuff.writer.write("Empty or invalid input\n");
            try ioStuff.writer.flush();
        }
    } else {
        _ = try ioStuff.writer.write("EOF reached, exiting\n");
        try ioStuff.writer.flush();
        return error.NoWishListGiven;
    };

    if (response[0] == 'l') return -1 else if (response[0] == 'r') return 1 else return 0;
}
