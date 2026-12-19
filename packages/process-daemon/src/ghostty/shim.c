// Rust and Zig disagree on the loong64 C ABI for the large
// GhosttyFormatterTerminalOptions struct passed by value. Call through this
// pointer-based shim, compiled with the same Zig as libghostty-vt, so the
// by-value call uses the library's ABI.
#include <ghostty/vt.h>

GhosttyResult opencode_ghostty_formatter_terminal_new(
    const GhosttyAllocator* allocator,
    GhosttyFormatter* formatter,
    GhosttyTerminal terminal,
    const GhosttyFormatterTerminalOptions* options) {
  return ghostty_formatter_terminal_new(allocator, formatter, terminal, *options);
}
