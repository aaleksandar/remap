class Avo::Resources::List < Avo::BaseResource
  self.title = :name
  self.includes = [:user]
  self.search = {
    query: -> { query.ransack(name_cont: params[:q], m: "or").result(distinct: false) }
  }

  def fields
    field :id, as: :id
    field :name, as: :text, link_to_record: true
    field :user, as: :belongs_to
    field :public, as: :boolean
    field :places_count, as: :number, name: "Places"
    field :icon, as: :text
    field :color, as: :text

    with_options hide_on: :index do
      field :slug, as: :text, readonly: true
      field :source_type, as: :select, options: { starred: "Starred", want_to_go: "Want to Go", favorite: "Favorite", labeled: "Labeled", custom: "Custom" }
      field :description, as: :textarea
      field :places, as: :has_many
      field :created_at, as: :date_time
      field :updated_at, as: :date_time
    end
  end
end
