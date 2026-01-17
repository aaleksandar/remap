class CreateLists < ActiveRecord::Migration[8.1]
  def change
    create_table :lists do |t|
      t.references :user, null: false, foreign_key: true
      t.string :name, null: false
      t.string :slug, null: false
      t.string :source_type
      t.text :description
      t.boolean :public, default: false, null: false
      t.integer :places_count, default: 0, null: false

      t.timestamps
    end

    add_index :lists, [:user_id, :slug], unique: true
    add_index :lists, :public
  end
end
