import Component from "@glimmer/component";
import { service } from "@ember/service";
import DHorizontalOverflowNav from "discourse/ui-kit/d-horizontal-overflow-nav";
import DNavItem from "discourse/ui-kit/d-nav-item";
import { i18n } from "discourse-i18n";

// One compact nav, reused at the top of every top-level Marketplace page.
// DHorizontalOverflowNav is core's mobile-safe scrollable nav shell, so the
// V2 Favorites and Offers destinations stay usable on narrow viewports
// without a separate custom navigation system.
export default class MarketplaceNav extends Component {
  @service currentUser;

  <template>
    <DHorizontalOverflowNav
      class="marketplace-nav"
      @ariaLabel={{i18n "marketplace.nav.aria_label"}}
    >
      <DNavItem
        @icon="tag"
        @label="marketplace.title"
        @route="marketplace.index"
      />
      {{#if this.currentUser}}
        <DNavItem
          @icon="plus"
          @label="marketplace.new_listing"
          @route="marketplace.new"
        />
        <DNavItem
          @icon="list"
          @label="marketplace.my_listings"
          @route="marketplace.mine"
        />
        <DNavItem
          @icon="heart"
          @label="marketplace.favorites.title"
          @route="marketplace.favorites"
        />
        <DNavItem
          @icon="handshake"
          @label="marketplace.offers.title"
          @route="marketplace.offers"
        />
        <DNavItem
          @icon="right-left"
          @label="marketplace.my_transactions"
          @route="marketplace.transactions"
        />
      {{/if}}
    </DHorizontalOverflowNav>
  </template>
}
