class ProfilesController < ApplicationController
  before_action :set_user

  def show
    @lists = @user.lists.visible.includes(:places).order(:name)
    @total_public_places = @lists.sum(&:places_count)
    @mapbox_token = Rails.application.credentials.dig(:mapbox, :access_token)

    @lists_json = @lists.map do |list|
      {
        id: list.id,
        name: list.name,
        slug: list.slug,
        icon: list.effective_icon,
        color: list.color_hex,
        places: list.places.map do |place|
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

  def list
    @list = @user.lists.visible.find_by!(slug: params[:list_slug])
    @places = @list.places.order(:title)
  end

  private

  def set_user
    @user = User.find_by!(username: params[:username])
  end
end
