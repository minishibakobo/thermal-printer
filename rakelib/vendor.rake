require "yaml"

VENDOR_LOCK = File.join(ROOT, "vendor.yml")

def vendor_head(dir)
  `git -C #{dir} rev-parse --verify --quiet HEAD`.strip if Dir.exist?(File.join(dir, ".git"))
end

# Returns whether the checkout moved to another commit
def vendor_checkout(name)
  repo = YAML.load_file(VENDOR_LOCK).fetch(name)
  dir = File.join(ROOT, repo["path"])
  moved = vendor_head(dir) != repo["revision"]
  if moved
    sh "git", "init", "--quiet", dir
    sh "git", "-C", dir, "fetch", "--quiet", "--depth", "1", repo["source"], repo["revision"]
    sh "git", "-C", dir, "checkout", "--quiet", "--detach", repo["revision"]
  end
  sh "git", "-C", dir, "submodule", "update", "--quiet", "--init", "--recursive", "--depth", "1"
  sh "git", "-C", dir, "submodule", "foreach", "--quiet", "--recursive", "git clean -ffdxq" if moved
  moved
end

def vendor_checkout_for_vm(*names)
  moved = names.map { |name| vendor_checkout(name) }
  Rake::Task["vm:clean"].invoke if moved.any?
end

namespace :vendor do
  desc "Fetch the phomemo gem at the commit in vendor.yml (enough for test:portable)"
  task(:gem) { vendor_checkout_for_vm("gem") }

  desc "Fetch the gem, R2P2-darwin and picoruby at the commits in vendor.yml; a new commit drops the built VM"
  task setup: :gem do
    vendor_checkout_for_vm("r2p2_darwin", "picoruby")
    sh MRUBY_BUILD_ENV, "rake", "-C", RD, "setup"
  end

  desc "Move every commit in vendor.yml to the head of its branch, then run vendor:setup"
  task :update do
    text = File.read(VENDOR_LOCK)
    YAML.load(text).each_value do |repo|
      head = `git ls-remote #{repo["source"]} refs/heads/#{repo["branch"]}`.split.first
      abort "cannot read #{repo["branch"]} of #{repo["source"]}" if head.nil?
      puts "[vendor] #{repo["path"]} #{repo["revision"]} -> #{head}"
      text = text.sub(repo["revision"], head)
    end
    File.write(VENDOR_LOCK, text)
    Rake::Task["vendor:setup"].invoke
  end
end
