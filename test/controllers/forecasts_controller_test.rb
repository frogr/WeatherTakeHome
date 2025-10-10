# frozen_string_literal: true

require "test_helper"

class ForecastsControllerTest < ActionDispatch::IntegrationTest
  test "index renders search form" do
    get root_path

    assert_response :success
    assert_select "form[action=?]", forecast_path
    assert_select "input[name=?]", "address"
  end

  test "show displays forecast for valid address" do
    forecast_data = ForecastData.new(
      location: "Mountain View, CA",
      zip_code: "94043",
      current_temperature: 65,
      high_temperature: 72,
      low_temperature: 55,
      extended_forecast: [
        {
          name: "Today",
          temperature: 72,
          temperature_unit: "F",
          is_daytime: true,
          short_forecast: "Sunny",
          detailed_forecast: "Sunny skies"
        }
      ],
      from_cache: false
    )

    service_mock = Minitest::Mock.new
    service_mock.expect :call, forecast_data

    ForecastRetrievalService.stub :new, ->(_address) { service_mock } do
      get forecast_path, params: { address: "1600 Amphitheatre Parkway, Mountain View, CA" }

      assert_response :success
      assert_select "h1", "Mountain View, CA"
      assert_match /65./, response.body  # Temperature display
      assert_match /72./, response.body
      assert_match /55./, response.body
    end

    service_mock.verify
  end

  test "show displays cache indicator when forecast is cached" do
    cached_forecast = ForecastData.new(
      location: "San Francisco, CA",
      zip_code: "94102",
      current_temperature: 60,
      high_temperature: 65,
      low_temperature: 50,
      extended_forecast: [],
      from_cache: true
    )

    service_mock = Minitest::Mock.new
    service_mock.expect :call, cached_forecast

    ForecastRetrievalService.stub :new, ->(_address) { service_mock } do
      get forecast_path, params: { address: "San Francisco, CA" }

      assert_response :success
      assert_match "Cached", response.body
    end

    service_mock.verify
  end

  test "show displays fresh data indicator when not cached" do
    fresh_forecast = ForecastData.new(
      location: "New York, NY",
      zip_code: "10001",
      current_temperature: 70,
      high_temperature: 75,
      low_temperature: 65,
      extended_forecast: [],
      from_cache: false
    )

    service_mock = Minitest::Mock.new
    service_mock.expect :call, fresh_forecast

    ForecastRetrievalService.stub :new, ->(_address) { service_mock } do
      get forecast_path, params: { address: "New York, NY" }

      assert_response :success
      assert_match "Fresh Data", response.body
    end

    service_mock.verify
  end

  test "show handles blank address" do
    get forecast_path, params: { address: "" }

    assert_response :unprocessable_entity
    assert_match "Please enter a location", response.body
  end

  test "show handles geocoding errors" do
    service_stub = Object.new
    def service_stub.call
      raise AddressGeocoder::GeocodingError.new("Invalid location")
    end

    ForecastRetrievalService.stub :new, ->(_address) { service_stub } do
      get forecast_path, params: { address: "invalid" }

      assert_response :unprocessable_entity
      assert_match /find/, response.body  # Error message contains "find"
    end
  end

  test "show handles weather service errors" do
    service_stub = Object.new
    def service_stub.call
      raise WeatherApiClient::ServiceUnavailableError.new("Service down")
    end

    ForecastRetrievalService.stub :new, ->(_address) { service_stub } do
      get forecast_path, params: { address: "valid address" }

      assert_response :service_unavailable
      assert_match "Weather service is temporarily unavailable", response.body
    end
  end

  test "show handles unexpected errors" do
    service_stub = Object.new
    def service_stub.call
      raise StandardError.new("Unexpected")
    end

    ForecastRetrievalService.stub :new, ->(_address) { service_stub } do
      get forecast_path, params: { address: "valid address" }

      assert_response :internal_server_error
      assert_match "Something went wrong", response.body
    end
  end

  test "extended forecast is displayed" do
    forecast_with_extended = ForecastData.new(
      location: "Seattle, WA",
      zip_code: "98101",
      current_temperature: 55,
      high_temperature: 60,
      low_temperature: 48,
      extended_forecast: [
        {
          name: "Today",
          temperature: 60,
          temperature_unit: "F",
          is_daytime: true,
          short_forecast: "Cloudy",
          detailed_forecast: "Cloudy with chance of rain"
        },
        {
          name: "Tonight",
          temperature: 48,
          temperature_unit: "F",
          is_daytime: false,
          short_forecast: "Rain",
          detailed_forecast: "Rain overnight"
        }
      ],
      from_cache: false
    )

    service_mock = Minitest::Mock.new
    service_mock.expect :call, forecast_with_extended

    ForecastRetrievalService.stub :new, ->(_address) { service_mock } do
      get forecast_path, params: { address: "Seattle, WA" }

      assert_response :success
      assert_match "Today", response.body
      assert_match "Tonight", response.body
      assert_match "Cloudy", response.body
      assert_match "Rain", response.body
    end

    service_mock.verify
  end
end
