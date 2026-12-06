class ApplicationController < ActionController::API
  before_action :authenticate!

  # A body that is not valid JSON.
  rescue_from ActionDispatch::Http::Parameters::ParseError do
    render_error(:bad_request, "request body must be valid JSON")
  end

  private

  # Expects the header:  Authorization: Bearer <API_TOKEN>
  def authenticate!
    expected = ENV["API_TOKEN"].to_s
    given = request.authorization.to_s[/\ABearer (.+)\z/, 1].to_s

    # secure_compare takes the same time whether or not the strings match,
    # so an attacker cannot guess the token one character at a time.
    return if expected.present? && ActiveSupport::SecurityUtils.secure_compare(given, expected)

    response.headers["WWW-Authenticate"] = 'Bearer realm="simple-drive"'
    render_error(:unauthorized, "missing or invalid Bearer token")
  end

  def render_error(status, message)
    render json: { error: message }, status: status
  end
end
