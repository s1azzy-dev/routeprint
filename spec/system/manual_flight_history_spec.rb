require "rails_helper"

RSpec.describe "Manual flight history", type: :system do
  let(:identity) { create(:user_identity) }
  let(:flights) { identity.user.travel_segments }

  before do
    create(:airport, place: create(:place, name: "Heathrow"), iata_code: "LHR")
    create(:airport, place: create(:place, name: "Gatwick"), iata_code: "LGW", icao_code: "EGKK")
    visit sign_in_path
    fill_in "Email", with: identity.email
    fill_in "Password", with: identity.password
    click_button "Sign in"
  end

  it "adds a date-only flight, edits it from history and confirms deletion" do
    submit_flight
    expect(page).to have_text("Flight added successfully")
    expect(page).to have_field("From", with: "")
    expect(flights.sole.departure_local_at).to be_nil

    click_link "My flights"
    click_link "Heathrow → Gatwick"
    edit_flight_number

    click_button "Delete flight"
    click_button "Yes, delete flight"
    expect(page).to have_text("No flights yet")
    expect(flights.count).to eq(0)
  end

  it "saves a second matching flight only after deliberate confirmation" do
    submit_flight
    expect(page).to have_text("Flight added successfully")
    submit_flight
    expect(page).to have_text("A similar flight already exists")
    expect(flights.count).to eq(1)
    click_button "Save another flight"
    expect(page).to have_no_button("Save another flight")
    click_link "My flights"
    expect(page).to have_link("Heathrow → Gatwick", count: 2)
    expect(flights.count).to eq(2)
  end

  def submit_flight
    fill_in "From", with: "LHR"
    find('[role="option"]', text: "Heathrow").click
    fill_in "To", with: "LGW"
    find('[role="option"]', text: "Gatwick").click
    # Type into Chrome's native month/day/year fields so React receives the change.
    find_field("Departure date").send_keys("06012020", :tab)
    click_button "Add", exact: true
  end

  def edit_flight_number
    click_link "Edit"
    expect(page).to have_field("Departure date", with: "2020-06-01")
    fill_in "Flight number", with: "AB1"
    click_button "Save flight"
    expect(page).to have_text("AB1")
    expect(flights.sole.flight_detail.flight_number).to eq("AB1")
  end
end
