RSpec.shared_context "with Solid Queue" do
  around do |example|
    previous = ActiveJob::Base.queue_adapter
    ActiveJob::Base.queue_adapter = :solid_queue
    example.run
  ensure
    ActiveJob::Base.queue_adapter = previous
  end

  def expect_ready_import_job(item)
    job = SolidQueue::Job.where(queue_name: "imports").sole
    expect(job.class_name).to eq(Imports::RunItemJob.name)
    expect(job.arguments.fetch("arguments")).to eq([ item.id ])
    expect(job.ready_execution).to be_present
  end

  def perform_queued_job(queue)
    worker = SolidQueue::Process.register(kind: "Worker", pid: Process.pid, name: SecureRandom.uuid)
    SolidQueue::ReadyExecution.claim([ queue ], 1, worker.id).sole.perform
  end
end
