class AddIconAndColorToLists < ActiveRecord::Migration[8.1]
  def change
    add_column :lists, :icon, :string
    add_column :lists, :color, :string
  end
end
