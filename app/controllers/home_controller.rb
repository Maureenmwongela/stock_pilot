
class HomeController < ApplicationController
  def index
    @businesses = if logged_in?
                    current_user.businesses.order(created_at: :desc)
                  else
                    Business.none
                  end
  end

  def features
  end
end
