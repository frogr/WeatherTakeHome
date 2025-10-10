# frozen_string_literal: true

# HTTP client for the National Weather Service API.
#
# NWS uses a two-step process:
#   1. Convert lat/lng to a grid point
#   2. Fetch forecast from that grid point's endpoint
class WeatherApiClient
  BASE_URL = "https://api.weather.gov"
  USER_AGENT = "WeatherTakeHome (contact@example.com)"

  class ApiError < StandardError; end
  class ServiceUnavailableError < ApiError; end

  def initialize
    @connection = build_connection
  end

  def fetch_forecast(latitude:, longitude:)
    grid_data = fetch_grid_point(latitude, longitude)
    forecast_url = grid_data.dig("properties", "forecast")

    raise ApiError, "No forecast URL available" unless forecast_url

    forecast_response = get(forecast_url)
    parse_forecast(forecast_response)
  rescue Faraday::Error => e
    Rails.logger.error("Weather API request failed: #{e.message}")
    raise ServiceUnavailableError, "Weather service temporarily unavailable"
  end

  private

  def build_connection
    Faraday.new(url: BASE_URL) do |conn|
      conn.request :retry, max: 2, interval: 0.5, backoff_factor: 2
      conn.response :raise_error
      conn.adapter Faraday.default_adapter
    end
  end

  def fetch_grid_point(latitude, longitude)
    # NWS requires lat/lng with 4 decimal precision
    lat = format("%.4f", latitude)
    lng = format("%.4f", longitude)

    response = get("/points/#{lat},#{lng}")
    JSON.parse(response.body)
  end

  def get(path)
    @connection.get(path) do |req|
      req.headers["User-Agent"] = USER_AGENT
      req.headers["Accept"] = "application/geo+json"
    end
  end

  def parse_forecast(response)
    data = JSON.parse(response.body)
    periods = data.dig("properties", "periods") || []

    {
      current: extract_current_period(periods),
      extended: extract_extended_forecast(periods)
    }
  end

  def extract_current_period(periods)
    current = periods.first
    return {} unless current

    {
      temperature: current["temperature"],
      short_forecast: current["shortForecast"],
      detailed_forecast: current["detailedForecast"]
    }
  end

  # Take the next 14 periods (7 days worth of day/night pairs)
  def extract_extended_forecast(periods)
    periods.take(14).map do |period|
      {
        name: period["name"],
        temperature: period["temperature"],
        temperature_unit: period["temperatureUnit"],
        is_daytime: period["isDaytime"],
        short_forecast: period["shortForecast"],
        detailed_forecast: period["detailedForecast"]
      }
    end
  end
end
