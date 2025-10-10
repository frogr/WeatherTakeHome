# Geocoder configuration
Geocoder.configure(
  # Use OpenStreetMap Nominatim (free, no API key required)
  lookup: :nominatim,

  # Timeout for geocoding requests
  timeout: 5,

  # Language for results
  language: :en,

  # Use HTTPS
  use_https: true,

  # User agent (required by Nominatim)
  http_headers: {
    "User-Agent" => "WeatherTakeHomeApp/1.0"
  },

  # Cache results to avoid repeated requests
  cache: Rails.cache,
  cache_prefix: "geocoder:",

  # Units
  units: :mi
)
