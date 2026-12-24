import MarketplaceMyListings from "../../components/marketplace-my-listings.gjs";

export default <template>
  <MarketplaceMyListings
    @initialListingsResult={{@controller.model.listingsResult}}
  />
</template>
