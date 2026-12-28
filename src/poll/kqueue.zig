const std = @import("std");
const builtin = @import("builtin");
const Monitor = @import("interfaces.zig").Monitor;
const Source = @import("interfaces.zig").Source;
const KQueue = std.Io.Kqueue;
const posix = std.posix;
const EventRuntime = @import("interfaces.zig").EventRuntime;
const Intent = @import("interfaces.zig").Intent;


const KQueueError = KQueue.KEventError;

const Self = @This();

fd: i32 = 0,

fn init(fd: i32) Monitor {
    return Monitor{
        ._fd = fd, // Initialize the file descriptor to 0 or any default value
        ._initFn = &init,
        ._deinitFn = &deinit,
        ._monitorFn = &monitor,
    };
}

fn deinit(_self: *anyopaque) void {
    const self: *Self = @ptrCast(@alignCast(_self));
    // Implementation for deinitializing the epoll Monitor
    if (self.fd != 0) {
        // _ = linux.close(self.fd);
        // self.fd = 0;
    }
}
fn monitor(_: *anyopaque, epoll_fd: i32, events: []EventRuntime, _: u32, timeout: i32) anyerror!void {
    const eventlist: []EventRuntime = undefined;

    const timeout_spec = posix.timespec{
        .sec = @divFloor(timeout, 1000),
        .nsec = @mod(timeout, 1000) * 1000000,
    };
    // Implementation for monitoring the file descriptor using epoll
    const event_count = try KQueue.kevent(epoll_fd, events, eventlist, &timeout_spec);

    var i: u32 = 0;
    while (i < event_count) {
        // const ev = eventlist[i];
        // Process each event
        i += 1;
    }
    // }
}
pub fn register(self: *anyopaque,source: Source, intent: Intent) anyerror!void {
    const change: EventRuntime = EventRuntime{
        .ident = source.owned_fd,
        .filter = if (intent == Intent.Read) std.posix.system.EVFILT.READ else std.posix.system.EVFILT.WRITE,
        .flags = std.posix.system.EV.ADD,
        .fflags = 0,
        .data = 0,
        .udata = null,
    };

    return KQueue.kevent(self._fd, &change, 1, null, &posix.timespec{});
}

pub fn unregister(self: *Monitor, fd: u32) anyerror!void {
    const change: EventRuntime = EventRuntime{
        .ident = fd,
        .filter = std.posix.system.EVFILT.READ,
        .flags = std.posix.system.EV.DELETE,
        .fflags = 0,
        .data = 0,
        .udata = null,
    };
    return KQueue.kevent(self._fd, &change, 1, null, &posix.timespec{});
}

test "kqueue init" {
    if (builtin.os.tag != .macos) return;
    const kqueue = init(0);
    try std.testing.expect(kqueue._fd == 0);
}
