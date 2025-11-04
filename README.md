# RuntimeAPI Gem

A Ruby gem that implements the AWS Lambda Runtime API interface for launching and monitoring Lambda functions in AWS Lambda or compatible FaaS environments.

## Features

- Full AWS Lambda Runtime API compatibility
- Function registration and management
- Invocation queuing and monitoring
- Real-time status tracking
- Health monitoring endpoints
- Thread-safe operations

## Installation

Add this line to your application's Gemfile:

```ruby
gem 'runtime_api'
```

And then execute:

    $ bundle install

Or install it yourself as:

    $ gem install runtime_api

## Usage

### Starting the Runtime API Server

```ruby
require 'runtime_api'

# Configure logging
RuntimeAPI.configure do |config|
  config.logger = Logger.new(STDOUT)
  config.logger.level = Logger::INFO
end

# Start the server
server = RuntimeAPI::Server.new
server.run!
```

### Registering a Lambda Function

```bash
curl -X POST http://localhost:9001/lambda/functions \
  -H "Content-Type: application/json" \
  -d '{
    "function_name": "my-function",
    "handler": "index.handler",
    "runtime": "ruby2.7",
    "timeout": 300,
    "memory_size": 128
  }'
```

### Invoking a Lambda Function

```bash
curl -X POST http://localhost:9001/lambda/invoke \
  -H "Content-Type: application/json" \
  -d '{
    "function_name": "my-function",
    "event": {"key": "value"}
  }'
```

### Checking Invocation Status

```bash
curl http://localhost:9001/lambda/status/{request_id}
```

## AWS Lambda Runtime API Endpoints

The gem implements the standard AWS Lambda Runtime API:

- `GET /2018-06-01/runtime/invocation/next` - Get next invocation
- `POST /2018-06-01/runtime/invocation/{requestId}/response` - Submit response
- `POST /2018-06-01/runtime/invocation/{requestId}/error` - Submit error
- `POST /2018-06-01/runtime/init/error` - Submit initialization error

## Custom Management Endpoints

Additional endpoints for function and invocation management:

- `POST /lambda/functions` - Register a function
- `GET /lambda/functions` - List all functions
- `DELETE /lambda/functions/{name}` - Deregister a function
- `POST /lambda/invoke` - Invoke a function
- `GET /lambda/status/{requestId}` - Get invocation status
- `GET /health` - Health check

## Environment Variables

- `AWS_LAMBDA_RUNTIME_API_PORT` - Server port (default: 9001)

## Development

After checking out the repo, run `bundle install` to install dependencies. Then, run `rspec` to run the tests.

## Contributing

Bug reports and pull requests are welcome on GitHub.

## License

The gem is available as open source under the terms of the MIT License.