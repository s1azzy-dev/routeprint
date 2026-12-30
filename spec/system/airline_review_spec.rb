require "rails_helper"

RSpec.describe "Airline review", type: :system do
  let(:identity) { create(:user_identity, user: create(:user, role: "admin")) }
  let!(:airline) { create(:airline) }

  it "corrects and approves a pending carrier" do
    visit sign_in_path
    fill_in "Email", with: identity.email
    fill_in "Password", with: identity.password
    click_button "Sign in"
    expect(page).to have_link("My flights")
    visit admin_airlines_path
    fill_in "Name", with: "New Airways"
    click_button "Save changes"
    expect(page).to have_text("Changes saved")
    accept_confirm { click_button "Approve" }
    expect(page).to have_text("No pending airlines")
    expect(airline.reload).to have_attributes(name: "New Airways", review_status: "approved")
  end
end
