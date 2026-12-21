
class SessionsController < ApplicationController
  def new
  end

  def create
    user = User.find_by(email: params[:email].to_s.strip.downcase)

    if user&.authenticate(params[:password])
      reset_session

      if user.email_verified?
        trusted_device = TrustedDevice.find_active_for(
          user: user,
          token: cookies[:trusted_device]
        )

        if trusted_device
          trusted_device.touch_usage!
          session[:user_id] = user.id

          redirect_to root_path, notice: "Welcome back to StockPilot!"

        else

          result = Authentication::SendOtp.new(
            user: user,
            purpose: "login_verification",
            delivery_method: "email"
          ).call

          if result[:success]
            session[:pending_login_user_id] = user.id

            redirect_to new_login_verification_path,
                        notice: "A verification code has been sent to your registered email."
          else
            redirect_to login_path, alert: result[:error]
          end
        end

      else
        result = Authentication::SendOtp.new(
          user: user,
          purpose: "email_verification",
          delivery_method: "email"
        ).call

        session[:pending_user_id] = user.id

        if result[:success]
          redirect_to new_email_verification_path,
                      notice: "Please verify your email address before signing in. Use the code sent to your email."
        else
          redirect_to new_email_verification_path,
                      alert: result[:error]
        end
      end
    else
      flash.now[:alert] = "Invalid email or password."
      render :new, status: :unprocessable_content
    end
  end

  def destroy
    reset_session
    redirect_to root_path, notice: "You have been logged out."
  end
end
