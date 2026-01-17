# This file is auto-generated from the current state of the database. Instead
# of editing this file, please use the migrations feature of Active Record to
# incrementally modify your database, and then regenerate this schema definition.
#
# This file is the source Rails uses to define your schema when running `bin/rails
# db:schema:load`. When creating a new database, `bin/rails db:schema:load` tends to
# be faster and is potentially less error prone than running all of your
# migrations from scratch. Old migrations may fail to apply correctly if those
# migrations use external dependencies or application code.
#
# It's strongly recommended that you check this file into your version control system.

ActiveRecord::Schema[8.1].define(version: 2026_01_17_221847) do
  create_table "imports", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.text "error_messages"
    t.integer "imported_places", default: 0, null: false
    t.integer "processed_files", default: 0, null: false
    t.string "status", default: "pending", null: false
    t.integer "total_files", default: 0, null: false
    t.integer "total_places", default: 0, null: false
    t.datetime "updated_at", null: false
    t.integer "user_id", null: false
    t.index ["status"], name: "index_imports_on_status"
    t.index ["user_id"], name: "index_imports_on_user_id"
  end

  create_table "lists", force: :cascade do |t|
    t.string "color"
    t.datetime "created_at", null: false
    t.text "description"
    t.string "icon"
    t.string "name", null: false
    t.integer "places_count", default: 0, null: false
    t.boolean "public", default: false, null: false
    t.string "slug", null: false
    t.string "source_type"
    t.datetime "updated_at", null: false
    t.integer "user_id", null: false
    t.index ["public"], name: "index_lists_on_public"
    t.index ["user_id", "slug"], name: "index_lists_on_user_id_and_slug", unique: true
    t.index ["user_id"], name: "index_lists_on_user_id"
  end

  create_table "places", force: :cascade do |t|
    t.string "address"
    t.string "city"
    t.string "country"
    t.datetime "created_at", null: false
    t.string "google_maps_url"
    t.string "google_place_id"
    t.decimal "latitude", precision: 10, scale: 7
    t.integer "list_id", null: false
    t.decimal "longitude", precision: 10, scale: 7
    t.text "note"
    t.string "title", null: false
    t.datetime "updated_at", null: false
    t.index ["google_place_id"], name: "index_places_on_google_place_id"
    t.index ["latitude", "longitude"], name: "index_places_on_latitude_and_longitude"
    t.index ["list_id"], name: "index_places_on_list_id"
  end

  create_table "users", force: :cascade do |t|
    t.string "avatar_url"
    t.datetime "created_at", null: false
    t.string "email", null: false
    t.string "google_refresh_token"
    t.string "google_token"
    t.string "name"
    t.string "provider", default: "google", null: false
    t.string "uid", null: false
    t.datetime "updated_at", null: false
    t.string "username", null: false
    t.index ["email"], name: "index_users_on_email", unique: true
    t.index ["provider", "uid"], name: "index_users_on_provider_and_uid", unique: true
    t.index ["username"], name: "index_users_on_username", unique: true
  end

  add_foreign_key "imports", "users"
  add_foreign_key "lists", "users"
  add_foreign_key "places", "lists"
end
