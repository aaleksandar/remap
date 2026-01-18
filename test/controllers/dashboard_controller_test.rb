require "test_helper"

class DashboardControllerTest < ActionDispatch::IntegrationTest
  setup do
    @user = users(:one)
    sign_in(@user)
  end

  test "redirects to root when not logged in" do
    sign_out
    get dashboard_path
    assert_redirected_to root_path
  end

  test "shows dashboard when logged in" do
    get dashboard_path
    assert_response :success
    assert_select "h1", /Welcome back/
  end

  test "shows active imports on dashboard" do
    import = imports(:pending_import)
    get dashboard_path
    assert_response :success
    assert_select "#dashboard_import_#{import.id}"
  end

  test "does not show stale pending imports on dashboard" do
    # Create a stale import (older than 1 hour, still pending)
    stale_import = Import.create!(
      user: @user,
      status: "pending",
      total_files: 1,
      processed_files: 0,
      created_at: 2.hours.ago,
      updated_at: 2.hours.ago
    )

    get dashboard_path
    assert_response :success
    assert_select "#dashboard_import_#{stale_import.id}", count: 0
  end

  test "does not show stale processing imports on dashboard" do
    # Create a stale import (older than 1 hour, still processing)
    stale_import = Import.create!(
      user: @user,
      status: "processing",
      total_files: 1,
      processed_files: 0,
      created_at: 2.hours.ago,
      updated_at: 2.hours.ago
    )

    get dashboard_path
    assert_response :success
    assert_select "#dashboard_import_#{stale_import.id}", count: 0
  end

  test "shows recent pending imports on dashboard" do
    # Create a fresh import (just created)
    fresh_import = Import.create!(
      user: @user,
      status: "pending",
      total_files: 1,
      processed_files: 0
    )

    get dashboard_path
    assert_response :success
    assert_select "#dashboard_import_#{fresh_import.id}"
  end

  test "shows lists on dashboard" do
    get dashboard_path
    assert_response :success
    assert_select ".grid" # Lists grid
  end

  test "shows total places count" do
    get dashboard_path
    assert_response :success
    # Check that stats are displayed
    assert_select "p", /places across.*lists/
  end
end
