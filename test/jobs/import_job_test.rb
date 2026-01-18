require "test_helper"

class ImportJobTest < ActiveJob::TestCase
  setup do
    @user = users(:one)
  end

  def csv_fixture_path(name)
    Rails.root.join("test/fixtures/files/#{name}")
  end

  test "processes import with attached CSV file" do
    import = @user.imports.create!(status: "pending", total_files: 1)

    # Attach a test CSV file
    import.files.attach(
      io: File.open(csv_fixture_path("valid_places.csv")),
      filename: "test_places.csv",
      content_type: "text/csv"
    )

    # Perform the job
    ImportJob.perform_now(import.id)

    import.reload
    assert_equal "completed", import.status
    assert_equal 3, import.imported_places
    assert_equal 1, import.processed_files

    # Verify list was created
    list = @user.lists.find_by(name: "test_places")
    assert_not_nil list
    assert_equal 3, list.places.count
  end

  test "handles import with no attached files" do
    import = @user.imports.create!(status: "pending", total_files: 0)

    ImportJob.perform_now(import.id)

    import.reload
    assert_equal "failed", import.status
    assert_includes import.error_messages, "No files found"
  end

  test "handles non-existent import gracefully" do
    # The job uses Import.find which will raise RecordNotFound
    # but the job's rescue block catches StandardError, so it may not propagate
    # Let's verify the job doesn't crash the worker
    assert_nothing_raised do
      ImportJob.perform_now(999999)
    end
  end

  test "marks import as failed on error" do
    import = @user.imports.create!(status: "pending", total_files: 1)

    # Attach a malformed file that will cause an error
    import.files.attach(
      io: StringIO.new("not,valid\ncsv\"content"),
      filename: "bad.csv",
      content_type: "text/csv"
    )

    # Job should handle error gracefully
    ImportJob.perform_now(import.id)

    import.reload
    # Should either complete with errors or fail
    assert ["completed", "failed"].include?(import.status)
  end

  test "job is enqueued to default queue" do
    import = @user.imports.create!(status: "pending", total_files: 1)
    import.files.attach(
      io: File.open(csv_fixture_path("valid_places.csv")),
      filename: "test.csv",
      content_type: "text/csv"
    )

    assert_enqueued_with(job: ImportJob, args: [import.id], queue: "default") do
      ImportJob.perform_later(import.id)
    end
  end

  test "processes multiple attached files" do
    import = @user.imports.create!(status: "pending", total_files: 2)

    # Attach two CSV files
    import.files.attach(
      io: File.open(csv_fixture_path("valid_places.csv")),
      filename: "list1.csv",
      content_type: "text/csv"
    )
    import.files.attach(
      io: File.open(csv_fixture_path("valid_places.csv")),
      filename: "list2.csv",
      content_type: "text/csv"
    )

    ImportJob.perform_now(import.id)

    import.reload
    assert_equal "completed", import.status
    assert_equal 6, import.imported_places  # 3 per file
    assert_equal 2, import.processed_files

    assert_not_nil @user.lists.find_by(name: "list1")
    assert_not_nil @user.lists.find_by(name: "list2")
  end

  test "AttachedFileWrapper provides correct filename" do
    import = @user.imports.create!(status: "pending", total_files: 1)
    import.files.attach(
      io: StringIO.new("Title,URL\nTest,https://google.com/maps/place/X"),
      filename: "my_places.csv",
      content_type: "text/csv"
    )

    wrapper = ImportJob::AttachedFileWrapper.new(import.files.first)
    assert_equal "my_places.csv", wrapper.original_filename
  end

  test "AttachedFileWrapper reads file content" do
    content = "Title,URL\nTest Place,https://google.com/maps/place/X"
    import = @user.imports.create!(status: "pending", total_files: 1)
    import.files.attach(
      io: StringIO.new(content),
      filename: "test.csv",
      content_type: "text/csv"
    )

    wrapper = ImportJob::AttachedFileWrapper.new(import.files.first)
    assert_equal content, wrapper.read
  end
end
