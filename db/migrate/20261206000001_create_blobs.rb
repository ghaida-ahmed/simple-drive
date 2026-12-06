# Metadata only. The file bytes never live in this table.
class CreateBlobs < ActiveRecord::Migration[8.1]
  def change
    create_table :blobs do |t|
      t.string :blob_id, null: false          # the client's opaque "id"
      t.bigint :size, null: false             # decoded size in bytes
      t.string :storage_backend, null: false  # which adapter stored it (local/database/s3)
      t.timestamps
    end
    add_index :blobs, :blob_id, unique: true  # the database enforces "unique id"
  end
end
