# frozen_string_literal: true

# Immutable value object for weather forecast data.
# Just a simple data container - no business logic here.
class ForecastData
  attr_reader :location, :zip_code, :current_temperature, :high_temperature,
              :low_temperature, :extended_forecast, :fetched_at, :from_cache

  def initialize(attributes = {})
    @location = attributes[:location]
    @zip_code = attributes[:zip_code]
    @current_temperature = attributes[:current_temperature]
    @high_temperature = attributes[:high_temperature]
    @low_temperature = attributes[:low_temperature]
    @extended_forecast = attributes[:extended_forecast] || []
    @fetched_at = attributes[:fetched_at] || Time.current
    @from_cache = attributes[:from_cache] || false
  end

  def cached?
    from_cache
  end

  def to_h
    {
      location: location,
      zip_code: zip_code,
      current_temperature: current_temperature,
      high_temperature: high_temperature,
      low_temperature: low_temperature,
      extended_forecast: extended_forecast,
      fetched_at: fetched_at,
      from_cache: from_cache
    }
  end
end
