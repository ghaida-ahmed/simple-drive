namespace :s3 do
  desc "Create the S3/MinIO bucket named in S3_BUCKET"
  task create_bucket: :environment do
    adapter = Storage.build("s3")
    adapter.create_bucket
    puts "Bucket #{ENV['S3_BUCKET']} is ready at #{ENV['S3_ENDPOINT']}"
  end
end
