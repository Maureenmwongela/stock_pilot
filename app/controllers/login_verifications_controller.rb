class LoginVerificationsController < ApplicationController
  def new
    unless pending_user
      redirect_to login_path,
                  alert: "Please sign in again to continue."
    end
  end

  def verify
    user = pending_user

    unless user
      clear_pending_login
      redirect_to login_path,
                  alert: "Please sign in again to continue."
      return
    end

    challenge = OtpChallenge.active
                            .where(
                              user: user,
                              purpose: "login_verification",
                              delivery_method: "email"
                            )
                            .order(created_at: :desc)
                            .first

    if challenge && challenge.verify_and_consume!(params[:code])
      token = TrustedDevice.generate_token
      device_name = request.user_agent.to_s.presence || "Unknown device"

      TrustedDevice.trust!(
        user: user,
        token: token,
        name: device_name
      )

      reset_session
      session[:user_id] = user.id

      cookies[:trusted_device] = {
        value: token,
        expires: TrustedDevice::TRUST_DURATION.from_now,
        httponly: true,
        secure: Rails.env.production?,
        same_site: :lax
      }

      redirect_to root_path,
                  notice: "Your device has been verified. Welcome to StockPilot!"
    else
      flash.now[:alert] = "The verification code is invalid or has expired."
      render :new, status: :unprocessable_content
    end
  end

  def resend
    user = pending_user

    unless user
      clear_pending_login
      redirect_to login_path,
                  alert: "Please sign in again to continue."
      return
    end

    result = Authentication::SendOtp.new(
      user: user,
      purpose: "login_verification",
      delivery_method: "email"
    ).call

    if result[:success]
      redirect_to new_login_verification_path,
                  notice: "A new verification code has been sent."
    else
      redirect_to new_login_verification_path,
                  alert: result[:error]
    end
  end

  private

  def pending_user
    User.find_by(id: session[:pending_login_user_id])
  end

  def clear_pending_login
    session.delete(:pending_login_user_id)
  end
end