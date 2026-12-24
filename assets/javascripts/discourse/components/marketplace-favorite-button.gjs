import Component from "@glimmer/component";
import { tracked } from "@glimmer/tracking";
import { action } from "@ember/object";
import { service } from "@ember/service";
import { ajax } from "discourse/lib/ajax";
import DButton from "discourse/ui-kit/d-button";
import { i18n } from "discourse-i18n";

export default class MarketplaceFavoriteButton extends Component {
  @service currentUser;

  @tracked favorited;
  @tracked busy = false;
  @tracked errorMessage = null;

  constructor(owner, args) {
    super(owner, args);
    this.favorited = !!args.listing.favorited;
  }

  get label() {
    return i18n(
      this.favorited
        ? "marketplace.favorites.remove"
        : "marketplace.favorites.add"
    );
  }

  @action
  async toggle() {
    if (this.busy) {
      return;
    }

    this.busy = true;
    this.errorMessage = null;
    try {
      const result = await ajax(
        `/marketplace/listings/${this.args.listing.id}/favorite`,
        { type: this.favorited ? "DELETE" : "POST" }
      );
      this.favorited = !!result.favorited;
      this.args.listing.favorited = this.favorited;
      this.args.onChange?.(this.args.listing.id, this.favorited);
    } catch {
      this.errorMessage = i18n("marketplace.favorites.error");
    } finally {
      this.busy = false;
    }
  }

  <template>
    {{#if this.currentUser}}
      <div class="marketplace-favorite-control">
        <DButton
          class="btn-default marketplace-favorite-control__button"
          @action={{this.toggle}}
          @ariaPressed={{this.favorited}}
          @disabled={{this.busy}}
          @icon="heart"
          @isLoading={{this.busy}}
          @translatedLabel={{this.label}}
        />
        {{#if this.errorMessage}}
          <div class="marketplace-favorite-control__error" role="alert">
            {{this.errorMessage}}
          </div>
        {{/if}}
      </div>
    {{/if}}
  </template>
}
