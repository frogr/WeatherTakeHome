# frozen_string_literal: true

require "test_helper"

class ForecastDataTest < ActiveSupport::TestCase
  test "initializes with all attributes" do
    forecast = ForecastData.new(
      location: "San Francisco, CA",
      zip_code: "94102",
      current_temperature: 65,
      high_temperature: 72,
      low_temperature: 58,
      extended_forecast: [ { name: "Tonight", temperature: 60 } ],
      fetched_at: Time.current,
      from_cache: true
    )

    assert_equal "San Francisco, CA", forecast.location
    assert_equal "94102", forecast.zip_code
    assert_equal 65, forecast.current_temperature
    assert_equal 72, forecast.high_temperature
    assert_equal 58, forecast.low_temperature
    assert_equal 1, forecast.extended_forecast.length
    assert forecast.from_cache
  end

  test "defaults from_cache to false" do
    forecast = ForecastData.new

    assert_equal false, forecast.from_cache
  end

  test "cached? returns true when from_cache is true" do
    forecast = ForecastData.new(from_cache: true)

    assert forecast.cached?
  end

  test "cached? returns false when from_cache is false" do
    forecast = ForecastData.new(from_cache: false)

    assert_not forecast.cached?
  end

  test "to_h returns hash representation" do
    fetched_at = Time.current
    forecast = ForecastData.new(
      location: "New York, NY",
      zip_code: "10001",
      current_temperature: 70,
      high_temperature: 75,
      low_temperature: 65,
      extended_forecast: [],
      fetched_at: fetched_at,
      from_cache: false
    )

    hash = forecast.to_h

    assert_equal "New York, NY", hash[:location]
    assert_equal "10001", hash[:zip_code]
    assert_equal 70, hash[:current_temperature]
    assert_equal 75, hash[:high_temperature]
    assert_equal 65, hash[:low_temperature]
    assert_equal [], hash[:extended_forecast]
    assert_equal fetched_at, hash[:fetched_at]
    assert_equal false, hash[:from_cache]
  end
end
