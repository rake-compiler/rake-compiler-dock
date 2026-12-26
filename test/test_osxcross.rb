require 'rake_compiler_dock'
require 'shellwords'
require 'test/unit'

class TestOsxcross < Test::Unit::TestCase
  TEST_PLATFORM = ENV["TEST_PLATFORM"] || "arm64-darwin"
  TARGETS = {
    "arm64-darwin" => "aarch64-apple-darwin",
    "x86_64-darwin" => "x86_64-apple-darwin",
  }

  # Shells and Ruby can run a script that has no shebang. Python's `subprocess` can't.
  def test_compiler_starts_without_a_shell
    omit "only on darwin platforms" unless TARGETS.key?(TEST_PLATFORM)

    image = RakeCompilerDock::Starter.container_image_name(platform: TEST_PLATFORM)
    command = %(python3 -c 'import subprocess; subprocess.check_call(["#{TARGETS.fetch(TEST_PLATFORM)}-clang", "--version"])')
    output = %x(docker run --rm #{image} bash -c #{command.shellescape} 2>&1)

    assert_equal(0, $?.exitstatus, output)
  end
end
