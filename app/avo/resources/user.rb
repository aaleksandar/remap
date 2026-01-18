class Avo::Resources::User < Avo::BaseResource
  self.title = :username
  self.includes = [:lists]
  self.search = {
    query: -> { query.ransack(username_cont: params[:q], email_cont: params[:q], name_cont: params[:q], m: "or").result(distinct: false) }
  }

  def fields
    field :id, as: :id
    field :avatar_url, as: :external_image, name: "Avatar", hide_on: [:index]
    field :username, as: :text, link_to_record: true
    field :name, as: :text
    field :email, as: :text
    field :admin, as: :boolean
    field :provider, as: :badge, options: { info: ["google_oauth2"] }
    field :lists, as: :has_many
    field :imports, as: :has_many

    # Hide sensitive tokens - only show on detail view, read-only
    with_options hide_on: [:index, :edit, :new] do
      field :uid, as: :text, name: "Provider UID"
      field :created_at, as: :date_time
      field :updated_at, as: :date_time
    end
  end
end
