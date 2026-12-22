# frozen_string_literal: true

# This migration comes from decidim_meetings_guest_registrations (originally 20261209100100)
# Guests can turn off the e-mails about a meeting (changes, cancellation and
# reminder) and keep their registration.
class AddNotificationsEnabledToGuestRegistrations < ActiveRecord::Migration[8.1]
  def change
    add_column :decidim_meetings_guest_registrations, :notifications_enabled, :boolean, default: true, null: false
  end
end
