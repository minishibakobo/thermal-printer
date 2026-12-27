require "cli_test_helper"

class SyntaxTest < Picotest::Test
  FILES = %w[cli/print.rb dualkey/app.rb dualkey/firmware/main_task.rb dualkey/qemu/lean_transport.rb
             dualkey/qemu/probe_body.rb ios/app.rb]

  def test_the_files_that_no_other_test_loads_compile
    FILES.each do |file|
      output = IO.popen("#{ENV["RUBY"]} -c '#{REPO_ROOT}/#{file}' 2>&1") { |io| io.read }
      assert_equal("Syntax OK: #{REPO_ROOT}/#{file}", output.strip)
    end
  end
end
