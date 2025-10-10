# frozen_string_literal: true

require "test_helper"

class ForecastRetrievalServiceTest < ActiveSupport::TestCase
  def setup
    super
    @address = "1600 Amphitheatre Parkway, Mountain View, CA"
    @mock_geocode_result = AddressGeocoder::Result.new(
      latitude: 37.4224082,
      longitude: -122.0856086,
      zip_code: "94043",
      formatted_address: "1600 Amphitheatre Parkway, Mountain View, CA 94043, USA"
    )

    @mock_weather_data = {
      current: {
        temperature: 65,
        short_forecast: "Sunny",
        detailed_forecast: "Sunny with clear skies"
      },
      extended: [
        {
          name: "Today",
          temperature: 72,
          temperature_unit: "F",
          is_daytime: true,
          short_forecast: "Sunny",
          detailed_forecast: "Sunny with clear skies"
        },
        {
          name: "Tonight",
          temperature: 55,
          temperature_unit: "F",
          is_daytime: false,
          short_forecast: "Clear",
          detailed_forecast: "Clear skies"
        }
      ]
    }
  end

  # Helper class that mimics AddressGeocoder for testing
  class MockGeocoderClass
    @@result = nil

    def self.set_result(result)
      @@result = result
    end

    def initialize(address)
      @address = address
    end

    def call
      @@result
    end
  end

  # Helper class that mimics WeatherApiClient for testing
  class MockApiClientClass
    @@data = nil

    def self.set_data(data)
      @@data = data
    end

    def initialize
    end

    def fetch_forecast(latitude:, longitude:)
      @@data
    end
  end

  test "fetches and caches forecast on first request" do
    MockGeocoderClass.set_result(@mock_geocode_result)
    MockApiClientClass.set_data(@mock_weather_data)

    service = ForecastRetrievalService.new(
      @address,
      geocoder: MockGeocoderClass,
      api_client: MockApiClientClass
    )

    forecast = service.call

    assert_not forecast.cached?
    assert_equal "1600 Amphitheatre Parkway, Mountain View, CA 94043, USA", forecast.location
    assert_equal "94043", forecast.zip_code
    assert_equal 65, forecast.current_temperature
    assert_equal 72, forecast.high_temperature
    assert_equal 55, forecast.low_temperature
  end

  test "returns cached forecast on subsequent requests" do
    # First request - populate cache
    MockGeocoderClass.set_result(@mock_geocode_result)
    MockApiClientClass.set_data(@mock_weather_data)

    service1 = ForecastRetrievalService.new(
      @address,
      geocoder: MockGeocoderClass,
      api_client: MockApiClientClass
    )

    first_forecast = service1.call

    # Second request - should use cache (API won't be called due to cache)
    service2 = ForecastRetrievalService.new(
      @address,
      geocoder: MockGeocoderClass,
      api_client: MockApiClientClass
    )

    cached_forecast = service2.call

    assert cached_forecast.cached?
    assert_equal first_forecast.current_temperature, cached_forecast.current_temperature
    assert_equal first_forecast.zip_code, cached_forecast.zip_code
  end

  test "cache expires after 30 minutes" do
    # First request
    MockGeocoderClass.set_result(@mock_geocode_result)
    MockApiClientClass.set_data(@mock_weather_data)

    service1 = ForecastRetrievalService.new(
      @address,
      geocoder: MockGeocoderClass,
      api_client: MockApiClientClass
    )

    service1.call

    # Simulate time passing
    travel 31.minutes do
      # Set data again for second request
      MockGeocoderClass.set_result(@mock_geocode_result)
      MockApiClientClass.set_data(@mock_weather_data)

      service2 = ForecastRetrievalService.new(
        @address,
        geocoder: MockGeocoderClass,
        api_client: MockApiClientClass
      )

      forecast = service2.call

      assert_not forecast.cached?
    end
  end

  test "handles missing zip code gracefully" do
    geocode_result_no_zip = AddressGeocoder::Result.new(
      latitude: 37.4224082,
      longitude: -122.0856086,
      zip_code: nil,
      formatted_address: "Some Address"
    )

    MockGeocoderClass.set_result(geocode_result_no_zip)
    MockApiClientClass.set_data(@mock_weather_data)

    service = ForecastRetrievalService.new(
      "Some Address",
      geocoder: MockGeocoderClass,
      api_client: MockApiClientClass
    )

    forecast = service.call

    # Should still work, just won't cache
    assert_not forecast.cached?
    assert_nil forecast.zip_code
  end

  test "correctly extracts high and low temperatures from periods" do
    weather_data_with_temps = {
      current: { temperature: 65 },
      extended: [
        { name: "Today", temperature: 75, is_daytime: true },
        { name: "Tonight", temperature: 58, is_daytime: false },
        { name: "Tomorrow", temperature: 80, is_daytime: true },
        { name: "Tomorrow Night", temperature: 60, is_daytime: false }
      ]
    }

    MockGeocoderClass.set_result(@mock_geocode_result)
    MockApiClientClass.set_data(weather_data_with_temps)

    service = ForecastRetrievalService.new(
      @address,
      geocoder: MockGeocoderClass,
      api_client: MockApiClientClass
    )

    forecast = service.call

    assert_equal 80, forecast.high_temperature # Max of daytime temps
    assert_equal 58, forecast.low_temperature  # Min of nighttime temps
  end
end
