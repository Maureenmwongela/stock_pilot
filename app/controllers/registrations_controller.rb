class RegistrationsController < ApplicationController
  def new
    @user = User.new
  end

  def create
    @user = User.new(user_params)

    if @user.save
      reset_session
      session[:pending_user_id] = @user.id

      result = Authentication::SendOtp.new(
        user: @user,
        purpose: "email_verification",
        delivery_method: "email"
      ).call

      if result[:success]
        redirect_to new_email_verification_path,
                    notice: "We sent a verification code to your email address."
      else
        redirect_to new_email_verification_path,
                    alert: "Your account was created, but we could not send the verification code. Please try again."
      end
    else
      render :new, status: :unprocessable_content
    end
  end

  private

  def user_params
    params.require(:user).permit(
      :name,
      :email,
      :password,
      :password_confirmation
    )
  end
end