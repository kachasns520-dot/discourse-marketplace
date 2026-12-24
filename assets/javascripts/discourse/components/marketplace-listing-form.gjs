import Component from "@glimmer/component";
import { tracked } from "@glimmer/tracking";
import { Textarea } from "@ember/component";
import { concat, fn } from "@ember/helper";
import { on } from "@ember/modifier";
import { action } from "@ember/object";
import { getOwner } from "@ember/owner";
import didInsert from "@ember/render-modifiers/modifiers/did-insert";
import { service } from "@ember/service";
import { ajax } from "discourse/lib/ajax";
import { getUploadMarkdown } from "discourse/lib/uploads";
import UppyUpload from "discourse/lib/uppy/uppy-upload";
import DButton from "discourse/ui-kit/d-button";
import { i18n } from "discourse-i18n";
import MarketplaceNav from "./marketplace-nav.gjs";

function isoToDatetimeLocal(iso) {
  if (!iso) {
    return "";
  }
  const date = new Date(iso);
  const pad = (n) => String(n).padStart(2, "0");
  return `${date.getFullYear()}-${pad(date.getMonth() + 1)}-${pad(
    date.getDate()
  )}T${pad(date.getHours())}:${pad(date.getMinutes())}`;
}

function datetimeLocalToIso(value) {
  if (!value) {
    return null;
  }
  const date = new Date(value);
  return isNaN(date) ? null : date.toISOString();
}

export default class MarketplaceListingForm extends Component {
  @service router;
  @service siteSettings;

  @tracked title = this.args.listing?.title ?? "";
  @tracked raw = this.args.listing?.raw ?? "";
  @tracked categoryId = this.args.listing?.category_id ?? "";
  @tracked
  price = this.args.listing?.price_cents
    ? (this.args.listing.price_cents / 100).toFixed(2)
    : "";
  @tracked
  currency =
    this.args.listing?.currency ??
    this.siteSettings.marketplace_allowed_currencies.split("|")[0];
  @tracked inventoryMode = this.args.listing?.inventory_mode ?? "single";
  @tracked stockQuantity = this.args.listing?.stock_quantity ?? "";
  @tracked expiresAt = isoToDatetimeLocal(this.args.listing?.expires_at);
  @tracked customFields = { ...this.initialCustomFields };
  @tracked saving = false;
  @tracked errorMessage = null;
  initialCategoryId = this.args.listing?.category_id ?? "";
  initialCustomFields = Object.fromEntries(
    (this.args.listing?.custom_fields ?? []).map((field) => [
      field.key,
      field.type === "boolean" ? field.value === "true" : field.value,
    ])
  );

  uppyUpload = new UppyUpload(getOwner(this), {
    id: "marketplace-listing-upload",
    type: "composer",
    uploadDone: this.uploadDone,
  });

  get currencies() {
    return this.siteSettings.marketplace_allowed_currencies.split("|");
  }

  get isEdit() {
    return !!this.args.listing;
  }

  get isFinite() {
    return this.inventoryMode === "finite";
  }

  get uploading() {
    return this.uppyUpload.uploading || this.uppyUpload.processing;
  }

  get selectedCategory() {
    return this.args.categories.find(
      (category) => category.id === Number(this.categoryId)
    );
  }

  get customFieldsForForm() {
    return (this.selectedCategory?.field_definitions ?? []).map((field) => ({
      ...field,
      value:
        this.customFields[field.key] ?? (field.type === "boolean" ? false : ""),
    }));
  }

  get customFieldPayload() {
    return Object.fromEntries(
      this.customFieldsForForm.map((field) => [field.key, field.value])
    );
  }

  get uploadButtonLabel() {
    return this.uploading
      ? "marketplace.form.upload_uploading"
      : "marketplace.form.upload_button";
  }

  get submitButtonLabel() {
    return this.isEdit
      ? "marketplace.form.submit_save"
      : "marketplace.form.submit_create";
  }

  @action
  updateTitle(event) {
    this.title = event.target.value;
  }

  @action
  updateRaw(event) {
    this.raw = event.target.value;
  }

  @action
  pickUpload() {
    this.uppyUpload.openPicker();
  }

  @action
  uploadDone(upload) {
    const markdown = getUploadMarkdown(upload);
    this.raw = this.raw ? `${this.raw}\n${markdown}` : markdown;
  }

  @action
  updateCategoryId(event) {
    this.categoryId = event.target.value ? Number(event.target.value) : "";
    this.customFields =
      this.categoryId === this.initialCategoryId
        ? { ...this.initialCustomFields }
        : {};
  }

  @action
  updateCustomField(field, event) {
    const value =
      field.type === "boolean" ? event.target.checked : event.target.value;
    this.customFields = { ...this.customFields, [field.key]: value };
  }

  @action
  updatePrice(event) {
    this.price = event.target.value;
  }

  @action
  updateCurrency(event) {
    this.currency = event.target.value;
  }

  @action
  updateInventoryMode(event) {
    this.inventoryMode = event.target.value;
  }

  @action
  updateStockQuantity(event) {
    this.stockQuantity = event.target.value;
  }

  @action
  updateExpiresAt(event) {
    this.expiresAt = event.target.value;
  }

  @action
  async submit(event) {
    event.preventDefault();
    if (this.saving) {
      return;
    }

    this.saving = true;
    this.errorMessage = null;

    const data = {
      title: this.title,
      raw: this.raw,
      category_id: this.categoryId,
      price_cents: Math.round(parseFloat(this.price || "0") * 100),
      currency: this.currency,
      inventory_mode: this.inventoryMode,
      stock_quantity: this.isFinite ? this.stockQuantity : null,
      expires_at: datetimeLocalToIso(this.expiresAt),
      custom_fields: this.customFieldPayload,
    };

    try {
      const result = this.isEdit
        ? await ajax(`/marketplace/listings/${this.args.listing.id}`, {
            type: "PUT",
            data,
          })
        : await ajax("/marketplace/listings", { type: "POST", data });

      this.router.transitionTo("marketplace.listing", result.listing.id);
    } catch (error) {
      this.errorMessage =
        error.jqXHR?.responseJSON?.errors?.join(", ") ||
        i18n("marketplace.form.error");
    } finally {
      this.saving = false;
    }
  }

  <template>
    <MarketplaceNav />

    <form class="marketplace-listing-form" {{on "submit" this.submit}}>
      <h1 class="marketplace-listing-form__heading">
        {{#if this.isEdit}}
          {{i18n "marketplace.form.edit_title"}}
        {{else}}
          {{i18n "marketplace.form.new_title"}}
        {{/if}}
      </h1>

      {{#if this.errorMessage}}
        <div class="marketplace-listing-form__error" role="alert">
          {{this.errorMessage}}
        </div>
      {{/if}}

      <div class="marketplace-listing-form__field">
        <label for="marketplace-listing-title">{{i18n
            "marketplace.form.title_label"
          }}</label>
        <input
          id="marketplace-listing-title"
          type="text"
          value={{this.title}}
          {{on "input" this.updateTitle}}
        />
      </div>

      <div class="marketplace-listing-form__field">
        <label for="marketplace-listing-description">{{i18n
            "marketplace.form.description_label"
          }}</label>
        <Textarea
          class="marketplace-listing-form__description"
          id="marketplace-listing-description"
          rows="8"
          @value={{this.raw}}
          {{on "input" this.updateRaw}}
        />
      </div>

      <div
        class="marketplace-listing-form__field marketplace-listing-form__upload"
      >
        <input
          class="marketplace-listing-form__upload-input hidden-upload-field"
          disabled={{this.uploading}}
          type="file"
          {{didInsert this.uppyUpload.setup}}
        />
        <DButton
          class="btn-default marketplace-listing-form__upload-button"
          @action={{this.pickUpload}}
          @disabled={{this.uploading}}
          @icon="upload"
          @isLoading={{this.uploading}}
          @label={{this.uploadButtonLabel}}
        />
        {{#if this.uploading}}
          <span class="marketplace-listing-form__upload-progress" role="status">
            {{this.uppyUpload.uploadProgress}}%
          </span>
        {{/if}}
      </div>

      <div class="marketplace-listing-form__field">
        <label for="marketplace-listing-category">{{i18n
            "marketplace.form.category_label"
          }}</label>
        <select
          class="marketplace-listing-form__category"
          id="marketplace-listing-category"
          {{on "change" this.updateCategoryId}}
        >
          <option value="">{{i18n
              "marketplace.form.category_placeholder"
            }}</option>
          {{#each @categories as |category|}}
            <option
              selected={{eq category.id this.categoryId}}
              value={{category.id}}
            >{{category.name}}</option>
          {{/each}}
        </select>
      </div>

      {{#if this.customFieldsForForm.length}}
        <section class="marketplace-listing-form__structured-fields">
          <h2>{{i18n "marketplace.form.structured_fields_heading"}}</h2>
          <div class="marketplace-listing-form__structured-grid">
            {{#each this.customFieldsForForm as |field|}}
              <div
                class="marketplace-listing-form__field marketplace-listing-form__custom-field"
                data-field-key={{field.key}}
              >
                {{#if (eq field.type "boolean")}}
                  <label class="marketplace-listing-form__boolean-label">
                    <input
                      checked={{field.value}}
                      type="checkbox"
                      {{on "change" (fn this.updateCustomField field)}}
                    />
                    <span>
                      {{field.label}}
                      {{#if field.required}}<span
                          aria-hidden="true"
                          class="marketplace-listing-form__required"
                        >*</span>{{/if}}
                    </span>
                  </label>
                {{else}}
                  <label for={{concat "marketplace-field-" field.key}}>
                    {{field.label}}
                    {{#if field.required}}<span
                        aria-hidden="true"
                        class="marketplace-listing-form__required"
                      >*</span>{{/if}}
                  </label>

                  {{#if (eq field.type "textarea")}}
                    <Textarea
                      id={{concat "marketplace-field-" field.key}}
                      maxlength="5000"
                      placeholder={{field.placeholder}}
                      required={{field.required}}
                      rows="4"
                      @value={{field.value}}
                      {{on "input" (fn this.updateCustomField field)}}
                    />
                  {{else if (eq field.type "select")}}
                    <select
                      id={{concat "marketplace-field-" field.key}}
                      required={{field.required}}
                      {{on "change" (fn this.updateCustomField field)}}
                    >
                      <option value="">{{i18n
                          "marketplace.form.select_placeholder"
                        }}</option>
                      {{#each field.choices as |choice|}}
                        <option
                          selected={{eq choice.value field.value}}
                          value={{choice.value}}
                        >{{choice.label}}</option>
                      {{/each}}
                    </select>
                  {{else}}
                    <input
                      id={{concat "marketplace-field-" field.key}}
                      maxlength={{if (eq field.type "text") "255"}}
                      placeholder={{field.placeholder}}
                      required={{field.required}}
                      step={{if (eq field.type "integer") "1"}}
                      type={{if (eq field.type "integer") "number" "text"}}
                      value={{field.value}}
                      {{on "input" (fn this.updateCustomField field)}}
                    />
                  {{/if}}
                {{/if}}

                {{#if field.help_text}}
                  <span
                    class="marketplace-listing-form__hint"
                  >{{field.help_text}}</span>
                {{/if}}
              </div>
            {{/each}}
          </div>
        </section>
      {{/if}}

      <div class="marketplace-listing-form__row">
        <div
          class="marketplace-listing-form__field marketplace-listing-form__price-field"
        >
          <label for="marketplace-listing-price">{{i18n
              "marketplace.form.price_label"
            }}</label>
          <input
            id="marketplace-listing-price"
            min="0"
            step="0.01"
            type="number"
            value={{this.price}}
            {{on "input" this.updatePrice}}
          />
        </div>

        <div
          class="marketplace-listing-form__field marketplace-listing-form__currency-field"
        >
          <label for="marketplace-listing-currency">{{i18n
              "marketplace.form.currency_label"
            }}</label>
          <select
            id="marketplace-listing-currency"
            {{on "change" this.updateCurrency}}
          >
            {{#each this.currencies as |currencyCode|}}
              <option
                selected={{eq currencyCode this.currency}}
                value={{currencyCode}}
              >{{currencyCode}}</option>
            {{/each}}
          </select>
        </div>
      </div>

      <div class="marketplace-listing-form__field">
        <label for="marketplace-listing-inventory-mode">{{i18n
            "marketplace.form.inventory_mode_label"
          }}</label>
        <select
          class="marketplace-listing-form__inventory-mode"
          id="marketplace-listing-inventory-mode"
          {{on "change" this.updateInventoryMode}}
        >
          <option selected={{eq this.inventoryMode "single"}} value="single">
            {{i18n "marketplace.form.inventory_mode_single"}}
          </option>
          <option selected={{eq this.inventoryMode "finite"}} value="finite">
            {{i18n "marketplace.form.inventory_mode_finite"}}
          </option>
          <option
            selected={{eq this.inventoryMode "unlimited"}}
            value="unlimited"
          >
            {{i18n "marketplace.form.inventory_mode_unlimited"}}
          </option>
        </select>
      </div>

      {{#if this.isFinite}}
        <div
          class="marketplace-listing-form__field marketplace-listing-form__stock-field"
        >
          <label for="marketplace-listing-stock">{{i18n
              "marketplace.form.stock_quantity_label"
            }}</label>
          <input
            id="marketplace-listing-stock"
            min="1"
            step="1"
            type="number"
            value={{this.stockQuantity}}
            {{on "input" this.updateStockQuantity}}
          />
        </div>
      {{/if}}

      <div
        class="marketplace-listing-form__field marketplace-listing-form__expires-field"
      >
        <label for="marketplace-listing-expires-at">{{i18n
            "marketplace.form.expires_at_label"
          }}</label>
        <input
          id="marketplace-listing-expires-at"
          type="datetime-local"
          value={{this.expiresAt}}
          {{on "input" this.updateExpiresAt}}
        />
        <span class="marketplace-listing-form__hint">
          {{i18n "marketplace.form.expires_at_hint"}}
        </span>
      </div>

      <div class="marketplace-listing-form__actions">
        <DButton
          class="btn-primary"
          @disabled={{this.saving}}
          @isLoading={{this.saving}}
          @label={{this.submitButtonLabel}}
          @type="submit"
        />
      </div>
    </form>
  </template>
}
