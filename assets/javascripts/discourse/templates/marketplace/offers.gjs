import MarketplaceOfferCenter from "../../components/marketplace-offer-center.gjs";

export default <template>
  <MarketplaceOfferCenter
    @initialResult={{@controller.model.initialResult}}
    @initialRole={{@controller.model.initialRole}}
  />
</template>
