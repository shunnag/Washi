import CoreGraphics
import WashiCore

/// 固定レイアウト項目を置く箱の寸法の選び方。画面外の描画・連続スクロール・リーダーが
/// 同じ選び方と既定の寸法を使う(Washi-6ui)。
/// 正の有限でない宣言は WashiCore が寸法として認めない。小さすぎる値と大きすぎる値の扱いは
/// 使う側で違うので、選ぶ処理(`declared`)と直す処理(`sanitized`)を分ける。
enum FixedLayoutViewport {
    /// 宣言が無い、または使えないときの寸法
    static let fallback = CGSize(width: 1200, height: 1600)

    /// 宣言された寸法。device-* の宣言なら描画先の寸法を使う(cooViewer-oxr.50)。
    /// 宣言された値はそのまま返すので、1 未満や巨大な値もありうる。
    static func declared(_ info: FixedLayoutPageInfo?, deviceSize: CGSize?) -> CGSize {
        (info?.viewportIsDeviceSized == true ? deviceSize : info?.viewportSize) ?? fallback
    }

    /// 非有限と 1 未満の辺を、その辺の既定値へ戻す。`maxDimension` を渡すと各辺を抑える。
    static func sanitized(_ size: CGSize, maxDimension: CGFloat = .infinity) -> CGSize {
        func side(_ value: CGFloat, fallback: CGFloat) -> CGFloat {
            value.isFinite && value >= 1 ? min(value, maxDimension) : fallback
        }
        return CGSize(width: side(size.width, fallback: fallback.width),
                      height: side(size.height, fallback: fallback.height))
    }
}
