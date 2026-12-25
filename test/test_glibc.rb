require 'rake_compiler_dock'
require 'test/unit'

class TestGlibc < Test::Unit::TestCase
  TEST_PLATFORM = ENV["TEST_PLATFORM"] || "x86_64-linux-gnu"
  TARGETS = {
    "aarch64-linux-gnu" => "aarch64-linux-gnu",
    "arm-linux-gnu" => "arm-linux-gnueabihf",
    "x86-linux-gnu" => "i686-linux-gnu",
    "x86_64-linux-gnu" => "x86_64-linux-gnu",
  }

  # A gem can require any symbol version up to the glibc version it is linked against.
  def test_readme_documents_the_minimum_glibc_version
    omit "only on linux-gnu platforms" unless TEST_PLATFORM.end_with?("linux-gnu")

    image = RakeCompilerDock::Starter.container_image_name(platform: TEST_PLATFORM)
    command = "echo __GLIBC__ __GLIBC_MINOR__ | #{TARGETS.fetch(TEST_PLATFORM)}-gcc -include features.h -E -P -"
    image_glibc = %x(docker run --rm #{image} bash -c '#{command}').split.join(".")

    readme = File.read(File.expand_path("../../README.md", __FILE__))
    documented_glibc = readme[/minimum supported glibc version .* is (\d+\.\d+)/, 1]

    assert_equal(image_glibc, documented_glibc)
  end
end
