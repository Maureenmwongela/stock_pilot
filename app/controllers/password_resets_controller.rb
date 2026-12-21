class PasswordResetsController < ApplicationController
  PASSWORD_RESET_COOLDOWN = 15.minutes
    def new
    end

    def create
      user = User.find_by(email: params[:email].to_s.strip.downcase)

      if user&.email_verified?
        user.with_lock do
          cooldown_elapsed =
            user.password_reset_sent_at.nil? ||
            user.password_reset_sent_at <= PASSWORD_RESET_COOLDOWN.ago

          if cooldown_elapsed
            user.update!(password_reset_sent_at: Time.current)

            begin
              token = user.generate_token_for(:password_reset)
              PasswordResetMailer.reset_email(user, token).deliver_now
            rescue StandardError => e
              Rails.logger.error("Password reset email delivery failed (#{e.class})")
            end
          end
        end
      end

      redirect_to new_password_reset_path,
                  notice: "If an account exists with that email, password reset instructions have been sent."
    end

    def edit
      @user = User.find_by_token_for(:password_reset, params[:id])

      unless @user
        redirect_to new_password_reset_path,
                    alert: "This password reset link is invalid or has expired."
      end
    end

    def update
      @user = User.find_by_token_for(:password_reset, params[:id])

      unless @user
        redirect_to new_password_reset_path,
                    alert: "This password reset link is invalid or has expired."
        return
      end

      if @user.update(password_params)
        @user.trusted_devices.update_all(
          revoked_at: Time.current,
          updated_at: Time.current
        )

        reset_session

        redirect_to login_path,
                    notice: "Your password has been reset. You can now log in."
      else
        render :edit, status: :unprocessable_content
      end
    end

    private

    def password_params
      params.require(:user).permit(:password, :password_confirmation)
    end
  end
