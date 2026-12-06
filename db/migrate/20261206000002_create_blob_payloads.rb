# Blob bytes for the database storage adapter.
class CreateBlobPayloads < ActiveRecord::Migration[8.1]
  def change
    create_table :blob_payloads do |t|
      t.string :storage_key, null: false
      t.binary :data, null: false
      t.timestamps
    end
    add_index :blob_payloads, :storage_key, unique: true
  end
end
