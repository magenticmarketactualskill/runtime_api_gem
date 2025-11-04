require 'securerandom'
require 'time'

module RuntimeAPI
  class Invocation
    attr_reader :request_id, :function_arn, :payload, :deadline_ms, :created_at
    attr_accessor :status, :response, :error, :completed_at

    def initialize(function_arn, payload, timeout_seconds = 300)
      @request_id = SecureRandom.uuid
      @function_arn = function_arn
      @payload = payload
      @created_at = Time.now
      @deadline_ms = (Time.now + timeout_seconds).to_f * 1000
      @status = 'pending'
      @response = nil
      @error = nil
      @completed_at = nil
    end

    def complete_success(response_payload)
      @status = 'success'
      @response = response_payload
      @completed_at = Time.now
    end

    def complete_error(error_payload)
      @status = 'error'
      @error = error_payload
      @completed_at = Time.now
    end

    def expired?
      Time.now.to_f * 1000 > @deadline_ms
    end

    def to_h
      {
        request_id: @request_id,
        function_arn: @function_arn,
        status: @status,
        created_at: @created_at,
        completed_at: @completed_at,
        response: @response,
        error: @error
      }
    end
  end
end