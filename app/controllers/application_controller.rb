class ApplicationController < ActionController::Base
    helper_method :current_user, :logged_in?

    private

    def current_user
      return @current_user if defined?(@current_user)

      @current_user = User.find_by(id: session[:user_id])

      reset_session if session[:user_id] && @current_user.nil?

      @current_user
    end

    def logged_in?
      current_user.present?
    end

    def require_login
      unless logged_in?
        redirect_to login_path, alert: "Please log in to continue."
      end
    end
  end