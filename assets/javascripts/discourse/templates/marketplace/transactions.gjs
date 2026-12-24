import MarketplaceTransactionCenter from "../../components/marketplace-transaction-center.gjs";

export default <template>
  <MarketplaceTransactionCenter
    @initialResult={{@controller.model.initialResult}}
    @initialRole={{@controller.model.initialRole}}
  />
</template>
