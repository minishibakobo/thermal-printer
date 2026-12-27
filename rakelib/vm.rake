PRODUCT_BUILD_DIR = File.join(RD, "build")

namespace :vm do
  desc "Build picoruby with build_config/darwin-thermal-printer.rb into vendor/R2P2-darwin/build"
  task :build do
    abort "#{PICORUBY_SRC} not found - run `rake vendor:setup` first" unless Dir.exist?(PICORUBY_SRC)
    sh MRUBY_BUILD_ENV.merge("MRUBY_BUILD_DIR" => PRODUCT_BUILD_DIR,
                             "MRUBY_CONFIG" => File.join(ROOT, "build_config", "darwin-thermal-printer.rb")),
       "rake", "-C", PICORUBY_SRC
  end

  desc "Remove the built product VM"
  task :clean do
    rm_rf File.join(PRODUCT_BUILD_DIR, "host")
  end
end
