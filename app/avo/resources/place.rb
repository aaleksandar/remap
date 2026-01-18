class Avo::Resources::Place < Avo::BaseResource
  self.title = :title
  self.includes = [:list]
  self.search = {
    query: -> { query.ransack(title_cont: params[:q], address_cont: params[:q], m: "or").result(distinct: false) }
  }

  def fields
    field :id, as: :id
    field :title, as: :text, link_to_record: true
    field :list, as: :belongs_to
    field :address, as: :text
    field :latitude, as: :number, format: "%.6f"
    field :longitude, as: :number, format: "%.6f"

    with_options hide_on: :index do
      field :note, as: :textarea
      field :google_maps_url, as: :text, as_html: true, format_using: -> {
        value.present? ? "<a href='#{value}' target='_blank' class='text-blue-600 hover:underline'>Open in Google Maps</a>".html_safe : nil
      }
      field :google_place_id, as: :text
      field :city, as: :text
      field :country, as: :text
      field :created_at, as: :date_time
      field :updated_at, as: :date_time
    end
  end
end
