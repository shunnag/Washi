import AppKit
import WebKit

// 章ごとの DOM/CSS と本文の UTF-16 写像を保ち、1 つのスクロール文書へ配置する。
@MainActor
enum EPUBScrollDocument {
    // Washi-1nm: roll は実在の漫画で数百ページなので、正確な寸法は 2,048 件まで。
    // ただし 1 MiB 章の実測 0.0319 秒を件数だけ掛けると長時間停止するため、
    // 展開量も 28 MiB に制限する(同規模の章は 27 件、解析は約 0.86 秒)。
    // Corpus の画像 spine の roll 本(9 項目・計約 25.4 MiB)も寸法を保ち、
    // 残りの setup・JSON 生成にも時間を残す。
    static let maximumExactDimensionItems = 2_048
    static let maximumDimensionBytes = 28 * 1_024 * 1_024

    static let containerData = Data("""
        <html xmlns="http://www.w3.org/1999/xhtml"><head><title>Washi</title></head><body/></html>
        """.utf8)

    static func install(in controller: WKUserContentController, handler: EPUBSchemeHandler) {
        let path = "/" + handler.scrollDocumentPath
        let source = """
        (function () {
            if (window === window.top && location.pathname === '\(path)') {
                \(ReaderScripts.continuousScrollScript)
                return;
            }
            if (window !== window.top && !window.parent.__washiScrollContainer) { return; }
            \(ReaderScripts.pageScript)
            \(ReaderScripts.baseCSSInjector)
        })();
        """
        controller.addUserScript(WKUserScript(
            source: source, injectionTime: .atDocumentStart,
            forMainFrameOnly: false, in: WashiContentWorld.world))
    }

    /// 連続表示へ渡す章のうち、本と scheme handler だけで決まる部分。
    struct Item {
        let index: Int
        let url: String
        /// 幅に合わせて並べる項目(roll・固定レイアウト)か
        let roll: Bool
    }

    /// 組み立て済みの setup JSON に章の一覧を足す(census とサムネイルの入口)。
    /// 連続表示でない項目では JSON をそのまま返す。
    static func options(_ json: String, publication: EPUBPublication,
                        index: Int, handler: EPUBSchemeHandler,
                        onlyItem: Bool = false) -> String {
        guard publication.renderingFlow(at: index) == .scrolledContinuous,
              let data = json.data(using: .utf8),
              let options = try? JSONSerialization.jsonObject(with: data) as? [String: Any]
        else { return json }
        return Self.options(options, publication: publication, index: index,
                            handler: handler, onlyItem: onlyItem) ?? json
    }

    /// 辞書のまま受け取る入口(表示側は setup と再ページ割りのたびに呼ぶ)。
    /// JSON にしてから上の入口へ渡したときと同じ文字列になる。連続表示でない項目では nil。
    static func options(_ options: [String: Any], publication: EPUBPublication,
                        index: Int, handler: EPUBSchemeHandler,
                        onlyItem: Bool = false) -> String? {
        guard publication.renderingFlow(at: index) == .scrolledContinuous else { return nil }
        var options = options
        let group = onlyItem
            ? (range: index..<(index + 1), flow: RenditionFlow.scrolledContinuous)
            : publication.scrollConfiguration(containing: index)
        let range = group.range
        // roll を含む巨大 group は章単位スクロールへ縮退する。paginated と違い
        // 既存のスクロール操作・単一カラムを保て、JS へ渡す iframe も 1 件になる。
        options[.flow] = group.flow.rawValue
        // 辞書から直接来た整数も、JSON を通した値と同じに読む
        let width = (options[.width] as? NSNumber)?.doubleValue ?? 400
        let height = (options[.height] as? NSNumber)?.doubleValue ?? 600
        var remainingItems = maximumExactDimensionItems
        var remainingBytes = maximumDimensionBytes
        var dimensions: [Int: FixedLayoutPageInfo] = [:]
        // 先頭から予算を使い切らず、実際に表示する項目の近傍を先に実測する。
        let measurementOrder = range.sorted {
            let leftDistance = abs($0 - index), rightDistance = abs($1 - index)
            return leftDistance == rightDistance ? $0 < $1 : leftDistance < rightDistance
        }
        for itemIndex in measurementOrder {
            let entry = publication.readingOrder[itemIndex]
            let layout = publication.package.effectiveLayout(for: entry.itemRef)
            guard layout == .roll || layout == .prePaginated else { continue }
            if let cached = publication.cachedFixedLayoutInfo(forSpineIndex: itemIndex) {
                dimensions[itemIndex] = cached
            } else if remainingItems > 0, remainingBytes > 0 {
                remainingItems -= 1
                if let info = try? publication.fixedLayoutInfo(
                    forSpineIndex: itemIndex, remainingByteCount: &remainingBytes) {
                    dimensions[itemIndex] = info
                }
            }
        }
        options[.spineIndex] = index
        let items = onlyItem
            ? Self.items(in: range, of: publication, handler: handler)
            : handler.scrollItems(in: range, of: publication)
        options[.continuousItems] = items.map { fixed -> [String: Any] in
            // 実在性は毎回調べる(開いた後にフォルダの本へ置かれた章も表示する)
            var item: [String: Any] = [
                "index": fixed.index, "url": fixed.url, "roll": fixed.roll,
                "renderable": publication.canRenderSpineResource(
                    publication.readingOrder[fixed.index])
            ]
            if fixed.roll {
                let info = dimensions[fixed.index]
                let size = info?.viewportIsDeviceSized == true
                    ? CGSize(width: width, height: height)
                    : (info?.viewportSize ?? CGSize(width: 1200, height: 1600))
                // 非有限・非正数は既存の固定レイアウトと同じ既定寸法へ戻す。
                item["width"] = size.width.isFinite && size.width >= 1 ? size.width : 1200
                item["height"] = size.height.isFinite && size.height >= 1 ? size.height : 1600
            }
            return item
        }
        guard let encoded = try? JSONSerialization.data(withJSONObject: options, options: [.sortedKeys])
        else { return nil }
        return String(data: encoded, encoding: .utf8)
    }

    static func items(in range: Range<Int>, of publication: EPUBPublication,
                      handler: EPUBSchemeHandler) -> [Item] {
        range.compactMap { index in
            let entry = publication.readingOrder[index]
            guard let url = handler.url(forReadingOrderItem: entry) else { return nil }
            let layout = publication.package.effectiveLayout(for: entry.itemRef)
            return Item(index: index, url: url.absoluteString,
                        roll: layout == .roll || layout == .prePaginated)
        }
    }
}
