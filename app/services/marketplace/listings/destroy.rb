# frozen_string_literal: true

module Marketplace
  class Listings::Destroy
    include Service::Base

    params do
      attribute :listing_id, :integer

      validates :listing_id,
                presence: true,
                numericality: {
                  only_integer: true,
                  greater_than: 0,
                }
    end

    model :listing
    policy :can_destroy_marketplace_listing

    transaction do
      step :lock_listing
      policy :no_pending_transactions
      step :soft_delete
    end

    private

    def fetch_listing(params:)
      Marketplace::Listing.not_deleted.find_by(id: params.listing_id)
    end

    def can_destroy_marketplace_listing(guardian:, listing:)
      guardian.can_destroy_marketplace_listing?(listing)
    end

    def lock_listing(listing:)
      listing.lock!
    end

    # A listing with an open transaction cannot be deleted: the buyer would be
    # left with a pending row pointing at something invisible. Cancel or
    # complete those first.
    def no_pending_transactions(listing:)
      !Marketplace::Transaction.exists?(
        listing_id: listing.id,
        status: Marketplace::Transaction.statuses[:pending],
      )
    end

    # Soft delete keeps the row for audit and for existing transaction
    # references. `deleted_at` is the only marker; status moves to archived so
    # any stale cache or direct query that ignores the scope still stops
    # showing it as purchasable.
    def soft_delete(listing:)
      now = Time.current
      listing.update!(
        deleted_at: now,
        status: Marketplace::Listing.statuses[:archived],
        closed_at: listing.closed_at || now,
      )
    end
  end
end
