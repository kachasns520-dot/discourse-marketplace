// Locale-aware price and date formatting for Marketplace.
//
// `document.documentElement.lang` is the site locale Discourse renders with
// (for example `zh-CN`), so Intl output follows the site language rather than
// the visitor's browser language. Both helpers fall back to a plain string if
// Intl rejects the currency code or the date.

const FALLBACK_CURRENCY = "USD";

function siteLocale() {
  return document.documentElement.lang || undefined;
}

export function formatPrice(cents, currency) {
  const amount = Number(cents ?? 0) / 100;
  const code = (currency || FALLBACK_CURRENCY).toUpperCase();

  try {
    return new Intl.NumberFormat(siteLocale(), {
      style: "currency",
      currency: code,
    }).format(amount);
  } catch {
    return `${amount.toFixed(2)} ${code}`;
  }
}

export function formatDate(iso, options = { dateStyle: "medium" }) {
  if (!iso) {
    return "";
  }

  const date = new Date(iso);
  if (Number.isNaN(date.getTime())) {
    return "";
  }

  try {
    return new Intl.DateTimeFormat(siteLocale(), options).format(date);
  } catch {
    return date.toLocaleDateString();
  }
}

export function formatDateTime(iso) {
  return formatDate(iso, { dateStyle: "medium", timeStyle: "short" });
}
