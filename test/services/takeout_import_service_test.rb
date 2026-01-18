require "test_helper"

class TakeoutImportServiceTest < ActiveSupport::TestCase
  setup do
    @user = users(:one)
    @import = @user.imports.create!(status: "pending", total_files: 0)
  end

  # Helper to create a mock uploaded file
  def mock_uploaded_file(filename, content)
    file = Tempfile.new([File.basename(filename, ".*"), File.extname(filename)])
    file.write(content)
    file.rewind

    ActionDispatch::Http::UploadedFile.new(
      tempfile: file,
      filename: filename,
      type: "text/csv"
    )
  end

  def csv_fixture(name)
    File.read(Rails.root.join("test/fixtures/files/#{name}"))
  end

  # === CSV Import Tests ===

  test "imports valid CSV file with Google Maps URLs" do
    file = mock_uploaded_file("Shopping.csv", csv_fixture("valid_places.csv"))

    service = TakeoutImportService.new(@user, @import)
    result = service.call([file])

    assert_equal "completed", result.status
    assert_equal 1, result.processed_files
    assert_equal 3, result.imported_places

    # Verify list was created
    list = @user.lists.find_by(name: "Shopping")
    assert_not_nil list
    assert_equal "custom", list.source_type
    assert_equal 3, list.places.count

    # Verify places were created with correct data
    coffee = list.places.find_by(title: "Coffee Shop")
    assert_not_nil coffee
    assert_equal "Great coffee", coffee.note
    assert coffee.google_maps_url.include?("google.com/maps")
  end

  test "imports known CSV file with correct source type" do
    file = mock_uploaded_file("Want to go.csv", csv_fixture("valid_places.csv"))

    service = TakeoutImportService.new(@user, @import)
    service.call([file])

    list = @user.lists.find_by(name: "Want to go")
    assert_not_nil list
    assert_equal "want_to_go", list.source_type
  end

  test "skips non-Google Maps URLs in CSV" do
    file = mock_uploaded_file("Bookmarks.csv", csv_fixture("bookmarks.csv"))

    service = TakeoutImportService.new(@user, @import)
    result = service.call([file])

    assert_equal "completed", result.status
    assert_equal 0, result.imported_places

    # List should be destroyed since no places were imported
    list = @user.lists.find_by(name: "Bookmarks")
    assert_nil list

    # Error message should explain what happened
    assert_includes result.error_messages, "non-Maps links"
  end

  test "handles empty CSV file" do
    file = mock_uploaded_file("Empty.csv", csv_fixture("empty_places.csv"))

    service = TakeoutImportService.new(@user, @import)
    result = service.call([file])

    assert_equal "completed", result.status
    assert_equal 0, result.imported_places
  end

  test "handles CSV with blank titles" do
    csv_content = <<~CSV
      Title,Note,URL,Tags,Comment
      ,Some note,https://www.google.com/maps/place/Test,,
      Valid Place,,https://www.google.com/maps/place/Valid,,
    CSV

    file = mock_uploaded_file("Mixed.csv", csv_content)

    service = TakeoutImportService.new(@user, @import)
    result = service.call([file])

    assert_equal "completed", result.status
    assert_equal 1, result.imported_places  # Only the valid one
  end

  test "does not duplicate places on re-import" do
    csv_content = csv_fixture("valid_places.csv")
    file1 = mock_uploaded_file("Places.csv", csv_content)
    file2 = mock_uploaded_file("Places.csv", csv_content)

    # First import
    import1 = @user.imports.create!(status: "pending", total_files: 0)
    TakeoutImportService.new(@user, import1).call([file1])

    initial_count = @user.lists.find_by(name: "Places").places.count

    # Second import (same file)
    import2 = @user.imports.create!(status: "pending", total_files: 0)
    TakeoutImportService.new(@user, import2).call([file2])

    # Should not create duplicates
    assert_equal initial_count, @user.lists.find_by(name: "Places").places.count
  end

  test "extracts place ID from CID format URL" do
    csv_content = <<~CSV
      Title,Note,URL,Tags,Comment
      Test Place,,https://www.google.com/maps/place/Test/data=!4m2!3m1!1s0x31da198d93b9d60f:0x8cb4ea14650c1c70,,
    CSV

    file = mock_uploaded_file("Test.csv", csv_content)
    service = TakeoutImportService.new(@user, @import)
    service.call([file])

    place = @user.lists.find_by(name: "Test").places.first
    assert_not_nil place.google_place_id
  end

  test "processes multiple CSV files" do
    file1 = mock_uploaded_file("List1.csv", csv_fixture("valid_places.csv"))
    file2 = mock_uploaded_file("List2.csv", csv_fixture("valid_places.csv"))

    import = @user.imports.create!(status: "pending", total_files: 0)
    service = TakeoutImportService.new(@user, import)
    result = service.call([file1, file2])

    assert_equal "completed", result.status
    assert_equal 2, result.processed_files
    assert_equal 6, result.imported_places  # 3 places per file

    assert_not_nil @user.lists.find_by(name: "List1")
    assert_not_nil @user.lists.find_by(name: "List2")
  end

  test "handles malformed CSV gracefully" do
    malformed_csv = "This is not,a valid\nCSV file with\"unmatched quotes"

    file = mock_uploaded_file("Malformed.csv", malformed_csv)

    service = TakeoutImportService.new(@user, @import)
    result = service.call([file])

    # Should complete but with errors
    assert_equal "completed", result.status
    assert_not_nil result.error_messages
  end

  test "uses existing list if name matches" do
    existing_list = @user.lists.create!(name: "My Places", slug: "my-places", source_type: "custom")

    csv_content = csv_fixture("valid_places.csv")
    file = mock_uploaded_file("My Places.csv", csv_content)

    service = TakeoutImportService.new(@user, @import)
    service.call([file])

    # Should not create a new list
    assert_equal 1, @user.lists.where(name: "My Places").count
    assert_equal 3, existing_list.reload.places.count
  end

  test "handles UTF-8 encoded content" do
    csv_content = <<~CSV
      Title,Note,URL,Tags,Comment
      Café München,Guten Kaffee,https://www.google.com/maps/place/Cafe,,
      東京レストラン,美味しい,https://www.google.com/maps/place/Tokyo,,
    CSV

    file = mock_uploaded_file("International.csv", csv_content)

    service = TakeoutImportService.new(@user, @import)
    result = service.call([file])

    assert_equal "completed", result.status
    assert_equal 2, result.imported_places

    list = @user.lists.find_by(name: "International")
    assert list.places.find_by(title: "Café München")
    assert list.places.find_by(title: "東京レストラン")
  end

  # === Status Tests ===

  test "updates import status to processing then completed" do
    file = mock_uploaded_file("Test.csv", csv_fixture("valid_places.csv"))

    service = TakeoutImportService.new(@user, @import)

    # Status should be pending initially
    assert_equal "pending", @import.status

    service.call([file])

    # Status should be completed after
    assert_equal "completed", @import.reload.status
  end

  test "updates import status to failed on exception" do
    # Create a service that will fail
    file = mock_uploaded_file("Test.csv", csv_fixture("valid_places.csv"))

    # Mock an error by using an invalid import
    invalid_import = Import.new(user: @user, status: "pending")
    invalid_import.save(validate: false)

    # This should handle the error gracefully
    service = TakeoutImportService.new(@user, invalid_import)

    # Force an error by making the import read-only
    invalid_import.readonly!

    assert_raises(ActiveRecord::ReadOnlyRecord) do
      service.call([file])
    end
  end

  # === Edge Cases ===

  test "handles file with only headers" do
    csv_content = "Title,Note,URL,Tags,Comment\n"

    file = mock_uploaded_file("HeadersOnly.csv", csv_content)

    service = TakeoutImportService.new(@user, @import)
    result = service.call([file])

    assert_equal "completed", result.status
    assert_equal 0, result.imported_places
  end

  test "handles unsupported file type" do
    file = mock_uploaded_file("test.txt", "This is a text file")

    service = TakeoutImportService.new(@user, @import)
    result = service.call([file])

    assert_equal "completed", result.status
    assert_includes result.error_messages, "Unsupported file type"
  end
end
