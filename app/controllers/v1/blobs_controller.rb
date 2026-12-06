require "base64"

# HTTP layer only: read the request, call BlobService, turn the result
# (or error) into JSON. It never touches a storage adapter directly.
module V1
  class BlobsController < ApplicationController
    rescue_from BlobService::InvalidInput, with: -> (e) { render_error(:bad_request, e.message) }
    rescue_from BlobService::DuplicateId,  with: -> (e) { render_error(:conflict, e.message) }
    rescue_from BlobService::NotFound,     with: -> (e) { render_error(:not_found, e.message) }
    rescue_from Storage::Error,            with: -> (e) { render_error(:bad_gateway, "storage backend error: #{e.message}") }

    # POST /v1/blobs   {"id": "...", "data": "<base64>"}
    def create
      body = request.request_parameters
      blob = BlobService.new.create(id: body["id"], data: body["data"])
      render json: metadata_json(blob), status: :created
    end

    # GET /v1/blobs/<id>
    def show
      blob, bytes = BlobService.new.find(params[:id])
      render json: metadata_json(blob, data: Base64.strict_encode64(bytes))
    end

    private

    # POST returns this without "data"; GET includes it.
    def metadata_json(blob, data: nil)
      {
        id: blob.blob_id,
        data: data,
        size: blob.size.to_s,                    # the brief shows size as a string
        created_at: blob.created_at.utc.iso8601  # e.g. "2026-12-06T12:00:00Z"
      }.compact
    end
  end
end
