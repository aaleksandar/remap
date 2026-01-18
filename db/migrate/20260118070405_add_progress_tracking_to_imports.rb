class AddProgressTrackingToImports < ActiveRecord::Migration[8.1]
  def change
    add_column :imports, :total_rows, :integer, default: 0, null: false
    add_column :imports, :processed_rows, :integer, default: 0, null: false
    add_column :imports, :current_file, :string
  end
end
