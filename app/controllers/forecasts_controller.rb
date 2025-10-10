# frozen_string_literal: true

# Handles weather forecast requests - just passes user input
# to the service layer and handles errors.
class ForecastsController < ApplicationController
  def index
    # Initial page load - show search form
  end

  def show
    address = params[:address]

    if address.blank?
      flash.now[:alert] = "Please enter a location to search"
      render :index, status: :unprocessable_entity
      return
    end

    @forecast = ForecastRetrievalService.new(address).call
  rescue AddressGeocoder::GeocodingError => e
    Rails.logger.warn("Geocoding failed for '#{address}': #{e.message}")
    flash.now[:alert] = "Couldn't find '#{address}'. Try: city and state (e.g., Turlock, CA), zip code (95382), or well-known location."
    render :index, status: :unprocessable_entity
  rescue WeatherApiClient::ServiceUnavailableError => e
    Rails.logger.error("Weather API unavailable: #{e.message}")
    flash.now[:alert] = "Weather service is temporarily unavailable. Please try again in a few moments."
    render :index, status: :service_unavailable
  rescue StandardError => e
    Rails.logger.error("Unexpected error in forecast retrieval: #{e.message}\n#{e.backtrace.first(5).join("\n")}")
    flash.now[:alert] = "Something went wrong. Please try a different location or try again later."
    render :index, status: :internal_server_error
  end
end
