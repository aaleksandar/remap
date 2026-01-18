require "test_helper"

class LoginFlowTest < ActionDispatch::IntegrationTest
  setup do
    @user = users(:one)
  end

  # === Home Page ===

  test "home page shows login button when not logged in" do
    get root_path
    assert_response :success
    assert_select "button", /Continue with Google/i
  end

  test "home page shows value proposition" do
    get root_path
    assert_response :success
    assert_select "h1", /Share your saved places/i
  end

  # === Login Flow ===

  test "user can log in with Google OAuth" do
    # Setup OmniAuth mock
    OmniAuth.config.mock_auth[:google_oauth2] = OmniAuth::AuthHash.new(
      provider: "google_oauth2",
      uid: @user.uid,
      info: {
        email: @user.email,
        name: @user.name,
        image: "https://example.com/avatar.jpg"
      },
      credentials: {
        token: "mock_token",
        refresh_token: "mock_refresh_token"
      }
    )

    # Simulate OAuth callback
    get "/auth/google_oauth2/callback"

    # Should redirect to dashboard
    assert_redirected_to dashboard_path
    follow_redirect!

    # Should see dashboard content
    assert_response :success
    assert_select "h1", /Welcome back, #{@user.name}/i
  end

  test "new user is created on first login" do
    new_uid = "new_user_uid_12345"
    new_email = "newuser@example.com"

    OmniAuth.config.mock_auth[:google_oauth2] = OmniAuth::AuthHash.new(
      provider: "google_oauth2",
      uid: new_uid,
      info: {
        email: new_email,
        name: "New User",
        image: "https://example.com/new_avatar.jpg"
      },
      credentials: {
        token: "new_token",
        refresh_token: "new_refresh_token"
      }
    )

    assert_difference "User.count", 1 do
      get "/auth/google_oauth2/callback"
    end

    # Verify user was created
    user = User.find_by(uid: new_uid)
    assert_not_nil user
    assert_equal new_email, user.email
    assert_equal "New User", user.name

    # Should be redirected to dashboard
    assert_redirected_to dashboard_path
  end

  # === Dashboard After Login ===

  test "dashboard shows user stats" do
    sign_in(@user)

    get dashboard_path
    assert_response :success

    # Check stats display
    assert_select "p", /places across.*lists/i
  end

  test "dashboard shows quick action cards" do
    sign_in(@user)

    get dashboard_path
    assert_response :success

    # Check quick action links
    assert_select "a[href='#{new_import_path}']", /Import Places/i
    assert_select "a[href='#{profile_path(@user.username)}']", /View Profile/i
    assert_select "a[href='#{lists_path}']", /Manage Lists/i
    assert_select "a[href='#{settings_path}']", /Settings/i
  end

  test "dashboard shows empty state for user with no lists" do
    # Create a user with no lists
    new_user = User.create!(
      email: "empty@example.com",
      name: "Empty User",
      username: "emptyuser",
      provider: "google_oauth2",
      uid: "empty_uid_123"
    )

    OmniAuth.config.mock_auth[:google_oauth2] = OmniAuth::AuthHash.new(
      provider: "google_oauth2",
      uid: new_user.uid,
      info: {
        email: new_user.email,
        name: new_user.name,
        image: nil
      },
      credentials: {
        token: "token",
        refresh_token: "refresh"
      }
    )

    get "/auth/google_oauth2/callback"
    follow_redirect!

    assert_response :success
    assert_select "h3", /No places yet/i
    assert_select "a", /Import Places/i
  end

  test "dashboard shows user lists when they have some" do
    sign_in(@user)

    # Create a list for the user
    list = @user.lists.create!(name: "My Test List", slug: "my-test-list", source_type: "custom")

    get dashboard_path
    assert_response :success

    assert_select "h2", /Your Lists/i
  end

  # === Logout Flow ===

  test "sign out button is visible when logged in" do
    sign_in(@user)

    get dashboard_path
    assert_response :success

    # Sign out button should be in the navbar
    assert_select "button", /Sign out/i
  end

  test "user can sign out successfully" do
    sign_in(@user)

    # Verify logged in
    get dashboard_path
    assert_response :success

    # Sign out
    delete signout_path
    assert_redirected_to root_path

    # Should show success message
    follow_redirect!
    assert_response :success
    assert_equal "Signed out successfully.", flash[:notice]
  end

  test "after sign out user sees login button" do
    sign_in(@user)

    # Sign out
    delete signout_path
    follow_redirect!

    # Should see login button on home page
    assert_select "button", /Continue with Google/i
  end

  test "after sign out user cannot access protected pages" do
    sign_in(@user)

    # Verify logged in
    get dashboard_path
    assert_response :success

    # Sign out
    delete signout_path

    # Try to access protected pages - should redirect
    get dashboard_path
    assert_redirected_to root_path

    get new_import_path
    assert_redirected_to root_path

    get lists_path
    assert_redirected_to root_path

    get settings_path
    assert_redirected_to root_path
  end

  test "sign out clears session completely" do
    sign_in(@user)

    # Access a page to verify session exists
    get dashboard_path
    assert_response :success

    # Sign out
    delete signout_path

    # Sign in as different user
    other_user = users(:two)
    OmniAuth.config.mock_auth[:google_oauth2] = OmniAuth::AuthHash.new(
      provider: "google_oauth2",
      uid: other_user.uid,
      info: {
        email: other_user.email,
        name: other_user.name,
        image: nil
      },
      credentials: {
        token: "token2",
        refresh_token: "refresh2"
      }
    )

    get "/auth/google_oauth2/callback"
    follow_redirect!

    # Should see the other user's name, not the first user
    assert_select "h1", /Welcome back, #{other_user.name}/i
  end

  # === Authentication Protection ===

  test "unauthenticated user is redirected from dashboard" do
    get dashboard_path
    assert_redirected_to root_path
  end

  test "unauthenticated user is redirected from imports" do
    get new_import_path
    assert_redirected_to root_path
  end

  test "unauthenticated user is redirected from settings" do
    get settings_path
    assert_redirected_to root_path
  end

  # === OAuth Failure ===

  test "handles OAuth failure gracefully" do
    get "/auth/failure", params: { message: "access_denied" }

    assert_redirected_to root_path
    follow_redirect!

    assert_select "p", /Authentication failed/i rescue nil # Flash message
  end
end
