# frozen_string_literal: true

# Converts addresses to coordinates using the Geocoder gem.
# Returns latitude/longitude for the weather API and zip code for caching.
class AddressGeocoder
  class GeocodingError < StandardError; end

  Result = Struct.new(:latitude, :longitude, :zip_code, :formatted_address, keyword_init: true) do
    def valid?
      latitude.present? && longitude.present?
    end
  end

  def initialize(address)
    @address = address
  end

  def call
    return error_result("Address cannot be blank") if @address.blank?

    geocoded = Geocoder.search(@address).first

    if geocoded
      Result.new(
        latitude: geocoded.latitude,
        longitude: geocoded.longitude,
        zip_code: extract_zip_code(geocoded),
        formatted_address: geocoded.address
      )
    else
      error_result("Unable to geocode address")
    end
  rescue StandardError => e
    Rails.logger.error("Geocoding failed: #{e.message}")
    error_result("Geocoding service error: #{e.message}")
  end

  private

  def extract_zip_code(geocoded)
    # Nominatim and other providers structure postal codes differently
    return geocoded.postal_code if geocoded.postal_code

    if geocoded.respond_to?(:data) && geocoded.data.respond_to?(:dig)
      geocoded.data.dig("address", "postcode")
    elsif geocoded.respond_to?(:data) && geocoded.data.is_a?(Hash)
      geocoded.data["postcode"]
    end
  end

  def error_result(message)
    raise GeocodingError, message
  end
end
