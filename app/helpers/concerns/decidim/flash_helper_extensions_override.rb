# frozen_string_literal: true

module Decidim
  # Marks the responses that display flash messages with the X-Decidim-Flash
  # header, so the service worker does not store them in its cache, as the
  # messages only make sense for the current request (see
  # app/packs/src/decidim/sw/sw.js).
  #
  # Decidim::FlashHelperExtensions defines display_flash_messages directly in
  # ActionView::Base, so this module is prepended there.
  #
  # Delete once we use a decidim version with https://github.com/decidim/decidim/pull/18381
  module FlashHelperExtensionsOverride
    def display_flash_messages(...)
      response&.set_header("X-Decidim-Flash", "true") if flash.any? { |key, _value| !ignored_key?(key.to_sym) }

      super
    end
  end
end
