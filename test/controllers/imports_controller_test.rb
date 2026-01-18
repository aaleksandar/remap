require "test_helper"

class ImportsControllerTest < ActionDispatch::IntegrationTest
  setup do
    @user = users(:one)
    sign_in(@user)
  end

  # === Authentication Tests ===

  test "redirects to root when not logged in" do
    sign_out  # Log out first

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

  test "creates import and queues job with valid CSV file" do
    file = fixture_file_upload("valid_places.csv", "text/csv")

    assert_enqueued_with(job: ImportJob) do
      post imports_path, params: { files: [file] }
    end

    import = Import.last
    assert_redirected_to import_path(import)
    follow_redirect!

    assert_equal "pending", import.status
    assert_equal 1, import.total_files
    assert import.files.attached?
  end

  test "creates import with multiple files" do
    file1 = fixture_file_upload("valid_places.csv", "text/csv")
    file2 = fixture_file_upload("empty_places.csv", "text/csv")

    assert_enqueued_with(job: ImportJob) do
      post imports_path, params: { files: [file1, file2] }
    end

    import = Import.last
    assert_equal 2, import.total_files
    assert_equal 2, import.files.count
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

    import = Import.last
    assert_redirected_to import_path(import)

    follow_redirect!
    assert_match /Import started/i, flash[:notice]
  end

  # === Show Action ===

  test "shows pending import status" do
    import = imports(:pending_import)

    get import_path(import)
    assert_response :success
    assert_select "h2", /Queued/i
  end

  test "shows processing import status" do
    import = imports(:processing_import)

    get import_path(import)
    assert_response :success
    assert_select "h2", /Processing/i
  end

  test "shows completed import status" do
    import = imports(:completed_import)

    get import_path(import)
    assert_response :success
    assert_select "h2", /Complete/i
  end

  test "shows failed import status with error message" do
    import = imports(:failed_import)
    import.update!(user: @user)  # Make sure it belongs to current user

    get import_path(import)
    assert_response :success
    assert_select "h2", /Failed/i
  end

  test "shows import statistics" do
    import = imports(:completed_import)

    get import_path(import)
    assert_response :success

    # Check stats are displayed
    assert_select ".grid" do
      assert_select "p", /#{import.processed_files}\/#{import.total_files}/
      assert_select "p", /#{import.imported_places}/
      assert_select "p", /#{import.total_places}/
    end
  end

  test "includes Turbo Stream subscription for pending import" do
    import = imports(:pending_import)

    get import_path(import)
    assert_response :success
    assert_select "turbo-cable-stream-source[channel='Turbo::StreamsChannel']"
  end

  test "includes Turbo Stream subscription for processing import" do
    import = imports(:processing_import)

    get import_path(import)
    assert_response :success
    assert_select "turbo-cable-stream-source[channel='Turbo::StreamsChannel']"
  end

  test "includes Turbo Stream subscription for completed import" do
    import = imports(:completed_import)

    get import_path(import)
    assert_response :success
    # Completed imports still have stream subscription (just won't receive updates)
    assert_select "turbo-cable-stream-source[channel='Turbo::StreamsChannel']"
  end

  test "cannot view another user's import" do
    other_user_import = imports(:failed_import)  # Belongs to user two

    get import_path(other_user_import)
    assert_response :not_found
  end

  # === Progress Display ===

  test "shows progress bar for pending import" do
    import = imports(:pending_import)

    get import_path(import)
    assert_response :success
    assert_select ".bg-accent"  # Progress bar
  end

  test "shows Back to Dashboard button for completed import" do
    import = imports(:completed_import)

    get import_path(import)
    assert_response :success
    assert_select "a[href='#{dashboard_path}']", /Back to Dashboard/i
  end

  test "shows Import More button for completed import" do
    import = imports(:completed_import)

    get import_path(import)
    assert_response :success
    assert_select "a[href='#{new_import_path}']", /Import More/i
  end

  # === File Validation Tests ===

  test "rejects files with invalid extension" do
    # Create a temp file with .exe extension
    file = Rack::Test::UploadedFile.new(
      StringIO.new("malicious content"),
      "application/octet-stream",
      original_filename: "malware.exe"
    )

    post imports_path, params: { files: [file] }

    assert_redirected_to new_import_path
    assert_match /Invalid file type.*Only JSON and CSV/i, flash[:alert]
  end

  test "rejects files exceeding size limit" do
    # Temporarily lower the max size for this test
    original_max = ImportsController::MAX_FILE_SIZE
    ImportsController.send(:remove_const, :MAX_FILE_SIZE)
    ImportsController.const_set(:MAX_FILE_SIZE, 1.byte)

    file = fixture_file_upload("valid_places.csv", "text/csv")

    post imports_path, params: { files: [file] }

    assert_redirected_to new_import_path
    assert_match /File too large/i, flash[:alert]
  ensure
    ImportsController.send(:remove_const, :MAX_FILE_SIZE)
    ImportsController.const_set(:MAX_FILE_SIZE, original_max)
  end

  test "rejects too many files" do
    files = 101.times.map { fixture_file_upload("valid_places.csv", "text/csv") }

    post imports_path, params: { files: files }

    assert_redirected_to new_import_path
    assert_match /Maximum 100 files/i, flash[:alert]
  end
end
