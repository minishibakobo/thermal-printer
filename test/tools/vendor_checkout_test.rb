require "minitest/autorun"
require "fileutils"
require "open3"
require "rbconfig"
require "tmpdir"
require "yaml"

class VendorCheckoutTest < Minitest::Test
  GIT_ENV = {
    "GIT_CONFIG_COUNT" => "1", "GIT_CONFIG_KEY_0" => "protocol.file.allow", "GIT_CONFIG_VALUE_0" => "always",
    "GIT_AUTHOR_NAME" => "t", "GIT_AUTHOR_EMAIL" => "t@example.com", "GIT_COMMITTER_NAME" => "t", "GIT_COMMITTER_EMAIL" => "t@example.com"
  }.freeze
  VENDOR_RAKE = File.expand_path("../../rakelib/vendor.rake", __dir__)

  def setup
    @tmp = File.realpath(Dir.mktmpdir)
    @source = File.join(@tmp, "source")
    @root = File.join(@tmp, "root")
    parser = File.join(@tmp, "parser")
    [parser, @source, @root].each { |dir| FileUtils.mkdir_p(dir) }
    [parser, @source].each { |dir| git(dir, "init", "--quiet") }
    commit(parser, "template")
    git(@source, "submodule", "--quiet", "add", parser, "parser")
    @old = commit(@source, "one")
    @new = commit(@source, "two")
    File.write(File.join(@root, "Rakefile"), <<~RUBY)
      ROOT = #{@root.dump}
      load #{VENDOR_RAKE.dump}
      task(:checkout) { puts vendor_checkout("vm") }
    RUBY
  end

  def teardown
    FileUtils.rm_rf(@tmp)
  end

  def run!(*command, dir)
    output, status = Open3.capture2e(GIT_ENV, *command, chdir: dir)
    assert status.success?, output
    output
  end

  def git(dir, *args) = run!("git", *args, dir)

  def commit(dir, name)
    File.write(File.join(dir, name), name)
    git(dir, "add", "-A")
    git(dir, "commit", "--quiet", "-m", name)
    git(dir, "rev-parse", "HEAD").strip
  end

  def checkout(revision)
    File.write(File.join(@root, "vendor.yml"), YAML.dump("vm" => { "path" => "vendor/vm", "source" => @source, "revision" => revision }))
    run!(RbConfig.ruby, "-rrake", "-e", "Rake.application.run", "checkout", @root).lines.last.strip
  end

  def test_a_move_drops_what_the_old_commit_generated_in_a_submodule
    generated = File.join(@root, "vendor/vm/parser/generated.c")
    assert_equal "true", checkout(@old)
    File.write(generated, "old")
    assert_equal "true", checkout(@new)
    refute_path_exists generated
    assert_path_exists File.join(@root, "vendor/vm/parser/template")
  end

  def test_the_same_commit_keeps_what_was_generated
    generated = File.join(@root, "vendor/vm/parser/generated.c")
    checkout(@old)
    File.write(generated, "now")
    assert_equal "false", checkout(@old)
    assert_path_exists generated
  end
end
