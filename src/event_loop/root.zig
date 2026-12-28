// https://github.com/nodejs/node/blob/main/deps/uv/src/unix/core.c#L427
// https://github.com/nodejs/node/blob/main/deps/uv/include/uv.h#L1941-L1956
//https://github.com/nodejs/node/blob/main/deps/uv/src/unix/core.c#L427-L492
const std = @import("std");
const LinkedList = @import("doubly_linked_list.zig");
const TimerHandle = @import("timers.zig").TimerHandle;
const Timers = @import("timers.zig").Timers;

pub const Callback = *const fn (ctx: *anyopaque, allocator: std.mem.Allocator, args: *anyopaque) anyerror!void;
pub const EventLoopContext = struct {
    io: std.Io,
    time: std.Io.Clock.Timestamp,
};
const EventLoopError = error{UnallocatedEventLoopError} || std.mem.Allocator.Error;

pub const EventLoop = struct {
    const Self = @This();
    var current_event_loop: ?*Self = null;

    pub fn get_event_loop(allocator: std.mem.Allocator, io: std.Io) !*Self {
        if (current_event_loop) |loop| {
            std.debug.print("Already exists\n", .{});
            return loop;
        }
        const new_event_loop = try allocator.create(EventLoop);
        errdefer allocator.destroy(new_event_loop);
        new_event_loop.running = false;

        const timers = try allocator.create(Timers.TimerQueue);
        errdefer allocator.destroy(timers);
        timers.init();

        const pending_queue = try allocator.create(LinkedList.DoublyLinkedList(Callback));
        errdefer allocator.destroy(pending_queue);
        pending_queue.init();

        new_event_loop.timers = timers;
        new_event_loop.pending_queue = pending_queue;
        new_event_loop.event_loop_context = .{ .io = io, .time = std.Io.Clock.Timestamp.now(io, .boot) };

        current_event_loop = new_event_loop;
        return current_event_loop.?;
    }

    pub fn deinit(self: *EventLoop, allocator: std.mem.Allocator) void {
        if (current_event_loop != null) {
            self.timers.init();
            self.pending_queue.init();
            allocator.destroy(self.timers);
            allocator.destroy(self.pending_queue);
            current_event_loop = null;
            allocator.destroy(self);
        }
    }

    fn update_loop_time(self: *EventLoop) void {
        //TODO: Update the loop time based on the actual elapsed time instead of a fixed duration.
        self.event_loop_context.time = self.event_loop_context.time.addDuration(.{ .raw = std.Io.Duration.fromMilliseconds(301), .clock = .boot });
    }
    pub fn schedule_timer(self: *EventLoop, t: *Timers.TimerQueue.Node) void {
        Timers.schedule(self.timers, t, &self.event_loop_context);
    }

    fn poll_scheduled_timers(self: *EventLoop) !void {
        try Timers.poll_timers(self.timers, &self.event_loop_context);
    }

    fn tick(self: *EventLoop) !void {
        update_loop_time(self);
        try self.poll_scheduled_timers();
    }

    pub fn run(self: *EventLoop) !void {
        while (self.running) {
            try self.tick();
        }
    }

    event_loop_context: EventLoopContext = undefined,
    running: bool = false,
    timers: *Timers.TimerQueue = undefined,
    pending_queue: *LinkedList.DoublyLinkedList(Callback) = undefined,
};

test "event_loop.get_event_loop" {
    const event_loop = try EventLoop.get_event_loop(std.testing.allocator, std.testing.io);
    defer event_loop.deinit(std.testing.allocator);

    try std.testing.expect(!event_loop.running);
    try std.testing.expect(event_loop.timers.is_empty());
    try std.testing.expect(event_loop.pending_queue.is_empty());

    const event_loop2 = try EventLoop.get_event_loop(std.testing.allocator, std.testing.io);
    defer event_loop2.deinit(std.testing.allocator);
    try std.testing.expect(event_loop2 == event_loop);
}

test "event_loop.deinit" {
    const event_loop = try EventLoop.get_event_loop(std.testing.allocator, std.testing.io);
    event_loop.deinit(std.testing.allocator);
   try std.testing.expect(EventLoop.current_event_loop == null);
   
}

test "event_loop.schedule_timer" {
    const HandlerArguments = struct { w: std.Io.Writer, io: std.Io };
    var buffer: [128]u8 = undefined;
    const stdout = std.Io.Writer.fixed(&buffer);

    const event_loop = try EventLoop.get_event_loop(std.testing.allocator, std.testing.io);
    defer event_loop.deinit(std.testing.allocator);

    var wr: HandlerArguments = .{
        .w = stdout,
        .io = std.testing.io
    };
    const handle1 = struct {
        fn callback(args: *anyopaque) anyerror!void {
            const ctx: *HandlerArguments = @ptrCast(@alignCast(args));
            try ctx.w.print("Hello world!", .{});
        }
    }.callback;

    const timer_handler1 = TimerHandle.init(300, &handle1, @ptrCast(&wr));
    var timer_node: Timers.TimerQueue.Node = undefined;
    timer_node.init(timer_handler1);

    event_loop.schedule_timer(&timer_node);
    try std.testing.expect(!event_loop.timers.is_empty());
    try std.testing.expect(event_loop.timers.size() == 1);
}

test "event_loop.poll_scheduled_timers" {
    const HandlerArguments = struct { w: std.Io.Writer, io: std.Io };
    var buffer: [128]u8 = undefined;
    const stdout: std.Io.Writer = .fixed(&buffer);

    var event_loop = try EventLoop.get_event_loop(std.testing.allocator, std.testing.io);
    defer event_loop.deinit(std.testing.allocator);

    var wr: HandlerArguments = .{
        .w = stdout,
        .io = std.testing.io
    };
    const handle1 = struct {
        fn callback(args: *anyopaque) anyerror!void {
            const ctx: *HandlerArguments = @ptrCast(@alignCast(args));
            try ctx.w.print("Hello world!", .{});
        }
    }.callback;

    const timer_handler1 = TimerHandle.init(300, &handle1, @ptrCast(&wr));
    var timer_node: Timers.TimerQueue.Node = undefined;
    timer_node.init(timer_handler1);

    event_loop.schedule_timer(&timer_node);
    // Simulate a loop has passed.
    event_loop.event_loop_context.time =  event_loop.event_loop_context.time.addDuration(.{ .raw = std.Io.Duration.fromMilliseconds(301), .clock = .boot });
    try event_loop.poll_scheduled_timers();
    try std.testing.expect(event_loop.timers.is_empty());
}
