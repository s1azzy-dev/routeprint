require "rails_helper"

RSpec.describe Flights::Create, :concurrent do
  self.use_transactional_tests = false

  subject(:results) { concurrent_results(user:, attributes:) }

  let(:country) { create(:country) }
  let(:user) { create(:user) }
  let(:origin) { create(:airport, place: create(:place, country:)).place }
  let(:destination) { create(:airport, place: create(:place, country:)).place }
  let(:airline) { create(:airline, :approved) }
  let(:attributes) do
    { departure_place_id: origin.id, arrival_place_id: destination.id,
      departure_date: "2020-06-01", creation_request_key: SecureRandom.uuid, marketing_airline_id: airline.id }
  end

  after do
    user.travel_segments.find_each(&:destroy!)
    user.reload.destroy!
    origin.destroy!
    destination.destroy!
    airline.reload.destroy!
    country.destroy!
  end

  it "commits one flight for concurrent submissions of one form" do
    expect(results).to all(be_success)
    expect(results.map { |result| result.value![:flight].id }.uniq.size).to eq(1)
    expect(user.travel_segments.count).to eq(1)
  end

  def concurrent_results(user:, attributes:)
    ready = Queue.new
    start = Queue.new
    threads = Array.new(2) do
      Thread.new do
        ActiveRecord::Base.connection_pool.with_connection do
          ready << true
          start.pop
          described_class.call(input: { user: User.find(user.id), attributes: })
        end
      end
    end
    2.times { ready.pop }
    2.times { start << true }
    threads.map(&:value)
  end
end
