require "rbconfig"

ROOT         = File.expand_path(__dir__)
RD           = File.join(ROOT, "vendor", "R2P2-darwin")
PICORUBY_SRC = File.join(RD, "vendor", "picoruby")
GEM_DIR      = File.join(ROOT, "vendor", "picoruby-phomemo-thermal-printer")

# For a child that builds mruby: this CRuby's rake, and Xcode's swift before any other.
# Only for them, because macOS has an editor named /usr/bin/pico
MRUBY_BUILD_ENV = { "PATH" => [RbConfig::CONFIG["bindir"], "/usr/bin", ENV["PATH"]].join(":") }
