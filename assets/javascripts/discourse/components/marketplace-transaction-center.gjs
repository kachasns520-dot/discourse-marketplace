import Component from "@glimmer/component";
import { tracked } from "@glimmer/tracking";
import { concat, fn, hash } from "@ember/helper";
import { on } from "@ember/modifier";
import { action } from "@ember/object";
import { LinkTo } from "@ember/routing";
import PluginOutlet from "discourse/components/plugin-outlet";
import lazyHash from "discourse/helpers/lazy-hash";
import { ajax } from "discourse/lib/ajax";
import DButton from "discourse/ui-kit/d-button";
import dIcon from "discourse/ui-kit/helpers/d-icon";
import { i18n } from "discourse-i18n";
import { formatDate, formatPrice } from "../lib/marketplace-format.js";
import MarketplaceNav from "./marketplace-nav.gjs";

const ROLES = ["buyer", "seller"];
const STATUSES = ["all", "pending", "completed", "cancelled"];

function relevantDate(transaction) {
  return (
    transaction.completed_at ||
    transaction.cancelled_at ||
    transaction.created_at
  );
}

function toViewModel(transaction) {
  const isBuyer = transaction.role === "buyer";
  const counterparty = isBuyer ? transaction.seller : transaction.buyer;
  const alreadyConfirmed = isBuyer
    ? transaction.buyer_confirmed_at
    : transaction.seller_confirmed_at;

  return {
    transaction,
    id: transaction.id,
    listingId: transaction.listing_id,
    role: transaction.role,
    title: transaction.listing_title_snapshot,
    thumbnailUrl: transaction.listing_thumbnail_url,
    price: formatPrice(
      transaction.price_cents_snapshot,
      transaction.currency_snapshot
    ),
    status: transaction.status,
    counterpartyUsername: counterparty?.username,
    dateLabel: formatDate(relevantDate(transaction)),
    canConfirm: transaction.status === "pending" && !alreadyConfirmed,
    canCancel: transaction.status === "pending",
  };
}

export default class MarketplaceTransactionCenter extends Component {
  @tracked role;
  @tracked status = "all";
  @tracked transactions;
  @tracked hasMore;
  @tracked page;
  @tracked loading = false;
  @tracked errorMessage = null;
  @tracked busyTransactionId = null;

  constructor(owner, args) {
    super(owner, args);
    this.role = args.initialRole || "buyer";
    this.transactions = args.initialResult.transactions;
    this.hasMore = args.initialResult.pagination.has_more;
    this.page = args.initialResult.pagination.page;
  }

  get roleTabs() {
    return ROLES.map((value) => ({
      value,
      label: i18n(`marketplace.transactions.tabs.${value}`),
      active: value === this.role,
    }));
  }

  get statusFilters() {
    return STATUSES.map((value) => ({
      value,
      label:
        value === "all"
          ? i18n("marketplace.transactions.filters.all")
          : i18n(`marketplace.transaction.status.${value}`),
    }));
  }

  get transactionViewModels() {
    return this.transactions.map(toViewModel);
  }

  async fetchTransactions(page) {
    if (this.loading) {
      return;
    }

    this.loading = true;
    this.errorMessage = null;
    try {
      const params = { role: this.role, page };
      if (this.status !== "all") {
        params.status = this.status;
      }

      const result = await ajax("/marketplace/transactions/mine", {
        data: params,
      });

      this.transactions =
        page === 1
          ? result.transactions
          : [...this.transactions, ...result.transactions];
      this.hasMore = result.pagination.has_more;
      this.page = result.pagination.page;
    } catch {
      this.errorMessage = i18n("marketplace.transaction.error");
    } finally {
      this.loading = false;
    }
  }

  @action
  selectTab(role) {
    if (this.role === role || this.loading) {
      return;
    }
    this.role = role;
    this.fetchTransactions(1);
  }

  @action
  selectStatus(event) {
    if (this.loading) {
      return;
    }
    this.status = event.target.value;
    this.fetchTransactions(1);
  }

  @action
  loadMore() {
    if (this.hasMore) {
      this.fetchTransactions(this.page + 1);
    }
  }

  replaceTransaction(updated) {
    this.transactions = this.transactions.map((transaction) =>
      transaction.id === updated.id
        ? { ...transaction, ...updated }
        : transaction
    );
  }

  async runAction(transactionId, callback) {
    if (this.busyTransactionId) {
      return;
    }

    this.busyTransactionId = transactionId;
    this.errorMessage = null;
    try {
      await callback();
    } catch (error) {
      this.errorMessage =
        error.jqXHR?.responseJSON?.errors?.join(", ") ||
        i18n("marketplace.transaction.error");
    } finally {
      this.busyTransactionId = null;
    }
  }

  @action
  confirm(item) {
    this.runAction(item.id, async () => {
      const result = await ajax(
        `/marketplace/transactions/${item.id}/confirm`,
        { type: "POST" }
      );
      this.replaceTransaction(result.transaction);
    });
  }

  @action
  cancelTransaction(item) {
    this.runAction(item.id, async () => {
      const result = await ajax(`/marketplace/transactions/${item.id}/cancel`, {
        type: "POST",
      });
      this.replaceTransaction(result.transaction);
    });
  }

  <template>
    <main class="marketplace-transaction-center marketplace-page">
      <MarketplaceNav />

      <header class="marketplace-page__header">
        <h1>{{i18n "marketplace.transactions.title"}}</h1>
      </header>

      <div class="marketplace-transaction-center__tabs">
        {{#each this.roleTabs as |tab|}}
          <DButton
            class={{concat
              "marketplace-transaction-center__tab"
              (if tab.active " marketplace-transaction-center__tab--active" "")
            }}
            @action={{fn this.selectTab tab.value}}
            @ariaPressed={{tab.active}}
            @disabled={{this.loading}}
            @translatedLabel={{tab.label}}
          />
        {{/each}}
      </div>

      <div class="marketplace-transaction-center__filters">
        <select
          aria-label={{i18n "marketplace.transactions.title"}}
          disabled={{this.loading}}
          {{on "change" this.selectStatus}}
        >
          {{#each this.statusFilters as |filter|}}
            <option value={{filter.value}}>{{filter.label}}</option>
          {{/each}}
        </select>
      </div>

      {{#if this.errorMessage}}
        <div class="marketplace-transaction-center__error" role="alert">
          {{this.errorMessage}}
        </div>
      {{/if}}

      {{#if this.transactionViewModels.length}}
        <div class="marketplace-transaction-center__list">
          {{#each this.transactionViewModels as |item|}}
            <article
              class="marketplace-transaction-center__card"
              data-transaction-id={{item.id}}
            >
              <LinkTo
                class="marketplace-transaction-center__card-link"
                @model={{item.listingId}}
                @query={{hash transaction_id=item.id}}
                @route="marketplace.listing"
              >
                <span class="marketplace-transaction-center__media">
                  {{#if item.thumbnailUrl}}
                    <img
                      alt={{item.title}}
                      class="marketplace-transaction-center__image"
                      loading="lazy"
                      src={{item.thumbnailUrl}}
                    />
                  {{else}}
                    <span class="marketplace-transaction-center__placeholder">
                      {{dIcon "image"}}
                    </span>
                  {{/if}}
                </span>

                <span class="marketplace-transaction-center__body">
                  <span class="marketplace-transaction-center__title">
                    {{item.title}}
                  </span>
                  <span class="marketplace-transaction-center__price">
                    {{item.price}}
                  </span>
                  <span
                    class={{concat
                      "marketplace-transaction-center__status-badge marketplace-transaction-center__status-badge--"
                      item.status
                    }}
                  >
                    {{i18n
                      (concat "marketplace.transaction.status." item.status)
                    }}
                  </span>
                  <span class="marketplace-transaction-center__counterparty">
                    {{#if (eq item.role "buyer")}}
                      {{i18n "marketplace.listing.seller"}}
                      {{item.counterpartyUsername}}
                    {{else}}
                      {{i18n
                        "marketplace.transaction.buyer"
                        username=item.counterpartyUsername
                      }}
                    {{/if}}
                  </span>
                  <span class="marketplace-transaction-center__date">
                    {{item.dateLabel}}
                  </span>
                </span>
              </LinkTo>

              {{#if (eq item.status "pending")}}
                <div class="marketplace-transaction-center__actions">
                  {{#if item.canConfirm}}
                    <DButton
                      class="btn-primary btn-small"
                      @action={{fn this.confirm item}}
                      @disabled={{eq this.busyTransactionId item.id}}
                      @isLoading={{eq this.busyTransactionId item.id}}
                      @label="marketplace.transaction.confirm_button"
                    />
                  {{/if}}
                  {{#if item.canCancel}}
                    <DButton
                      class="btn-small"
                      @action={{fn this.cancelTransaction item}}
                      @disabled={{eq this.busyTransactionId item.id}}
                      @label="marketplace.transaction.cancel_button"
                    />
                  {{/if}}
                </div>
              {{/if}}

              <PluginOutlet
                @defaultGlimmer={{true}}
                @name="marketplace-transaction-after-actions"
                @outletArgs={{lazyHash
                  listing=(hash id=item.listingId title=item.title)
                  transaction=item.transaction
                }}
              />
            </article>
          {{/each}}
        </div>

        {{#if this.hasMore}}
          <div class="marketplace-page__load-more">
            <DButton
              class="marketplace-transaction-center__load-more"
              @action={{this.loadMore}}
              @disabled={{this.loading}}
              @isLoading={{this.loading}}
              @label="marketplace.transaction.load_more"
            />
          </div>
        {{/if}}
      {{else}}
        <div class="marketplace-page__empty" role="status">
          <p class="marketplace-transaction-center__empty">
            {{i18n "marketplace.transactions.empty"}}
          </p>
        </div>
      {{/if}}
    </main>
  </template>
}
