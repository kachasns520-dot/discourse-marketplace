# frozen_string_literal: true

module Marketplace
  # Shared controller guard for endpoints that create rows.
  #
  # Limits are per user and are checked before the service runs, so a scripted
  # client cannot create listings, offers, or transactions faster than a human
  # could. Staff are limited too: a compromised staff account should not be
  # able to mass-create rows either.
  module RateLimited
    extend ActiveSupport::Concern

    private

    # checks: array of [max, period] pairs; the key includes the period so two
    # windows (hour + day) do not share a counter.
    def enforce_marketplace_rate_limit(type, checks)
      checks.each do |max, period|
        RateLimiter.new(
          current_user,
          "marketplace_#{type}_#{period.to_i}",
          max,
          period,
        ).performed!
      end
    rescue RateLimiter::LimitExceeded => e
      response.headers["Retry-After"] = e.available_in.to_s
      render(
        json:
          failed_json.merge(
            error_type: "rate_limited",
            errors: [I18n.t("marketplace.errors.rate_limited", retry_after: e.available_in)],
          ),
        status: :too_many_requests,
      )
    end
  end
end
