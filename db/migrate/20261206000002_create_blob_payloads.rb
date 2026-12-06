# Used only by the database storage adapter: holds the raw bytes,
# separate from the metadata table.
class CreateBlobPayloads < ActiveRecord::Migration[8.1]
  def change
    create_table :blob_payloads do |t|
      t.string :storage_key, null: false
      t.binary :data, null: false             # PostgreSQL "bytea"
      t.timestamps
    end
    add_index :blob_payloads, :storage_key, unique: true
  end
end
