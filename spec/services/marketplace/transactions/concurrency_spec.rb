# frozen_string_literal: true

# Ten simultaneous buyers against the last remaining unit. The two-thread case
# lives in create_spec; this one is the "many buyers, one unit" shape that the
# row lock + compare-and-set reserve is supposed to survive.
#
# Needs a test DB pool larger than the thread count; the dev database.yml test
# pool is raised to 15 for this suite (CI sets its own).
describe Marketplace::Transactions do
  fab!(:seller) { Fabricate(:user, trust_level: TrustLevel[1]) }
  fab!(:category, :marketplace_category)

  def build_finite_listing(stock_quantity: 1)
    Fabricate(
      :marketplace_listing,
      seller: seller,
      category: category,
      status: Marketplace::Listing.statuses[:active],
      inventory_mode: Marketplace::Listing.inventory_modes[:finite],
      stock_quantity: stock_quantity,
      stock_reserved: 0,
      stock_sold: 0,
      published_at: Time.current,
    )
  end

  def run_together(count)
    ready = Queue.new
    start = Queue.new
    results = Array.new(count)

    threads =
      count.times.map do |index|
        Thread.new do
          ready << true
          start.pop
          begin
            results[index] = yield(index)
          rescue => e
            results[index] = e
          end
        end
      end

    count.times { ready.pop }
    count.times { start << true }
    threads.each(&:join)
    results
  end

  it "lets exactly one of ten buyers reserve the last unit" do
    thread_count = 10
    listing = build_finite_listing
    buyers = Array.new(thread_count) { Fabricate(:user, trust_level: TrustLevel[1]) }

    results =
      run_together(thread_count) do |index|
        Marketplace::Transactions::Create.call(
          guardian: Guardian.new(buyers[index]),
          params: {
            listing_id: listing.id,
          },
        )
      end

    expect(results.grep(Exception)).to be_empty

    successes = results.select(&:success?)
    unavailable = results.count { |result| result[:listing_unavailable] }

    expect(successes.length).to eq(1)
    expect(unavailable).to eq(thread_count - 1)
    expect(listing.reload.stock_reserved).to eq(1)
    expect(Marketplace::Transaction.where(listing_id: listing.id).count).to eq(1)
  end

  it "keeps one completed row when ten confirmations race" do
    thread_count = 10
    listing = build_finite_listing
    buyer = Fabricate(:user, trust_level: TrustLevel[1])

    transaction =
      Marketplace::Transactions::Create.call(
        guardian: Guardian.new(buyer),
        params: {
          listing_id: listing.id,
        },
      )[
        :transaction
      ]

    results =
      run_together(thread_count) do |index|
        user = index.even? ? buyer : seller
        Marketplace::Transactions::Confirm.call(
          guardian: Guardian.new(user),
          params: {
            transaction_id: transaction.id,
          },
        )
      end

    expect(results.grep(Exception)).to be_empty
    expect(results.all?(&:success?)).to eq(true)
    expect(transaction.reload.status).to eq("completed")
    expect(listing.reload.stock_reserved).to eq(0)
    expect(listing.stock_sold).to eq(1)
  end
end
