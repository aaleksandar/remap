class ProfilesController < ApplicationController
  before_action :set_user

  def show
    @lists = @user.lists.visible.includes(:places).order(:name)
    @total_public_places = @lists.sum(&:places_count)
    @mapbox_token = Rails.application.credentials.dig(:mapbox, :access_token)

    # Check if a specific list is focused (from /:username/:list_slug route)
    @focused_list = @user.lists.visible.find_by(slug: params[:list_slug]) if params[:list_slug]

    @lists_json = @lists.map do |list|
      {
        id: list.id,
        name: list.name,
        slug: list.slug,
        icon: list.effective_icon,
        color: list.color_hex,
        places: list.places.select(&:coordinates?).map do |place|
          {
            id: place.id,
            title: place.title,
            address: place.address,
            latitude: place.latitude,
            longitude: place.longitude,
            google_maps_link: place.google_maps_link
          }
        end
      }
    end
  end

  # Render the same map view with focused list
  def list
    @focused_list = @user.lists.visible.find_by!(slug: params[:list_slug])
    show
    render :show
  end

  private

  def set_user
    @user = User.find_by!(username: params[:username])
  end
end
