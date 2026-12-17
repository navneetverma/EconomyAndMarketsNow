import Foundation

/// The latest quote for a stock.
nonisolated public struct StockQuote: Equatable, Sendable {
    public let ticker: String
    public let price: Double
    /// Percent change versus the previous close, when known.
    public let changePercent: Double?
    public let open: Double?
    public let high: Double?
    public let low: Double?
    public let volume: Double?
    public let previousClose: Double?
    /// `true` when the quote is the previous session's close rather than a live snapshot.
    public let isPreviousClose: Bool

    public init(
        ticker: String,
        price: Double,
        changePercent: Double?,
        open: Double?,
        high: Double?,
        low: Double?,
        volume: Double?,
        previousClose: Double?,
        isPreviousClose: Bool
    ) {
        self.ticker = ticker
        self.price = price
        self.changePercent = changePercent
        self.open = open
        self.high = high
        self.low = low
        self.volume = volume
        self.previousClose = previousClose
        self.isPreviousClose = isPreviousClose
    }
}

/// One daily OHLC bar.
nonisolated public struct PriceBar: Identifiable, Equatable, Sendable {
    public var id: Date { date }
    public let date: Date
    public let open: Double
    public let high: Double
    public let low: Double
    public let close: Double
    public let volume: Double?

    public init(date: Date, open: Double, high: Double, low: Double, close: Double, volume: Double?) {
        self.date = date
        self.open = open
        self.high = high
        self.low = low
        self.close = close
        self.volume = volume
    }
}

/// Everything the Stocks screen shows for a ticker.
nonisolated public struct StockDetail: Equatable, Sendable {
    public let quote: StockQuote
    /// Daily bars, newest first.
    public let bars: [PriceBar]
}
