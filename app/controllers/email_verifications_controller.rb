
class EmailVerificationsController < ApplicationController
  def new
    @user = pending_user

    unless @user
      redirect_to register_path,
                  alert: "Please register or start verification again."
    end
  end

  def create
    @user = pending_user

    unless @user
      redirect_to register_path,
                  alert: "Please register or start verification again."
      return
    end

    challenge = OtpChallenge.active
                            .where(
                              user: @user,
                              purpose: "email_verification",
                              delivery_method: "email"
                            )
                            .order(created_at: :desc)
                            .first

    if challenge && challenge.verify_and_consume!(params[:code])
      @user.update!(email_verified_at: Time.current)

      reset_session
      session[:user_id] = @user.id

      redirect_to root_path,
                  notice: "Your email has been verified. Welcome to StockPilot!"
    else
      flash.now[:alert] = "The verification code is invalid or has expired."
      render :new, status: :unprocessable_content
    end
  end

  def resend
    @user = pending_user

    unless @user
      redirect_to register_path,
                  alert: "Please register or start verification again."
      return
    end

    result = Authentication::SendOtp.new(
      user: @user,
      purpose: "email_verification",
      delivery_method: "email"
    ).call

    if result[:success]
      redirect_to new_email_verification_path,
                  notice: "A new verification code has been sent to your email."
    else
      redirect_to new_email_verification_path,
                  alert: result[:error]
    end
  end

  private

  def pending_user
    User.find_by(id: session[:pending_user_id])
  end
end