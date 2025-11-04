#!/usr/bin/env ruby

require 'net/http'
require 'json'
require 'uri'

class RuntimeAPIClient
  def initialize(base_url = 'http://localhost:9001')
    @base_url = base_url
  end

  def register_function(name, config = {})
    function_config = {
      'function_name' => name,
      'handler' => config[:handler] || 'index.handler',
      'runtime' => config[:runtime] || 'ruby2.7',
      'timeout' => config[:timeout] || 300,
      'memory_size' => config[:memory_size] || 128
    }

    response = post_json('/lambda/functions', function_config)
    puts "Registered function: #{response}"
    response
  end

  def invoke_function(name, event = {})
    payload = {
      'function_name' => name,
      'event' => event
    }

    response = post_json('/lambda/invoke', payload)
    puts "Invoked function: #{response}"
    response
  end

  def get_invocation_status(request_id)
    response = get_json("/lambda/status/#{request_id}")
    puts "Invocation status: #{response}"
    response
  end

  def list_functions
    response = get_json('/lambda/functions')
    puts "Functions: #{response}"
    response
  end

  def health_check
    response = get_json('/health')
    puts "Health: #{response}"
    response
  end

  private

  def post_json(path, data)
    uri = URI("#{@base_url}#{path}")
    http = Net::HTTP.new(uri.host, uri.port)
    
    request = Net::HTTP::Post.new(uri)
    request['Content-Type'] = 'application/json'
    request.body = data.to_json
    
    response = http.request(request)
    JSON.parse(response.body) if response.body
  end

  def get_json(path)
    uri = URI("#{@base_url}#{path}")
    response = Net::HTTP.get_response(uri)
    JSON.parse(response.body) if response.body
  end
end

# Example usage
if __FILE__ == $0
  client = RuntimeAPIClient.new

  puts "=== Runtime API Client Example ==="
  
  # Health check
  client.health_check
  
  # Register a function
  client.register_function('hello-world', {
    handler: 'hello.handler',
    runtime: 'ruby2.7',
    timeout: 30
  })
  
  # List functions
  client.list_functions
  
  # Invoke function
  result = client.invoke_function('hello-world', { name: 'World' })
  request_id = result['request_id']
  
  # Check status
  sleep 1
  client.get_invocation_status(request_id)
end