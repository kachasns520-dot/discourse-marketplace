import Component from "@glimmer/component";
import { tracked } from "@glimmer/tracking";
import { action } from "@ember/object";
import { LinkTo } from "@ember/routing";
import { ajax } from "discourse/lib/ajax";
import { popupAjaxError } from "discourse/lib/ajax-error";
import DButton from "discourse/ui-kit/d-button";
import { i18n } from "discourse-i18n";
import MarketplaceListingCard from "./marketplace-listing-card.gjs";
import MarketplaceNav from "./marketplace-nav.gjs";

export default class MarketplaceSellerStorefront extends Component {
  @tracked listings;
  @tracked pagination;
  @tracked loading = false;

  constructor(owner, args) {
    super(owner, args);
    this.listings = args.initialResult.listings;
    this.pagination = args.initialResult.pagination;
  }

  get seller() {
    return this.args.initialResult.seller;
  }

  get displayName() {
    return this.seller.name || this.seller.username;
  }

  get avatarUrl() {
    return this.seller.avatar_template?.replace("{size}", "144");
  }

  get profileUrl() {
    return `/u/${encodeURIComponent(this.seller.username)}`;
  }

  @action
  async loadMore() {
    if (this.loading || !this.pagination.has_more) {
      return;
    }

    this.loading = true;
    try {
      const result = await ajax(
        `/marketplace/sellers/${encodeURIComponent(this.seller.username)}.json`,
        {
          data: {
            page: this.pagination.page + 1,
            per_page: this.pagination.per_page,
          },
        }
      );
      const ids = new Set(this.listings.map((listing) => listing.id));
      this.listings = [
        ...this.listings,
        ...result.listings.filter((listing) => !ids.has(listing.id)),
      ];
      this.pagination = result.pagination;
    } catch (error) {
      popupAjaxError(error);
    } finally {
      this.loading = false;
    }
  }

  <template>
    <main
      class="marketplace-storefront marketplace-page"
      data-seller-username={{this.seller.username}}
    >
      <MarketplaceNav />

      <LinkTo class="marketplace-storefront__back" @route="marketplace.index">
        {{i18n "marketplace.storefront.back"}}
      </LinkTo>

      <section class="marketplace-storefront__hero">
        {{#if this.avatarUrl}}
          <img
            alt={{this.displayName}}
            class="marketplace-storefront__avatar"
            height="144"
            src={{this.avatarUrl}}
            width="144"
          />
        {{/if}}

        <div class="marketplace-storefront__identity">
          <span class="marketplace-storefront__eyebrow">
            {{i18n "marketplace.storefront.eyebrow"}}
          </span>
          <h1 class="marketplace-storefront__name">{{this.displayName}}</h1>
          <span
            class="marketplace-storefront__username"
          >@{{this.seller.username}}</span>
        </div>

        <a
          class="btn btn-default marketplace-storefront__profile-link"
          href={{this.profileUrl}}
        >
          {{i18n "marketplace.storefront.view_profile"}}
        </a>
      </section>

      <section class="marketplace-storefront__listings">
        <div class="marketplace-storefront__heading-row">
          <h2>{{i18n "marketplace.storefront.listings_title"}}</h2>
        </div>

        {{#if this.listings.length}}
          <div class="marketplace-listings-grid marketplace-storefront__grid">
            {{#each this.listings as |listing|}}
              <MarketplaceListingCard @listing={{listing}} />
            {{/each}}
          </div>

          {{#if this.pagination.has_more}}
            <div class="marketplace-page__load-more">
              <DButton
                class="marketplace-storefront__load-more"
                @action={{this.loadMore}}
                @disabled={{this.loading}}
                @isLoading={{this.loading}}
                @label="marketplace.storefront.load_more"
              />
            </div>
          {{/if}}
        {{else}}
          <div class="marketplace-page__empty" role="status">
            <p class="marketplace-storefront__empty">
              {{i18n "marketplace.storefront.empty"}}
            </p>
          </div>
        {{/if}}
      </section>
    </main>
  </template>
}
