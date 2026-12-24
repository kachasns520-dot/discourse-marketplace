import Component from "@glimmer/component";
import { tracked } from "@glimmer/tracking";
import { concat } from "@ember/helper";
import { action } from "@ember/object";
import { LinkTo } from "@ember/routing";
import { service } from "@ember/service";
import { ajax } from "discourse/lib/ajax";
import DButton from "discourse/ui-kit/d-button";
import dIcon from "discourse/ui-kit/helpers/d-icon";
import { i18n } from "discourse-i18n";
import { formatPrice } from "../lib/marketplace-format.js";

export default class MarketplaceListingCard extends Component {
  @service currentUser;
  @service composer;

  @tracked favorited;
  @tracked favoriteBusy = false;
  @tracked favoriteError = null;

  constructor(owner, args) {
    super(owner, args);
    this.favorited = !!args.listing.favorited;
  }

  get listing() {
    return this.args.listing;
  }

  get isSeller() {
    return !!(
      this.currentUser &&
      this.listing.seller &&
      this.currentUser.id === this.listing.seller.id
    );
  }

  get canBuy() {
    return !!this.currentUser && !this.isSeller && !!this.listing.purchasable;
  }

  get canMessageSeller() {
    return !!this.currentUser && !this.isSeller && this.listing.seller;
  }

  get formattedPrice() {
    return formatPrice(this.listing.price_cents, this.listing.currency);
  }

  get statusLabel() {
    return i18n(`marketplace.listing.status.${this.listing.status}`);
  }

  get favoriteLabel() {
    return i18n(
      this.favorited
        ? "marketplace.favorites.remove"
        : "marketplace.favorites.add"
    );
  }

  get sellerAvatarUrl() {
    return this.listing.seller?.avatar_template?.replace("{size}", "32");
  }

  get availabilityLabel() {
    if (this.listing.status !== "active") {
      return null;
    }
    if (this.listing.expired) {
      return i18n("marketplace.listing.expires.expired");
    }
    if (this.listing.inventory_mode === "unlimited") {
      return i18n("marketplace.listing.stock.unlimited");
    }
    if (this.listing.inventory_mode === "finite") {
      return this.listing.stock_available > 0
        ? i18n("marketplace.listing.stock.remaining", {
            count: this.listing.stock_available,
          })
        : i18n("marketplace.listing.stock.out_of_stock");
    }
    return null;
  }

  @action
  messageSeller() {
    this.composer.openNewMessage({
      recipients: this.listing.seller.username,
      title: i18n("marketplace.listing.message_seller_subject", {
        listing_title: this.listing.title,
      }),
    });
  }

  @action
  async toggleFavorite() {
    if (this.favoriteBusy) {
      return;
    }

    this.favoriteBusy = true;
    this.favoriteError = null;
    try {
      const result = await ajax(
        `/marketplace/listings/${this.listing.id}/favorite`,
        { type: this.favorited ? "DELETE" : "POST" }
      );
      this.favorited = !!result.favorited;
      this.listing.favorited = this.favorited;
      this.args.onFavoriteChange?.(this.listing.id, this.favorited);
    } catch {
      this.favoriteError = i18n("marketplace.favorites.error");
    } finally {
      this.favoriteBusy = false;
    }
  }

  <template>
    <article class="marketplace-listing-card">
      <LinkTo
        class="marketplace-listing-card__media-link"
        @model={{this.listing.id}}
        @route="marketplace.listing"
      >
        <span class="marketplace-listing-card__media">
          {{#if this.listing.thumbnail_url}}
            <img
              alt={{this.listing.title}}
              class="marketplace-listing-card__image"
              loading="lazy"
              src={{this.listing.thumbnail_url}}
            />
          {{else}}
            <span class="marketplace-listing-card__placeholder">
              {{dIcon "image"}}
            </span>
          {{/if}}
        </span>

        <span class="marketplace-listing-card__body">
          <span class="marketplace-listing-card__meta">
            {{#if this.listing.category}}
              <span class="marketplace-listing-card__category-badge">
                {{this.listing.category.name}}
              </span>
            {{/if}}
            <span
              class={{concat
                "marketplace-listing-card__status-badge marketplace-listing-card__status-badge--"
                this.listing.status
              }}
            >{{this.statusLabel}}</span>
          </span>

          <span
            class="marketplace-listing-card__title"
          >{{this.listing.title}}</span>
          <span
            class="marketplace-listing-card__price"
          >{{this.formattedPrice}}</span>
          {{#if this.availabilityLabel}}
            <span class="marketplace-listing-card__availability">
              {{this.availabilityLabel}}
            </span>
          {{/if}}
          {{#if this.listing.seller}}
            <span class="marketplace-listing-card__seller">
              {{#if this.sellerAvatarUrl}}
                <img
                  alt=""
                  class="marketplace-listing-card__seller-avatar"
                  height="24"
                  loading="lazy"
                  src={{this.sellerAvatarUrl}}
                  width="24"
                />
              {{/if}}
              <span class="marketplace-listing-card__seller-label">{{i18n
                  "marketplace.listing.seller"
                }}</span>
              <span class="marketplace-listing-card__seller-username">
                {{this.listing.seller.username}}
              </span>
            </span>
          {{/if}}
        </span>
      </LinkTo>

      <div class="marketplace-listing-card__actions">
        {{#if this.currentUser}}
          <DButton
            class="btn-default btn-small marketplace-listing-card__favorite"
            @action={{this.toggleFavorite}}
            @ariaPressed={{this.favorited}}
            @disabled={{this.favoriteBusy}}
            @icon="heart"
            @isLoading={{this.favoriteBusy}}
            @translatedLabel={{this.favoriteLabel}}
          />
        {{/if}}

        {{#if this.listing.seller}}
          <LinkTo
            class="btn btn-default btn-small marketplace-listing-card__storefront"
            @model={{this.listing.seller.username}}
            @route="marketplace.seller"
          >
            {{i18n "marketplace.storefront.view_storefront"}}
          </LinkTo>
        {{/if}}

        {{#if this.isSeller}}
          <LinkTo
            class="btn btn-default btn-small marketplace-listing-card__edit"
            @model={{this.listing.id}}
            @route="marketplace.listing.edit"
          >
            {{i18n "marketplace.listing.edit_button"}}
          </LinkTo>
        {{else}}
          {{#if this.canMessageSeller}}
            <DButton
              class="btn-default btn-small marketplace-listing-card__message"
              @action={{this.messageSeller}}
              @label="marketplace.listing.message_seller_button"
            />
          {{/if}}
          {{#if this.canBuy}}
            <LinkTo
              class="btn btn-primary btn-small marketplace-listing-card__buy"
              @model={{this.listing.id}}
              @route="marketplace.listing"
            >
              {{i18n "marketplace.listing.buy_button"}}
            </LinkTo>
          {{/if}}
        {{/if}}
      </div>
      {{#if this.favoriteError}}
        <div class="marketplace-listing-card__favorite-error" role="alert">
          {{this.favoriteError}}
        </div>
      {{/if}}
    </article>
  </template>
}
