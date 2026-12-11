# frozen_string_literal: true

# This migration comes from decidim_meetings_guest_registrations (originally 20261209100300)
# Text shown above the registration form of a meeting, as the announcement of
# the surveys.
class AddRegistrationFormAnnouncementToMeetings < ActiveRecord::Migration[8.1]
  def change
    add_column :decidim_meetings_meetings, :registration_form_announcement, :jsonb
  end
end
