class CreateImports < ActiveRecord::Migration[8.1]
  def change
    create_table :imports do |t|
      t.references :user, null: false, foreign_key: true
      t.string :status, default: "pending", null: false
      t.integer :total_files, default: 0, null: false
      t.integer :processed_files, default: 0, null: false
      t.integer :total_places, default: 0, null: false
      t.integer :imported_places, default: 0, null: false
      t.text :error_messages

      t.timestamps
    end

    add_index :imports, :status
  end
end
