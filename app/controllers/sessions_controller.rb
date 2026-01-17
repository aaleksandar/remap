class SessionsController < ApplicationController
  def new
    redirect_to dashboard_path if current_user
  end

  def create
    auth = request.env["omniauth.auth"]
    user = User.from_omniauth(auth)

    session[:user_id] = user.id
    redirect_to dashboard_path, notice: "Welcome, #{user.name || user.username}!"
  rescue StandardError => e
    Rails.logger.error "OAuth Error: #{e.message}"
    redirect_to root_path, alert: "Could not sign you in. Please try again."
  end

  def destroy
    session[:user_id] = nil
    redirect_to root_path, notice: "Signed out successfully."
  end

  def failure
    redirect_to root_path, alert: "Authentication failed: #{params[:message].to_s.humanize}"
  end
end
