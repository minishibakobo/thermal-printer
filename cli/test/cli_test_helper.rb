REPO_ROOT = File.expand_path("../..", ENV["PICO_TEST_DIR"])

gem_dir = "#{REPO_ROOT}/vendor/picoruby-phomemo-thermal-printer"
sources = Dir["#{gem_dir}/mrblib/**/*.rb"].sort
raise "#{gem_dir} not found - run `rake vendor:gem` first" if sources.empty?

# Without BLE there is no transport.rb; FakeTransport takes its place
sources.reject { |file| file.end_with?("/transport.rb") }.each { |file| load file }
load "#{gem_dir}/test/mock/fake_transport.rb"
load "#{REPO_ROOT}/cli/phomemo_cli.rb"
