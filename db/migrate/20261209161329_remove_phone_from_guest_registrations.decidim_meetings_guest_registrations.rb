# frozen_string_literal: true

# This migration comes from decidim_meetings_guest_registrations (originally 20261209100000)
# Guests are no longer asked for a phone. The column is dropped, so the phones
# already collected are deleted.
class RemovePhoneFromGuestRegistrations < ActiveRecord::Migration[8.1]
  def change
    remove_column :decidim_meetings_guest_registrations, :phone, :text
  end
end
