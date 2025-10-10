# frozen_string_literal: true

require "test_helper"

class AddressGeocoderTest < ActiveSupport::TestCase
  test "successfully geocodes valid address" do
    Geocoder::Lookup::Test.reset
    Geocoder::Lookup::Test.add_stub(
      "1600 Amphitheatre Parkway, Mountain View, CA",
      [{
        "coordinates" => [ 37.4224082, -122.0856086 ],
        "address" => "1600 Amphitheatre Parkway, Mountain View, CA 94043, USA",
        "postal_code" => "94043"
      }]
    )

    geocoder = AddressGeocoder.new("1600 Amphitheatre Parkway, Mountain View, CA")
    result = geocoder.call

    assert result.valid?
    assert_in_delta 37.4224082, result.latitude, 0.0001
    assert_in_delta(-122.0856086, result.longitude, 0.0001)
    assert_equal "94043", result.zip_code
  end

  test "raises error for blank address" do
    geocoder = AddressGeocoder.new("")

    error = assert_raises(AddressGeocoder::GeocodingError) do
      geocoder.call
    end

    assert_match "Address cannot be blank", error.message
  end

  test "raises error when geocoding fails" do
    Geocoder::Lookup::Test.reset
    Geocoder::Lookup::Test.add_stub("invalid address", [])

    geocoder = AddressGeocoder.new("invalid address")

    error = assert_raises(AddressGeocoder::GeocodingError) do
      geocoder.call
    end

    assert_match "Unable to geocode address", error.message
  end

  test "handles geocoding service errors gracefully" do
    geocoder = AddressGeocoder.new("error address")

    Geocoder.stub :search, ->(_) { raise StandardError.new("Service down") } do
      error = assert_raises(AddressGeocoder::GeocodingError) do
        geocoder.call
      end

      assert_match(/Geocoding service error/, error.message)
    end
  end
end
