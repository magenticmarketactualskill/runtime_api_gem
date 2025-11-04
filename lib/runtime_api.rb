require 'sinatra/base'
require 'json'
require 'net/http'
require 'logger'
require 'thread'

require_relative 'runtime_api/server'
require_relative 'runtime_api/lambda_manager'
require_relative 'runtime_api/invocation'

module RuntimeAPI
  VERSION = "0.1.0"
  
  class << self
    attr_accessor :logger
    
    def configure
      yield(self) if block_given?
    end
    
    def logger
      @logger ||= Logger.new(STDOUT)
    end
  end
end