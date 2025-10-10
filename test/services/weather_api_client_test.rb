# frozen_string_literal: true

require "test_helper"

class WeatherApiClientTest < ActiveSupport::TestCase
  def setup
    super
    @client = WeatherApiClient.new
    @latitude = 37.7749
    @longitude = -122.4194
  end

  test "successfully fetches forecast for valid coordinates" do
    grid_response = {
      "properties" => {
        "forecast" => "https://api.weather.gov/gridpoints/MTR/12,34/forecast"
      }
    }.to_json

    forecast_response = {
      "properties" => {
        "periods" => [
          {
            "name" => "Today",
            "temperature" => 65,
            "temperatureUnit" => "F",
            "isDaytime" => true,
            "shortForecast" => "Sunny",
            "detailedForecast" => "Sunny with clear skies"
          },
          {
            "name" => "Tonight",
            "temperature" => 55,
            "temperatureUnit" => "F",
            "isDaytime" => false,
            "shortForecast" => "Clear",
            "detailedForecast" => "Clear skies overnight"
          }
        ]
      }
    }.to_json

    stub_request(:get, "https://api.weather.gov/points/37.7749,-122.4194")
      .to_return(status: 200, body: grid_response, headers: { "Content-Type" => "application/json" })

    stub_request(:get, "https://api.weather.gov/gridpoints/MTR/12,34/forecast")
      .to_return(status: 200, body: forecast_response, headers: { "Content-Type" => "application/json" })

    result = @client.fetch_forecast(latitude: @latitude, longitude: @longitude)

    assert_equal 65, result[:current][:temperature]
    assert_equal "Sunny", result[:current][:short_forecast]
    assert_equal 2, result[:extended].length
    assert_equal "Today", result[:extended].first[:name]
  end

  test "raises error when grid point request fails" do
    stub_request(:get, "https://api.weather.gov/points/37.7749,-122.4194")
      .to_return(status: 500)

    assert_raises(WeatherApiClient::ServiceUnavailableError) do
      @client.fetch_forecast(latitude: @latitude, longitude: @longitude)
    end
  end

  test "raises error when forecast URL is missing" do
    grid_response = {
      "properties" => {}
    }.to_json

    stub_request(:get, "https://api.weather.gov/points/37.7749,-122.4194")
      .to_return(status: 200, body: grid_response)

    assert_raises(WeatherApiClient::ApiError) do
      @client.fetch_forecast(latitude: @latitude, longitude: @longitude)
    end
  end

  test "formats coordinates with 4 decimal precision" do
    grid_response = {
      "properties" => {
        "forecast" => "https://api.weather.gov/gridpoints/MTR/12,34/forecast"
      }
    }.to_json

    forecast_response = {
      "properties" => {
        "periods" => []
      }
    }.to_json

    stub_request(:get, "https://api.weather.gov/points/37.7749,-122.4194")
      .to_return(status: 200, body: grid_response)

    stub_request(:get, "https://api.weather.gov/gridpoints/MTR/12,34/forecast")
      .to_return(status: 200, body: forecast_response)

    @client.fetch_forecast(latitude: 37.77491234, longitude: -122.41941234)

    assert_requested :get, "https://api.weather.gov/points/37.7749,-122.4194"
  end

  test "extracts extended forecast with correct structure" do
    forecast_response = {
      "properties" => {
        "periods" => [
          {
            "name" => "Today",
            "temperature" => 70,
            "temperatureUnit" => "F",
            "isDaytime" => true,
            "shortForecast" => "Partly Cloudy",
            "detailedForecast" => "Partly cloudy with light winds"
          }
        ]
      }
    }.to_json

    grid_response = {
      "properties" => {
        "forecast" => "https://api.weather.gov/gridpoints/MTR/12,34/forecast"
      }
    }.to_json

    stub_request(:get, "https://api.weather.gov/points/37.7749,-122.4194")
      .to_return(status: 200, body: grid_response)

    stub_request(:get, "https://api.weather.gov/gridpoints/MTR/12,34/forecast")
      .to_return(status: 200, body: forecast_response)

    result = @client.fetch_forecast(latitude: @latitude, longitude: @longitude)

    period = result[:extended].first
    assert_equal "Today", period[:name]
    assert_equal 70, period[:temperature]
    assert_equal "F", period[:temperature_unit]
    assert_equal true, period[:is_daytime]
    assert_equal "Partly Cloudy", period[:short_forecast]
    assert_equal "Partly cloudy with light winds", period[:detailed_forecast]
  end

  test "limits extended forecast to 14 periods" do
    periods = (1..20).map do |i|
      {
        "name" => "Period #{i}",
        "temperature" => 60 + i,
        "temperatureUnit" => "F",
        "isDaytime" => i.odd?,
        "shortForecast" => "Forecast #{i}",
        "detailedForecast" => "Detailed forecast #{i}"
      }
    end

    forecast_response = {
      "properties" => {
        "periods" => periods
      }
    }.to_json

    grid_response = {
      "properties" => {
        "forecast" => "https://api.weather.gov/gridpoints/MTR/12,34/forecast"
      }
    }.to_json

    stub_request(:get, "https://api.weather.gov/points/37.7749,-122.4194")
      .to_return(status: 200, body: grid_response)

    stub_request(:get, "https://api.weather.gov/gridpoints/MTR/12,34/forecast")
      .to_return(status: 200, body: forecast_response)

    result = @client.fetch_forecast(latitude: @latitude, longitude: @longitude)

    assert_equal 14, result[:extended].length
  end
end
