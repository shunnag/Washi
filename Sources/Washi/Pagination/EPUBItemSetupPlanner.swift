import Foundation

/// 画面外の所有者(census とサムネイル)が、1 つの基底 setup JSON から、spine 項目ごとの
/// setup JSON と WebView の寸法を導く(Washi-6ui)。
///
/// 計算の規則は EPUBScreenMetrics.setupPlan が持つ。ここは項目の宣言(spread・flow・
/// 全面に置くか)を集めて当て、同じ組み合わせの結果を使い回す。基底 JSON は利用者の
/// CSS の全文を含み、1 冊の大半の項目が同じ組み合わせになるので、項目や画面のたびに
/// 解析と直列化を繰り返さない。基底 JSON が変わったら、所有者が作り直す。
@MainActor
final class EPUBItemSetupPlanner {
    struct Plan: Equatable {
        /// `__washi.setup()` へ渡す JSON。連続スクロールの章の一覧だけは scheme handler の
        /// URL を含むので、使う側が EPUBScrollDocument.options で足す
        let optionsJSON: String
        /// WebView の寸法
        let contentSize: CGSize
    }

    private struct Key: Hashable {
        let spread: RenditionSpread
        let flow: RenditionFlow
        let fullViewport: Bool
    }

    let optionsJSON: String
    /// 著者スクリプトの許可。項目によらない
    let allowsScriptedContent: Bool
    private let omitsPrintPageMarkers: Bool
    private var plans: [Key: Plan] = [:]

    /// `omitsPrintPageMarkers` は census だけが true にする(どの項目の JSON にも
    /// skipPrintPageMarkers が載る)。
    init(optionsJSON: String, omitsPrintPageMarkers: Bool = false) {
        self.optionsJSON = optionsJSON
        self.omitsPrintPageMarkers = omitsPrintPageMarkers
        allowsScriptedContent = EPUBScreenMetrics.allowsScriptedContent(in: optionsJSON)
    }

    /// spine 項目の計画。`index` は readingOrder の範囲内であること。
    /// 章を調べる必要があれば待つので、呼び出し側は戻ってから取消しと無効化を確かめること。
    func plan(forSpineIndex index: Int, of publication: EPUBPublication,
              fallbackSize: CGSize) async -> Plan {
        // ライブ側の contentFrame と同じ項目単位の判断にそろえる。そろえないと
        // 画面外だけ余白ぶん内側の箱になり、画像の収まりが実表示と食い違う。
        // 画像だけの項目かの判定は章の展開と解析を伴うので、メインスレッドの外で行う。
        // 答えが出ていれば待たない(同じ項目の続きの画面は必ずこちらになる)
        let fillsViewport: Bool
        if let known = EPUBScreenMetrics.knownFillsViewport(publication, spineIndex: index) {
            fillsViewport = known
        } else {
            fillsViewport = await Task.detached(priority: .userInitiated) {
                EPUBScreenMetrics.fillsViewport(publication, spineIndex: index)
            }.value
        }
        return plan(
            spread: publication.package.effectiveSpread(
                for: publication.readingOrder[index].itemRef),
            flow: publication.renderingFlow(at: index),
            fullViewport: fillsViewport, fallbackSize: fallbackSize)
    }

    /// 宣言の組み合わせごとの計画。`fallbackSize` は、基底 JSON から寸法を導けない
    /// ときに使う、呼び出し側の計画の寸法。
    func plan(spread: RenditionSpread, flow: RenditionFlow, fullViewport: Bool,
              fallbackSize: CGSize) -> Plan {
        let plan = derivedPlan(for: Key(spread: spread, flow: flow, fullViewport: fullViewport))
        guard plan.contentSize.width >= 1, plan.contentSize.height >= 1 else {
            return Plan(optionsJSON: plan.optionsJSON, contentSize: fallbackSize)
        }
        return plan
    }

    private func derivedPlan(for key: Key) -> Plan {
        if let known = plans[key] { return known }
        let derived = EPUBScreenMetrics.setupPlan(
            optionsJSON: optionsJSON, applying: key.spread, flow: key.flow,
            fullViewport: key.fullViewport)
        let plan = Plan(
            optionsJSON: omitsPrintPageMarkers
                ? EPUBPaginationCensus.setupJSON(omittingPrintPageMarkers: derived.optionsJSON)
                : derived.optionsJSON,
            contentSize: derived.contentSize)
        plans[key] = plan
        return plan
    }
}
