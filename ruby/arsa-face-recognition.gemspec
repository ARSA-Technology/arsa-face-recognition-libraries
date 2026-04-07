Gem::Specification.new do |s|
  s.name        = "arsa-face-recognition"
  s.version     = "1.0.0"
  s.summary     = "Official Ruby client for the ARSA Face Recognition API"
  s.description = "Ruby client library for the ARSA Face Recognition API. Provides face recognition, face verification, face liveness detection, and face analytics capabilities."
  s.authors     = ["ARSA Technology"]
  s.email       = ["support@arsa.technology"]
  s.homepage    = "https://faceapi.arsa.technology"
  s.license     = "MIT"

  s.required_ruby_version = ">= 2.7.0"

  s.files = Dir["lib/**/*.rb", "README.md", "LICENSE"]

  s.require_paths = ["lib"]

  s.metadata = {
    "homepage_uri"    => "https://faceapi.arsa.technology",
    "source_code_uri" => "https://github.com/ARSA-Technology/arsa-face-recognition-ruby",
    "bug_tracker_uri" => "https://github.com/ARSA-Technology/arsa-face-recognition-ruby/issues"
  }
end
