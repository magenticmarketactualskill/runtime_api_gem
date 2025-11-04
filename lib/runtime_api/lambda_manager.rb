module RuntimeAPI
  class LambdaManager
    def initialize
      @functions = {}
      @pending_invocations = Queue.new
      @completed_invocations = {}
      @mutex = Mutex.new
    end

    def register_function(config)
      function_name = config['function_name']
      
      @mutex.synchronize do
        @functions[function_name] = {
          name: function_name,
          arn: config['arn'] || "arn:aws:lambda:us-east-1:123456789012:function:#{function_name}",
          runtime: config['runtime'] || 'custom',
          handler: config['handler'],
          timeout: config['timeout'] || 300,
          memory_size: config['memory_size'] || 128,
          environment: config['environment'] || {},
          created_at: Time.now
        }
      end

      RuntimeAPI.logger.info "Registered function: #{function_name}"
      @functions[function_name]
    end

    def deregister_function(function_name)
      @mutex.synchronize do
        if @functions.delete(function_name)
          RuntimeAPI.logger.info "Deregistered function: #{function_name}"
          true
        else
          false
        end
      end
    end

    def list_functions
      @mutex.synchronize do
        @functions.values
      end
    end

    def invoke_lambda(function_name, event_data)
      @mutex.synchronize do
        function = @functions[function_name]
        raise "Function '#{function_name}' not found" unless function

        invocation = Invocation.new(
          function[:arn],
          event_data,
          function[:timeout]
        )

        @pending_invocations.push(invocation)
        RuntimeAPI.logger.info "Queued invocation #{invocation.request_id} for function #{function_name}"
        
        invocation
      end
    end

    def get_next_invocation
      begin
        # Non-blocking pop with timeout
        invocation = @pending_invocations.pop(true)
        
        if invocation.expired?
          RuntimeAPI.logger.warn "Invocation #{invocation.request_id} expired"
          invocation.complete_error({
            errorType: 'TimeoutError',
            errorMessage: 'Invocation expired before execution'
          })
          @completed_invocations[invocation.request_id] = invocation
          return get_next_invocation # Try next invocation
        end
        
        invocation
      rescue ThreadError
        # Queue is empty
        nil
      end
    end

    def get_completed_invocation(request_id)
      @mutex.synchronize do
        @completed_invocations[request_id]
      end
    end

    def cleanup_expired_invocations
      expired_count = 0
      
      # Clean up pending invocations
      temp_queue = Queue.new
      while !@pending_invocations.empty?
        begin
          invocation = @pending_invocations.pop(true)
          if invocation.expired?
            invocation.complete_error({
              errorType: 'TimeoutError',
              errorMessage: 'Invocation expired'
            })
            @completed_invocations[invocation.request_id] = invocation
            expired_count += 1
          else
            temp_queue.push(invocation)
          end
        rescue ThreadError
          break
        end
      end
      
      # Restore non-expired invocations
      while !temp_queue.empty?
        @pending_invocations.push(temp_queue.pop(true))
      end

      # Clean up old completed invocations (older than 1 hour)
      cutoff_time = Time.now - 3600
      @mutex.synchronize do
        @completed_invocations.delete_if do |_, invocation|
          invocation.completed_at && invocation.completed_at < cutoff_time
        end
      end

      RuntimeAPI.logger.info "Cleaned up #{expired_count} expired invocations" if expired_count > 0
    end

    def stats
      @mutex.synchronize do
        {
          registered_functions: @functions.size,
          pending_invocations: @pending_invocations.size,
          completed_invocations: @completed_invocations.size
        }
      end
    end
  end
end