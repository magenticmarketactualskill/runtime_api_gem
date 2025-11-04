Gem::Specification.new do |spec|
  spec.name          = "runtime_api"
  spec.version       = "0.1.0"
  spec.authors       = ["Developer"]
  spec.email         = ["developer@example.com"]

  spec.summary       = "AWS Lambda Runtime API implementation for FaaS monitoring"
  spec.description   = "A Ruby gem that implements the AWS Lambda Runtime API interface for launching and monitoring Lambda functions"
  spec.homepage      = "https://github.com/example/runtime_api"
  spec.license       = "MIT"

  spec.files         = Dir["lib/**/*", "README.md", "LICENSE"]
  spec.require_paths = ["lib"]

  spec.add_dependency "sinatra", "~> 3.0"
  spec.add_dependency "json", "~> 2.6"
  spec.add_dependency "net-http", "~> 0.3"
  spec.add_dependency "logger", "~> 1.5"

  spec.add_development_dependency "rspec", "~> 3.12"
  spec.add_development_dependency "rack-test", "~> 2.1"
end