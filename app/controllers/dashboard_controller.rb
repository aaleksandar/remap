class DashboardController < ApplicationController
  before_action :authenticate_user!

  def show
    @lists = current_user.lists.includes(:places).order(updated_at: :desc)
    @recent_import = current_user.imports.recent.first
    @total_places = current_user.places.count
  end
end
