class DashboardController < ApplicationController
  before_action :authenticate_user!

  def show
    @lists = current_user.lists.includes(:places).order(updated_at: :desc)
    @active_imports = current_user.imports.active.recent
    @total_places = current_user.places.count
  end

  # Turbo Frame endpoint for active imports polling
  def active_imports
    @active_imports = current_user.imports.active.recent
    render partial: "imports/active_imports"
  end
end
