Rails.application.routes.draw do
  get "up" => "rails/health#show", as: :rails_health_check

  namespace :v1 do
    post "blobs", to: "blobs#create"
    # "*id" is a glob: it captures everything after /v1/blobs/, including
    # slashes. format: false stops Rails from treating ".png" as a response format.
    get "blobs/*id", to: "blobs#show", format: false
  end
end
