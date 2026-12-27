# Starts the commands at the same time, prints the output of each one whole, and fails when one of them fails
def run_side_by_side(commands)
  running = commands.map do |name, (command, options)|
    [name, IO.popen(command, err: [:child, :out], **(options || {}))]
  end
  failed = running.reject do |name, io|
    output = io.read
    io.close
    puts "== #{name}", output
    $?.success?
  end
  abort "failed: #{failed.map(&:first).join(", ")}" unless failed.empty?
end

def ruby_tests(directory)
  files = Dir[File.join(ROOT, "test", directory, "*_test.rb")].sort
  abort "no tests under test/#{directory}" if files.empty?
  [[RbConfig.ruby, "-e", "ARGV.each { |file| require file }", *files]]
end

def cli_tests
  [["pico", "test", *ENV["FILTER"]], { chdir: File.join(ROOT, "cli") }]
end

def lint
  [["bundle", "exec", "rubocop"], { chdir: ROOT }]
end

def core_tests(*selection)
  [[SWIFT, "test", "--package-path", CORE_DIR, *selection]]
end

PORTABLE_TESTS = {
  "test:ruby" => cli_tests, "test:tools" => ruby_tests("tools"), "lint" => lint
}.freeze

desc "Run the unit and integration layers"
task test: ["test:unit", "test:integration"]

desc "Check the code that CRuby runs with RuboCop's Lint"
task(:lint) { run_side_by_side("lint" => lint) }

namespace :test do
  desc "Run the part of the unit layer that needs no Mac (CLI, tools, lint, check:send_paths)"
  task portable: "check:send_paths" do
    run_side_by_side(PORTABLE_TESTS)
  end

  desc "Run the unit layer (test:portable and the Swift unit tests)"
  task unit: "check:send_paths" do
    run_side_by_side(PORTABLE_TESTS.merge("Swift unit tests" => core_tests("--skip", "ThermalPrinterIntegrationTests")))
  end

  desc "Run the integration layer against the product VM (test/integration, Swift integration tests)"
  task :integration do
    abort "#{APP_VM} not found - run `rake vm:build` first" unless File.executable?(APP_VM)
    run_side_by_side("test/integration" => ruby_tests("integration"),
                     "Swift integration tests" => core_tests("--filter", "ThermalPrinterIntegrationTests"))
  end

  desc "Run the CLI tests on the PicoRuby of cli/pico.lock. FILTER=<file substring>"
  task(:ruby) { run_side_by_side("test:ruby" => cli_tests) }

  desc "Run the CRuby minitest files under test/tools"
  task(:tools) { run_side_by_side("test:tools" => ruby_tests("tools")) }
end
