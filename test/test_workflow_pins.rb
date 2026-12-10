require 'test/unit'
require_relative "../build/workflow_pins"

class TestWorkflowPins < Test::Unit::TestCase
  TEMPLATE = <<~YAML
    steps:
      - uses: actions/checkout@aaaa # v4.0.0
        with:
          persist-credentials: false
      - name: cache
        uses: actions/cache@bbbb # v4.0.0
  YAML

  def test_apply_uses_the_pin_from_an_existing_workflow
    pins = RakeCompilerDock::WorkflowPins.new(<<~YAML)
      - uses: actions/checkout@cccc # v6.0.0
    YAML

    assert_equal(<<~YAML, pins.apply(TEMPLATE))
      steps:
        - uses: actions/checkout@cccc # v6.0.0
          with:
            persist-credentials: false
        - name: cache
          uses: actions/cache@bbbb # v4.0.0
    YAML
  end

  def test_apply_keeps_a_suppression_comment_from_an_existing_workflow
    pins = RakeCompilerDock::WorkflowPins.new(<<~YAML)
      uses: actions/cache@dddd # zizmor: ignore[cache-poisoning] -- reason # v5.0.0
    YAML

    assert_match(
      "    uses: actions/cache@dddd # zizmor: ignore[cache-poisoning] -- reason # v5.0.0\n",
      pins.apply(TEMPLATE),
    )
  end

  def test_apply_without_existing_workflows_returns_the_template
    assert_equal(TEMPLATE, RakeCompilerDock::WorkflowPins.new.apply(TEMPLATE))
  end

  def test_conflicting_pins_raise
    error = assert_raise(ArgumentError) do
      RakeCompilerDock::WorkflowPins.new(
        "- uses: actions/checkout@cccc # v6.0.0\n",
        "- uses: actions/checkout@eeee # v6.1.0\n",
      )
    end
    assert_match("actions/checkout", error.message)
  end

  def test_from_files_skips_missing_files
    pins = RakeCompilerDock::WorkflowPins.from_files(["does/not/exist.yml"])

    assert_equal(TEMPLATE, pins.apply(TEMPLATE))
  end
end
