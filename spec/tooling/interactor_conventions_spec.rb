require "rails_helper"

module InteractorConventions
  def self.accepting_input
    Rails.autoloaders.main.eager_load_dir(Rails.root.join("app/interactors"))
    ApplicationInteractor.descendants.select do |klass|
      klass.dry_initializer.options.any? { |option| option.source == :input }
    end
  end
end

RSpec.describe InteractorConventions do
  it "gives each interactor accepting input a validation schema with declared fields" do
    accepting_input = described_class.accepting_input
    expect(accepting_input).not_to be_empty
    accepting_input.each do |klass|
      contract = klass.const_get(:ValidationContract, false)
      expect(contract.schema.key_map.to_a).not_to be_empty, klass.name
    end
  end
end
