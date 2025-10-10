# frozen_string_literal: true

# Retrieves weather forecasts for an address with zip-based caching.
#
# Why cache by zip instead of address? NWS returns the same forecast for all
# addresses in a zip code, so this maximizes cache hits without losing accuracy.
class ForecastRetrievalService
  CACHE_TTL = 30.minutes
  CACHE_KEY_PREFIX = "weather_forecast"

  def initialize(address, geocoder: AddressGeocoder, api_client: WeatherApiClient)
    @address = address
    @geocoder_class = geocoder
    @api_client_class = api_client
  end

  def call
    geocode_result = geocode_address
    zip_code = geocode_result.zip_code

    cached_forecast = fetch_from_cache(zip_code)
    return cached_forecast if cached_forecast

    fetch_and_cache_forecast(geocode_result)
  end

  private

  def geocode_address
    @geocoder_class.new(@address).call
  end

  def fetch_from_cache(zip_code)
    return nil unless zip_code

    cached_data = Rails.cache.read(cache_key(zip_code))
    return nil unless cached_data

    ForecastData.new(cached_data.merge(from_cache: true))
  end

  def fetch_and_cache_forecast(geocode_result)
    api_client = @api_client_class.new
    weather_data = api_client.fetch_forecast(
      latitude: geocode_result.latitude,
      longitude: geocode_result.longitude
    )

    forecast = build_forecast_data(weather_data, geocode_result)
    cache_forecast(geocode_result.zip_code, forecast) if geocode_result.zip_code
    forecast
  end

  def build_forecast_data(weather_data, geocode_result)
    current = weather_data[:current]
    extended = weather_data[:extended]
    temps = extract_high_low_temps(extended)

    ForecastData.new(
      location: geocode_result.formatted_address,
      zip_code: geocode_result.zip_code,
      current_temperature: current[:temperature],
      high_temperature: temps[:high],
      low_temperature: temps[:low],
      extended_forecast: extended,
      fetched_at: Time.current,
      from_cache: false
    )
  end

  # NWS returns alternating day/night periods - pull out highs and lows
  def extract_high_low_temps(periods)
    return { high: nil, low: nil } if periods.blank?

    day_temps = periods.select { |p| p[:is_daytime] }.map { |p| p[:temperature] }.compact
    night_temps = periods.reject { |p| p[:is_daytime] }.map { |p| p[:temperature] }.compact

    {
      high: day_temps.max,
      low: night_temps.min
    }
  end

  def cache_forecast(zip_code, forecast)
    Rails.cache.write(
      cache_key(zip_code),
      forecast.to_h,
      expires_in: CACHE_TTL
    )
  end

  def cache_key(zip_code)
    "#{CACHE_KEY_PREFIX}:#{zip_code}"
  end
end
