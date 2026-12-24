# frozen_string_literal: true

class AddDeletedAtToMarketplaceListings < ActiveRecord::Migration[8.0]
  def change
    add_column :marketplace_listings, :deleted_at, :datetime
    add_index :marketplace_listings, %i[deleted_at status], name: "idx_marketplace_listings_deleted"
  end
end
