# frozen_string_literal: true

# This migration comes from decidim_meetings_guest_registrations (originally 20261209100200)
# Optional period in which a meeting accepts registrations, with or without
# an account.
class AddRegistrationsPeriodToMeetings < ActiveRecord::Migration[8.1]
  def change
    add_column :decidim_meetings_meetings, :registrations_start_at, :datetime
    add_column :decidim_meetings_meetings, :registrations_end_at, :datetime
  end
end
