class PagesController < ApplicationController
  def home
    redirect_to dashboard_path if signed_in?
  end

  def about
  end

  def privacy
  end

  def terms
  end
end
