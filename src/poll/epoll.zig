const std = @import("std");
const builtin = @import("builtin");
const posix = std.posix;
const Monitor = @import("interfaces.zig").Monitor;
const Source = @import("interfaces.zig").Source;
const Intent = @import("interfaces.zig").Intent;
const linux = std.os.linux;
const EventRuntime = @import("interfaces.zig").EventRuntime;

const Self = @This();

fd: i32 = 0,
fn init() linux.E!Monitor {
    const ep = posix.system.epoll_create1(linux.EPOLL.CLOEXEC);
    if (ep < 0) return posix.system.errno(ep);

    return Monitor{
        ._ep = ep, // Initialize the file descriptor to 0 or any default value
        // ._events = []EventRuntime.current(),
        ._initFn = &init,
        ._deinitFn = &deinit,
        ._monitorFn = &monitor,
    };
}

fn deinit(self: *Monitor) void {

    // Implementation for deinitializing the epoll Monitor
    if (self._fd != 0) {
        // _ = linux.close(self.fd);
        // self.fd = 0;
    }
}

fn monitor(_: *anyopaque, epoll_fd: i32, events: []EventRuntime, maxevents: u32, timeout: i32) anyerror!void {
    // Implementation for monitoring the file descriptor using epoll
    const n = linux.epoll_wait(epoll_fd, events, maxevents, timeout);
    if (n < 0) {
        // Handle error
    }
    var i: u32 = 0;
    while (i < n) {
        // const ev = events[i];
        // Process each event
        i += 1;
    }
}
pub fn register(self: *anyopaque, source: Source, intent: Intent) anyerror!void {
    const change: EventRuntime = EventRuntime{
        .ident = source.owned_fd,
        .events = if (intent == Intent.Read) linux.EPOLL.IN else linux.EPOLL.OUT,
        .data = 0,
    };

    return linux.epoll_ctl(self._ep, linux.EPOLL.CTL_ADD, source.owned_fd, &change);
}
pub fn unregister(self: *anyopaque, source: Source) anyerror!void {
    const change: EventRuntime = EventRuntime{
        .ident = source.owned_fd,
        .events = linux.EPOLL.NONE,
        .data = 0,
    };

    return linux.epoll_ctl(self._ep, linux.EPOLL.CTL_DEL, source.owned_fd, &change);
}

test "epoll.init" {
    if (builtin.os.tag != .linux) return;
    const epoll = init(0);
    try std.testing.expect(epoll._fd == 0);
}
