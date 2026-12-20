module Imports
  # Finalizes active runs whose items have all finished.
  #
  # @example Imports::FinalizeRuns.call
  class FinalizeRuns < ApplicationInteractor
    option :finalize_run, default: -> { Imports::FinalizeRun }

    def call
      Run.ready_to_finalize.select(:id).find_each do |run|
        yield finalize_run.call(input: { run_id: run.id })
      end

      Success()
    end
  end
end
