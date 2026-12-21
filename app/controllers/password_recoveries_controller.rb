
class PasswordRecoveriesController < ApplicationController
    VERIFIED_SESSION_DURATION = 10.minutes
    def new
    end

    def create
        reset_recovery_session

        contact = params[:contact].to_s.strip
      delivery_method = params[:delivery_method].to_s

      user = find_user(contact, delivery_method)

      if user && valid_delivery_method?(user, delivery_method)
        result = Authentication::SendOtp.new(
          user: user,
          purpose: "password_reset",
          delivery_method: delivery_method
        ).call

        if result[:success]
            session[:password_recovery_user_id] = user.id
            session[:password_recovery_delivery_method] = delivery_method
          end
      end

      redirect_to new_password_recovery_path,
                  notice: "If your account has a verified matching contact method, a verification code will be sent."
    end

    def verify
      user = recovery_user

      unless user
        redirect_to new_password_recovery_path,
                    alert: "Please request a new recovery code."
        return
      end

      challenge = OtpChallenge.active
                        .where(
                          user: user,
                          purpose: "password_reset",
                          delivery_method: session[:password_recovery_delivery_method]
                        )
                        .order(created_at: :desc)
                        .first

                        if challenge && challenge.verify_and_consume!(params[:code])
                          recovery_user_id = user.id
                          delivery_method = session[:password_recovery_delivery_method]

                          reset_session

                          session[:password_recovery_user_id] = recovery_user_id
                          session[:password_recovery_delivery_method] = delivery_method
                          session[:password_recovery_challenge_id] = challenge.id
                          session[:password_recovery_verified_at] = Time.current.to_i

            redirect_to edit_password_recovery_path,
                        notice: "Your code has been verified. You can now choose a new password."
      else
        flash.now[:alert] = "The verification code is invalid or has expired."
        render :new, status: :unprocessable_content
      end
    end

    def resend
        user = recovery_user

        session.delete(:password_recovery_challenge_id)
        session.delete(:password_recovery_verified_at)

      unless user
        redirect_to new_password_recovery_path,
                    alert: "Please request a new recovery code."
        return
      end

      delivery_method = session[:password_recovery_delivery_method].to_s

      result = Authentication::SendOtp.new(
        user: user,
        purpose: "password_reset",
        delivery_method: delivery_method
      ).call

      if result[:success]
        redirect_to new_password_recovery_path,
                    notice: "A new verification code has been sent."
      else
        redirect_to new_password_recovery_path,
                    alert: result[:error]
      end
    end

    def edit
      unless recovery_verified?
        redirect_to new_password_recovery_path,
                    alert: "Please verify your recovery code first."
      end
    end

    def update
      unless recovery_verified?
        redirect_to new_password_recovery_path,
                    alert: "Please verify your recovery code first."
        return
      end

      user = recovery_user

      unless user
        reset_recovery_session
        redirect_to new_password_recovery_path,
                    alert: "Your recovery session has expired. Please start again."
        return
      end

      if user.update(password_params)
        user.trusted_devices.update_all(
          revoked_at: Time.current,
          updated_at: Time.current
        )

        reset_recovery_session

        redirect_to login_path,
                    notice: "Your password has been reset. You can now log in."
      else
        flash.now[:alert] = "Please correct the errors below."
        render :edit, status: :unprocessable_content
      end
    end

    private

    def find_user(contact, delivery_method)
      case delivery_method
      when "email"
        User.find_by(email: contact.downcase)
      when "sms"
        User.find_by(phone_number: contact)
      end
    end

    def valid_delivery_method?(user, delivery_method)
      case delivery_method
      when "email"
        user.email_verified?
      when "sms"
        user.phone_verified?
      else
        false
      end
    end

    def recovery_user
      User.find_by(id: session[:password_recovery_user_id])
    end

    def recovery_verified?
        user = recovery_user
        challenge_id = session[:password_recovery_challenge_id]
        verified_at = session[:password_recovery_verified_at].to_i

        return false unless user && challenge_id && verified_at.positive?
        return false if verified_at > Time.current.to_i
        return false if Time.current.to_i - verified_at > VERIFIED_SESSION_DURATION.to_i

        challenge = OtpChallenge.find_by(
          id: challenge_id,
          user: user,
          purpose: "password_reset"
        )

        challenge.present? && challenge.consumed_at.present?
      end

      def reset_recovery_session
        session.delete(:password_recovery_user_id)
        session.delete(:password_recovery_challenge_id)
        session.delete(:password_recovery_verified_at)
        session.delete(:password_recovery_delivery_method)
      end

    def password_params
      params.require(:user).permit(:password, :password_confirmation)
    end
  end
