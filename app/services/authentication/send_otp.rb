
module Authentication
  class SendOtp
    COOLDOWN = 60.seconds

    def initialize(user:, purpose:, delivery_method: "email")
      @user = user
      @purpose = purpose.to_s
      @delivery_method = delivery_method.to_s
    end

    def call
      validate_request!

      challenge, code = OtpChallenge.issue!(
        user: @user,
        purpose: @purpose,
        delivery_method: @delivery_method,
        cooldown: COOLDOWN
      )

      return failure("Please wait before requesting another code.") unless challenge

      begin
        deliver_code(code)
      rescue StandardError
        challenge.consume!
        raise
      end

      success(challenge)
    rescue StandardError => e
      Rails.logger.error("OTP delivery failed (#{e.class})")
      failure("Unable to send a verification code. Please try again.")
    end

    private

    def validate_request!
      unless OtpChallenge::DELIVERY_METHODS.include?(@delivery_method)
        raise ArgumentError, "Unsupported delivery method"
      end

      unless OtpChallenge::PURPOSES.include?(@purpose)
        raise ArgumentError, "Unsupported OTP purpose"
      end

      if @delivery_method == "email" &&
         !@user.email_verified? &&
         @purpose != "email_verification"
        raise ArgumentError, "Email address has not been verified"
      end

      if @delivery_method == "sms"
        raise ArgumentError, "Phone number is missing" if @user.phone_number.blank?

        if @purpose != "phone_verification" && !@user.phone_verified?
          raise ArgumentError, "Phone number has not been verified"
        end
      end
    end

    def deliver_code(code)
      case @delivery_method
      when "email"
        OtpMailer.verification_code(@user, code, @purpose).deliver_now
      when "sms"
        raise StandardError, "SMS delivery is not configured yet"
      end
    end

    def success(challenge)
      { success: true, challenge: challenge, error: nil }
    end

    def failure(message)
      { success: false, challenge: nil, error: message }
    end
  end
end
