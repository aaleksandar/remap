class CreatePlaces < ActiveRecord::Migration[8.1]
  def change
    create_table :places do |t|
      t.references :list, null: false, foreign_key: true
      t.string :title, null: false
      t.text :note
      t.string :google_maps_url
      t.string :google_place_id
      t.decimal :latitude, precision: 10, scale: 7
      t.decimal :longitude, precision: 10, scale: 7
      t.string :address
      t.string :country
      t.string :city

      t.timestamps
    end

    add_index :places, :google_place_id
    add_index :places, [:latitude, :longitude]
  end
end
