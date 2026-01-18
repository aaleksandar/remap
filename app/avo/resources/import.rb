class Avo::Resources::Import < Avo::BaseResource
  self.title = :id
  self.includes = [:user]

  def fields
    field :id, as: :id
    field :user, as: :belongs_to
    field :status, as: :badge, options: {
      success: ["completed"],
      warning: ["processing", "queued"],
      danger: ["failed"]
    }
    field :imported_places, as: :number, name: "Imported"
    field :total_places, as: :number, name: "Total"
    field :created_at, as: :date_time

    with_options hide_on: :index do
      field :total_files, as: :number
      field :processed_files, as: :number
      field :total_rows, as: :number
      field :processed_rows, as: :number
      field :current_file, as: :text
      field :error_messages, as: :textarea, readonly: true
      field :updated_at, as: :date_time
    end
  end
end
