module RakeCompilerDock
  # Dependabot bumps the action pins in generated workflows, not in their erb template.
  # Regenerating a workflow keeps the pins already in the generated files.
  # A pin is all the text after the "@", trailing comments included.
  class WorkflowPins
    USES = /^(?<prefix>\s*(?:-\s+)?uses:\s+)(?<action>[^@\s]+)@(?<ref>.*)$/

    def self.from_files(paths)
      new(*paths.select { |path| File.exist?(path) }.map { |path| File.read(path) })
    end

    def initialize(*workflows)
      @pins = {}
      workflows.each do |workflow|
        workflow.scan(USES) do
          action, ref = $~[:action], $~[:ref]
          if @pins.key?(action) && @pins[action] != ref
            raise ArgumentError, "conflicting pins for #{action}: #{@pins[action].inspect} and #{ref.inspect}"
          end
          @pins[action] = ref
        end
      end
    end

    def apply(template)
      template.gsub(USES) do
        "#{$~[:prefix]}#{$~[:action]}@#{@pins.fetch($~[:action], $~[:ref])}"
      end
    end
  end
end
