require "test_helper"

class ImportsControllerTest < ActionDispatch::IntegrationTest
  setup do
    @user = users(:one)
    sign_in(@user)
  end

  # === Authentication Tests ===

  test "redirects to root when not logged in" do
    sign_out

    get new_import_path
    assert_redirected_to root_path
  end

  # === New Action ===

  test "shows new import form when logged in" do
    get new_import_path
    assert_response :success
    assert_select "h1", /Import/i
  end

  # === Create Action ===

  test "creates import and processes CSV file synchronously" do
    file = fixture_file_upload("valid_places.csv", "text/csv")

    assert_difference "Import.count", 1 do
      assert_difference "Place.count", 3 do
        post imports_path, params: { files: [file] }
      end
    end

    assert_redirected_to dashboard_path

    import = Import.last
    assert_equal "completed", import.status
    assert_equal 3, import.imported_places
  end

  test "creates import with multiple files" do
    file1 = fixture_file_upload("valid_places.csv", "text/csv")
    file2 = fixture_file_upload("empty_places.csv", "text/csv")

    assert_difference "Import.count", 1 do
      post imports_path, params: { files: [file1, file2] }
    end

    import = Import.last
    assert_equal "completed", import.status
  end

  test "redirects with error when no files selected" do
    post imports_path, params: { files: [] }

    assert_redirected_to new_import_path
    assert_equal "Please select files to import.", flash[:alert]
  end

  test "redirects with error when files param is blank" do
    post imports_path, params: { files: [""] }

    assert_redirected_to new_import_path
    assert_equal "Please select files to import.", flash[:alert]
  end

  test "shows success notice after creating import" do
    file = fixture_file_upload("valid_places.csv", "text/csv")

    post imports_path, params: { files: [file] }
    assert_redirected_to dashboard_path

    follow_redirect!
    assert_match /Successfully imported/i, flash[:notice]
  end

  # === Show Action ===

  test "shows completed import status" do
    import = imports(:completed_import)

    get import_path(import)
    assert_response :success
    assert_select "h2", /Complete/i
  end

  test "shows failed import status with error message" do
    import = imports(:failed_import)
    import.update!(user: @user)

    get import_path(import)
    assert_response :success
    assert_select "h2", /Failed/i
  end

  test "shows import statistics" do
    import = imports(:completed_import)

    get import_path(import)
    assert_response :success

    assert_select ".grid" do
      assert_select "p", /#{import.imported_places}/
      assert_select "p", /#{import.total_places}/
    end
  end

  test "cannot view another user's import" do
    other_user_import = imports(:failed_import)

    get import_path(other_user_import)
    assert_response :not_found
  end

  test "shows View Lists button for completed import" do
    import = imports(:completed_import)

    get import_path(import)
    assert_response :success
    assert_select "a[href='#{lists_path}']", /View Lists/i
  end

  test "shows Import More button for completed import" do
    import = imports(:completed_import)

    get import_path(import)
    assert_response :success
    assert_select "a[href='#{new_import_path}']", /Import More/i
  end
end
