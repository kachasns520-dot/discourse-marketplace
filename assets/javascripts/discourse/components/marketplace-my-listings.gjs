import Component from "@glimmer/component";
import { tracked } from "@glimmer/tracking";
import { action } from "@ember/object";
import { ajax } from "discourse/lib/ajax";
import { popupAjaxError } from "discourse/lib/ajax-error";
import DButton from "discourse/ui-kit/d-button";
import { i18n } from "discourse-i18n";
import MarketplaceListingCard from "./marketplace-listing-card.gjs";
import MarketplaceNav from "./marketplace-nav.gjs";

export default class MarketplaceMyListings extends Component {
  @tracked listings;
  @tracked hasMore;
  @tracked page;
  @tracked loading = false;

  constructor(owner, args) {
    super(owner, args);
    this.listings = args.initialListingsResult.listings;
    this.hasMore = args.initialListingsResult.pagination.has_more;
    this.page = args.initialListingsResult.pagination.page;
  }

  async fetchListings(page) {
    if (this.loading) {
      return;
    }

    this.loading = true;
    try {
      const result = await ajax("/marketplace/listings/mine", {
        data: { page },
      });

      this.listings =
        page === 1 ? result.listings : [...this.listings, ...result.listings];
      this.hasMore = result.pagination.has_more;
      this.page = result.pagination.page;
    } catch (error) {
      popupAjaxError(error);
    } finally {
      this.loading = false;
    }
  }

  @action
  loadMore() {
    this.fetchListings(this.page + 1);
  }

  <template>
    <main class="marketplace-my-listings marketplace-page">
      <MarketplaceNav />

      <header class="marketplace-page__header">
        <h1>{{i18n "marketplace.mine.title"}}</h1>
      </header>

      {{#if this.listings.length}}
        <div class="marketplace-listings-grid">
          {{#each this.listings as |listing|}}
            <MarketplaceListingCard @listing={{listing}} />
          {{/each}}
        </div>

        {{#if this.hasMore}}
          <div class="marketplace-page__load-more">
            <DButton
              class="marketplace-my-listings__load-more"
              @action={{this.loadMore}}
              @disabled={{this.loading}}
              @isLoading={{this.loading}}
              @label="marketplace.mine.load_more"
            />
          </div>
        {{/if}}
      {{else}}
        <div class="marketplace-page__empty" role="status">
          <p class="marketplace-my-listings__empty">{{i18n
              "marketplace.mine.empty"
            }}</p>
        </div>
      {{/if}}
    </main>
  </template>
}
