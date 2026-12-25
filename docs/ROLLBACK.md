# Rolling back

Discourse runs migrations forward-only for destructive DDL. `Migration::SafeMigrate`
refuses to drop tables or columns during a normal deploy, and in the Rails 8.1
environment used here `db:migrate:down` still inverts the original `change`
instead of running a migration's `def down`.

Verified on 2026-12-25 (Discourse 2026.11, Rails 8.1.4.1):

```
$ RAILS_ENV=test bundle exec rake db:migrate:down VERSION=20260827230100
== 20260827230100 Replace...: reverting ==
ActiveRecord::IrreversibleMigration
  remove_index is only reversible if given a :column option.
  .../command_recorder.rb:273:in 'invert_remove_index'
```

So the three migrations that only used `execute` (plus the index swap) cannot be
rolled back with rake. Two options:

## 1. Undo only what 1.0.0 added

Safe to run on a live database; both columns are additive.

```sql
DROP INDEX IF EXISTS idx_marketplace_listings_deleted;
ALTER TABLE marketplace_listings DROP COLUMN IF EXISTS deleted_at;

DROP INDEX IF EXISTS idx_trade_reputation_feedbacks_orphaned;
ALTER TABLE trade_reputation_feedbacks DROP COLUMN IF EXISTS orphaned_at;
```

Removing `deleted_at` makes previously soft-deleted listings visible again;
restore or archive them first if that matters.

## 2. Remove the plugin data completely

Disable `marketplace_enabled` and `trade_reputation_enabled`, remove the plugin
directories, then (irreversible):

```sql
DROP TABLE IF EXISTS trade_reputation_feedbacks;
DROP TABLE IF EXISTS marketplace_offer_events;
DROP TABLE IF EXISTS marketplace_offers;
DROP TABLE IF EXISTS marketplace_favorites;
DROP TABLE IF EXISTS marketplace_listing_field_values;
DROP TABLE IF EXISTS marketplace_category_field_definitions;
DROP TABLE IF EXISTS marketplace_transactions;
DROP TABLE IF EXISTS marketplace_listings;
DROP TABLE IF EXISTS marketplace_categories;
```

Order matters: children before parents (foreign keys are `ON DELETE RESTRICT`
except the offer events / field values / favorites, which cascade).

## The three legacy migrations

| Migration | Why it cannot roll back |
|---|---|
| `20260826032000_create_marketplace_listings` | `execute ADD CONSTRAINT` in `change`; inverse is `DROP TABLE` |
| `20260827230000_add_inventory_to_marketplace_listings` | `execute ADD CONSTRAINT` x2; inverse is 5 × `DROP COLUMN` |
| `20260827230100_replace_marketplace_transactions_listing_unique_index` | `change` starts with `remove_index` by name |

Each now carries an explicit `def down`. It is correct for plain Rails and is
kept for that reason, but it is not what runs under Discourse's migration
policy. Moving the destructive half into `db/post_migrate` is the only way to
make it run on deploy, and post-migrations are not reversible either.
