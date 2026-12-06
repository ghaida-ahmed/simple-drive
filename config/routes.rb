Rails.application.routes.draw do
  namespace :v1 do
    post "blobs", to: "blobs#create"
    # "*id" captures the rest of the path, including slashes.
    # format: false keeps Rails from treating ".png" as a response format.
    get "blobs/*id", to: "blobs#show", format: false
  end
end
