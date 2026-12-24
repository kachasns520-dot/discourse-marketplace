import MarketplaceFavoriteButton from "../../../components/marketplace-favorite-button.gjs";
import MarketplaceListingDetail from "../../../components/marketplace-listing-detail.gjs";
import MarketplaceOfferPanel from "../../../components/marketplace-offer-panel.gjs";

export default <template>
  <div class="marketplace-listing-favorite-bar">
    <MarketplaceFavoriteButton @listing={{@controller.model.listing}} />
  </div>
  <MarketplaceListingDetail
    @listing={{@controller.model.listing}}
    @selectedTransactionId={{@controller.model.selectedTransactionId}}
    @transactions={{@controller.model.transactions}}
    @transactionsPagination={{@controller.model.transactionsPagination}}
  />
  <MarketplaceOfferPanel
    @hasPendingTransaction={{@controller.model.hasPendingTransaction}}
    @listing={{@controller.model.listing}}
  />
</template>
