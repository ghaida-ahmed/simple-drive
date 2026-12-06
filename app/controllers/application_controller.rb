class ApplicationController < ActionController::API
  before_action :authenticate!

  rescue_from ActionDispatch::Http::Parameters::ParseError do
    render_error(:bad_request, "request body must be valid JSON")
  end

  private

  # Requires "Authorization: Bearer <API_TOKEN>".
  def authenticate!
    expected = ENV["API_TOKEN"].to_s
    given = request.authorization.to_s[/\ABearer (.+)\z/, 1].to_s

    # Constant-time comparison to avoid timing attacks.
    return if expected.present? && ActiveSupport::SecurityUtils.secure_compare(given, expected)

    response.headers["WWW-Authenticate"] = 'Bearer realm="simple-drive"'
    render_error(:unauthorized, "missing or invalid Bearer token")
  end

  def render_error(status, message)
    render json: { error: message }, status: status
  end
end
