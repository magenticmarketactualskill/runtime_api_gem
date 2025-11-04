module RuntimeAPI
  class Server < Sinatra::Base
    set :port, ENV['AWS_LAMBDA_RUNTIME_API_PORT'] || 9001
    set :bind, '0.0.0.0'
    
    def initialize
      super
      @lambda_manager = LambdaManager.new
      @invocations = {}
      @mutex = Mutex.new
    end

    # AWS Lambda Runtime API endpoints
    get '/2018-06-01/runtime/invocation/next' do
      content_type 'application/json'
      
      invocation = @lambda_manager.get_next_invocation
      if invocation
        headers['Lambda-Runtime-Aws-Request-Id'] = invocation.request_id
        headers['Lambda-Runtime-Deadline-Ms'] = invocation.deadline_ms.to_s
        headers['Lambda-Runtime-Invoked-Function-Arn'] = invocation.function_arn
        
        @mutex.synchronize do
          @invocations[invocation.request_id] = invocation
        end
        
        invocation.payload.to_json
      else
        status 202
        { message: "No pending invocations" }.to_json
      end
    end

    post '/2018-06-01/runtime/invocation/:request_id/response' do
      request_id = params[:request_id]
      response_payload = request.body.read
      
      @mutex.synchronize do
        if invocation = @invocations[request_id]
          invocation.complete_success(response_payload)
          @invocations.delete(request_id)
          RuntimeAPI.logger.info "Invocation #{request_id} completed successfully"
        end
      end
      
      status 202
    end

    post '/2018-06-01/runtime/invocation/:request_id/error' do
      request_id = params[:request_id]
      error_payload = JSON.parse(request.body.read)
      
      @mutex.synchronize do
        if invocation = @invocations[request_id]
          invocation.complete_error(error_payload)
          @invocations.delete(request_id)
          RuntimeAPI.logger.error "Invocation #{request_id} failed: #{error_payload}"
        end
      end
      
      status 202
    end

    post '/2018-06-01/runtime/init/error' do
      error_payload = JSON.parse(request.body.read)
      RuntimeAPI.logger.error "Runtime initialization error: #{error_payload}"
      status 202
    end

    # Custom endpoints for Lambda management
    post '/lambda/invoke' do
      content_type 'application/json'
      
      begin
        payload = JSON.parse(request.body.read)
        function_name = payload['function_name']
        event_data = payload['event'] || {}
        
        invocation = @lambda_manager.invoke_lambda(function_name, event_data)
        
        { 
          request_id: invocation.request_id,
          status: 'pending'
        }.to_json
      rescue JSON::ParserError => e
        status 400
        { error: "Invalid JSON payload: #{e.message}" }.to_json
      rescue => e
        status 500
        { error: e.message }.to_json
      end
    end

    get '/lambda/status/:request_id' do
      request_id = params[:request_id]
      
      @mutex.synchronize do
        if invocation = @invocations[request_id]
          {
            request_id: request_id,
            status: invocation.status,
            function_arn: invocation.function_arn,
            created_at: invocation.created_at
          }.to_json
        else
          # Check completed invocations
          completed = @lambda_manager.get_completed_invocation(request_id)
          if completed
            {
              request_id: request_id,
              status: completed.status,
              response: completed.response,
              error: completed.error,
              completed_at: completed.completed_at
            }.to_json
          else
            status 404
            { error: "Invocation not found" }.to_json
          end
        end
      end
    end

    get '/lambda/functions' do
      content_type 'application/json'
      @lambda_manager.list_functions.to_json
    end

    post '/lambda/functions' do
      content_type 'application/json'
      
      begin
        function_config = JSON.parse(request.body.read)
        result = @lambda_manager.register_function(function_config)
        
        status 201
        result.to_json
      rescue JSON::ParserError => e
        status 400
        { error: "Invalid JSON payload: #{e.message}" }.to_json
      rescue => e
        status 500
        { error: e.message }.to_json
      end
    end

    delete '/lambda/functions/:function_name' do
      function_name = params[:function_name]
      
      if @lambda_manager.deregister_function(function_name)
        status 204
      else
        status 404
        { error: "Function not found" }.to_json
      end
    end

    # Health check endpoint
    get '/health' do
      content_type 'application/json'
      {
        status: 'healthy',
        version: RuntimeAPI::VERSION,
        timestamp: Time.now.iso8601
      }.to_json
    end
  end
end