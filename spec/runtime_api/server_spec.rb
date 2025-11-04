require 'spec_helper'

RSpec.describe RuntimeAPI::Server do
  def app
    RuntimeAPI::Server.new
  end

  describe 'GET /health' do
    it 'returns health status' do
      get '/health'
      
      expect(last_response).to be_ok
      expect(last_response.content_type).to include('application/json')
      
      response_data = JSON.parse(last_response.body)
      expect(response_data['status']).to eq('healthy')
      expect(response_data['version']).to eq(RuntimeAPI::VERSION)
    end
  end

  describe 'POST /lambda/functions' do
    it 'registers a new function' do
      function_config = {
        'function_name' => 'test-function',
        'handler' => 'index.handler',
        'runtime' => 'ruby2.7'
      }

      post '/lambda/functions', function_config.to_json, 'CONTENT_TYPE' => 'application/json'
      
      expect(last_response.status).to eq(201)
      response_data = JSON.parse(last_response.body)
      expect(response_data['name']).to eq('test-function')
    end
  end

  describe 'GET /lambda/functions' do
    it 'lists registered functions' do
      get '/lambda/functions'
      
      expect(last_response).to be_ok
      expect(last_response.content_type).to include('application/json')
      
      response_data = JSON.parse(last_response.body)
      expect(response_data).to be_an(Array)
    end
  end

  describe 'POST /lambda/invoke' do
    before do
      function_config = {
        'function_name' => 'test-function',
        'handler' => 'index.handler'
      }
      post '/lambda/functions', function_config.to_json, 'CONTENT_TYPE' => 'application/json'
    end

    it 'invokes a registered function' do
      invoke_payload = {
        'function_name' => 'test-function',
        'event' => { 'key' => 'value' }
      }

      post '/lambda/invoke', invoke_payload.to_json, 'CONTENT_TYPE' => 'application/json'
      
      expect(last_response).to be_ok
      response_data = JSON.parse(last_response.body)
      expect(response_data['status']).to eq('pending')
      expect(response_data['request_id']).to be_a(String)
    end
  end
end