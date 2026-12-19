namespace :imports do
  desc "Close an abandoned import after stopping workers (RUN_ID and WORKERS_STOPPED=yes required)"
  task recover: :environment do
    run_id = ENV.fetch("RUN_ID", "")
    abort "Specify one positive RUN_ID" unless run_id.match?(/\A[1-9]\d*\z/)
    abort "Stop import workers first and confirm WORKERS_STOPPED=yes" unless ENV["WORKERS_STOPPED"] == "yes"

    result = Imports::RecoverRun.call(input: { run_id: run_id.to_i })
    abort "Recovery failed: #{result.failure.fetch(:code)}" if result.failure?

    puts "Import #{run_id}: #{result.value!.fetch(:run).status}"
  end
end
