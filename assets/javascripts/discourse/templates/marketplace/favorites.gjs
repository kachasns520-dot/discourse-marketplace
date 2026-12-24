import MarketplaceFavorites from "../../components/marketplace-favorites.gjs";

export default <template>
  <MarketplaceFavorites
    @initialListingsResult={{@controller.model.listingsResult}}
  />
</template>
