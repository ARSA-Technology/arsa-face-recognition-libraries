# frozen_string_literal: true

require "net/http"
require "uri"
require "json"
require "securerandom"

module ARSAFaceRecognition
  VERSION = "1.0.0"

  # Raised when the ARSA Face API returns an error response.
  class ARSAFaceError < StandardError
    attr_reader :status_code, :response

    def initialize(status_code, message, response = nil)
      @status_code = status_code
      @response = response || {}
      super("[#{status_code}] #{message}")
    end
  end

  # Official Ruby client for the ARSA Face Recognition API.
  #
  # @example
  #   client = ARSAFaceRecognition::Client.new("your-api-key")
  #   result = client.recognize_face("photo.jpg")
  #   puts result["faces"]
  #
  class Client
    # @param api_key [String] Your API key from https://faceapi.arsa.technology/dashboard/api-key
    # @param base_url [String] API base URL
    # @param timeout [Integer] Request timeout in seconds
    def initialize(api_key, base_url: "https://faceapi.arsa.technology", timeout: 120)
      @api_key = api_key
      @base_url = base_url.chomp("/")
      @timeout = timeout
    end

    # ==================== Face Recognition ====================

    # Register a new face with a unique identifier.
    #
    # @param face_uid [String] Unique identifier for the face
    # @param image [String, IO] Primary face image (file path or IO object)
    # @param additional_images [Array<String, IO>, nil] Up to 3 additional images
    # @return [Hash] API response
    def register_face(face_uid, image, additional_images: nil)
      files = { "face_image" => prepare_file(image) }
      if additional_images
        additional_images.first(3).each_with_index do |img, i|
          files["additional_face_image_#{i}"] = prepare_file(img)
        end
      end
      request(:post, "/face_recognition/register_face", files: files, extra_headers: { "x-face-uid" => face_uid })
    end

    # Recognize faces in an image against your registered database.
    #
    # @param image [String, IO] Face image to recognize
    # @return [Hash] API response with recognized faces
    def recognize_face(image)
      request(:post, "/face_recognition/recognize_face", files: { "face_image" => prepare_file(image) })
    end

    # Delete a registered face by UID.
    #
    # @param face_uid [String] The face UID to delete
    # @return [Hash] API response
    def delete_face(face_uid)
      request(:delete, "/face_recognition/delete_face", extra_headers: { "x-face-uid" => face_uid })
    end

    # List all registered face UIDs in your database.
    #
    # @return [Hash] API response with face IDs and count
    def view_database
      request(:get, "/face_recognition/view_db")
    end

    # Delete ALL registered faces. This cannot be undone.
    #
    # @return [Hash] API response
    def reset_database
      request(:delete, "/face_recognition/reset_db")
    end

    # Compare two face images (1:1 verification).
    #
    # @param image1 [String, IO] First face image
    # @param image2 [String, IO] Second face image
    # @return [Hash] API response with match result and similarity score
    def validate_faces(image1, image2)
      files = {
        "image1" => prepare_file(image1),
        "image2" => prepare_file(image2)
      }
      request(:post, "/face_recognition/validate_faces", files: files)
    end

    # ==================== Face Analytics ====================

    # Analyze faces for age, gender, and other attributes.
    #
    # @param image [String, IO] Face image to analyze
    # @return [Hash] API response with face analytics
    def analyze_face(image)
      request(:post, "/face_analytics", files: { "face_image" => prepare_file(image) })
    end

    # ==================== Liveness Detection ====================

    # Check if a face is real or a spoof (passive liveness).
    #
    # @param image [String, IO] Face image to check
    # @return [Hash] API response with liveness results
    def check_liveness(image)
      request(:post, "/face_liveness", files: { "face_image" => prepare_file(image) })
    end

    # Request an active liveness challenge.
    #
    # @param difficulty [String] "easy", "medium", or "hard"
    # @return [Hash] API response with job UUID and instructions
    def request_active_liveness(difficulty: "easy")
      request(:post, "/face_liveness_active/request", params: { "difficulty" => difficulty })
    end

    # Submit video for active liveness verification.
    #
    # @param job_uuid [String] Job UUID from request_active_liveness
    # @param video [String, IO] Video file (mp4, webm)
    # @return [Hash] API response with liveness verification results
    def submit_active_liveness(job_uuid, video)
      file_data = prepare_file(video, default_name: "video.mp4")
      request(:post, "/face_liveness_active/submit",
              files: { "video" => file_data },
              params: { "job_uuid" => job_uuid })
    end

    private

    def prepare_file(input, default_name: "image.jpg")
      if input.is_a?(String)
        raise Errno::ENOENT, "File not found: #{input}" unless File.exist?(input)

        { filename: File.basename(input), data: File.binread(input) }
      elsif input.respond_to?(:read)
        name = input.respond_to?(:path) ? File.basename(input.path) : default_name
        { filename: name, data: input.read }
      else
        raise TypeError, "Unsupported input type: #{input.class}. Use a file path (String) or IO object."
      end
    end

    def build_url(path, params = nil)
      url = "#{@base_url}/api/v1#{path}"
      if params && !params.empty?
        query = params.map { |k, v| "#{URI.encode_www_form_component(k)}=#{URI.encode_www_form_component(v)}" }.join("&")
        url = "#{url}?#{query}"
      end
      url
    end

    def build_multipart_body(files, boundary)
      body = +""
      files.each do |field_name, file_info|
        body << "--#{boundary}\r\n"
        body << "Content-Disposition: form-data; name=\"#{field_name}\"; filename=\"#{file_info[:filename]}\"\r\n"
        body << "Content-Type: application/octet-stream\r\n"
        body << "\r\n"
        body << file_info[:data]
        body << "\r\n"
      end
      body << "--#{boundary}--\r\n"
      body
    end

    def request(method, path, files: nil, extra_headers: nil, params: nil)
      uri = URI.parse(build_url(path, params))

      http = Net::HTTP.new(uri.host, uri.port)
      http.use_ssl = uri.scheme == "https"
      http.read_timeout = @timeout
      http.open_timeout = @timeout

      req = case method
            when :get    then Net::HTTP::Get.new(uri)
            when :post   then Net::HTTP::Post.new(uri)
            when :delete then Net::HTTP::Delete.new(uri)
            else raise ArgumentError, "Unsupported HTTP method: #{method}"
            end

      req["x-key-secret"] = @api_key

      if extra_headers
        extra_headers.each { |k, v| req[k] = v }
      end

      if files && !files.empty?
        boundary = "ARSAFace#{SecureRandom.hex(16)}"
        req["Content-Type"] = "multipart/form-data; boundary=#{boundary}"
        req.body = build_multipart_body(files, boundary)
      end

      response = http.request(req)

      data = begin
               JSON.parse(response.body)
             rescue JSON::ParserError
               { "status" => "fail", "message" => response.body }
             end

      status_code = response.code.to_i
      if status_code >= 400
        msg = data["message"] || data["detail"] || response.body
        raise ARSAFaceError.new(status_code, msg, data)
      end

      data
    end
  end
end
