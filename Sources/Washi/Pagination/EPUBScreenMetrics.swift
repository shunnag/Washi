import Foundation

/// 画面のページ割りを決める**唯一の基準**。リーダー(EPUBReaderView)、
/// 本全体の census、リーダー外での一覧展開(EPUBScreenAtlas)が
/// 同じ計算式を共有し、同じ表示条件なら同じページ割りになることを
/// 構造的に保証する。
/// `viewportSize`(リーダーが占める領域)と表示設定から、内容寸法、
/// 見開きフラグ、ノド幅、`__washi.setup()` に渡すオプションを一意に導く。
///
/// The **single source of truth** for screen planning. The reader
/// (EPUBReaderView), the whole-book census, and the out-of-reader list
/// expansion (EPUBScreenAtlas) all share the same formula, which
/// structurally guarantees that identical display conditions produce
/// identical pagination.
/// From `viewportSize` (the region the reader occupies) and the display
/// settings, it uniquely derives the content dimensions, the spread flag,
/// the gutter, and the options passed to `__washi.setup()`.
public struct EPUBScreenMetrics: Sendable, Equatable {
    /// キャッシュと census のキーに埋め込むページ割りアルゴリズムの版。
    /// 変更すると、古いエンジンで実測して保存した値が無効になる。
    /// EPUBPrefixedCSS など配信時のリソース変換でページ割りが変わる場合も
    /// この版を上げる。版 5 はスクロール表示導入前の実測値を無効化する。
    ///
    /// Version of the pagination algorithm encoded in cache and census keys.
    /// A change invalidates persisted measurements made by older engines.
    /// Bump this version when resource transformations at delivery time, such as
    /// EPUBPrefixedCSS, affect pagination. Version 5 invalidates measurements
    /// made before scrolled rendering was introduced.
    public static let paginationVersion = 5

    /// 余白(insets)を差し引いた内容寸法。実際の WKWebView の大きさに当たる。
    ///
    /// Content dimensions after subtracting the margins (insets) — the
    /// actual WKWebView size.
    public let contentSize: CGSize
    /// 1 画面に配置するページ数(1 = 単ページ / 2 = 見開き)。画像1枚だけの
    /// 項目は実際の表示では常に 1 になるが、この値は本文用の計画値。
    ///
    /// Number of pages laid out on one screen (1 = single page / 2 = spread).
    /// A single-image item is always 1 at runtime, but this is the planned
    /// value for body text.
    public let pagesPerScreen: Int
    let gap: Double
    let gutter: Double
    let spread: Bool
    private let layoutCSS: String
    private let themedCSSLight: String
    private let themedCSSDark: String
    private let viewportSize: CGSize
    private let insets: EPUBReaderInsets
    private let spreadInsets: EPUBReaderInsets?
    private let columnMode: EPUBColumnMode
    private let allowsScriptedContent: Bool
    private let fontScale: Double
    private let defaultFontCSS: String
    private let renditionSpread: RenditionSpread
    private let renditionFlow: RenditionFlow

    public init(viewportSize: CGSize, settings: EPUBReaderSettings) {
        self.init(viewportSize: viewportSize, settings: settings,
                  renditionSpread: .auto)
    }

    /// 出版物全体または項目ごとの実効的な `rendition:spread` の指定を
    /// 反映して、画面のメトリクスを作る。
    ///
    /// Creates screen metrics while honoring an effective `rendition:spread`
    /// preference (publication-wide or item-specific).
    public init(viewportSize: CGSize, settings: EPUBReaderSettings,
                renditionSpread: RenditionSpread) {
        self.init(
            viewportSize: viewportSize, settings: settings,
            renditionSpread: renditionSpread,
            layoutCSS: settings.layoutAffectingCSS(),
            themedCSSLight: settings.composedUserCSS(isDark: false),
            themedCSSDark: settings.composedUserCSS(isDark: true),
            fontScale: settings.fontScale,
            defaultFontCSS: settings.defaultFontCSS())
    }

    private init(viewportSize: CGSize, settings: EPUBReaderSettings,
                 renditionSpread: RenditionSpread, renditionFlow: RenditionFlow = .auto,
                 layoutCSS: String,
                 themedCSSLight: String, themedCSSDark: String,
                 fontScale: Double, defaultFontCSS: String) {
        // 見開き判定は基準余白(insets)の内容幅で行う。モード別余白
        // (spreadInsets)を入れても見開き/単ページの切替閾値が揺れないように
        let usesSpread = Self.plannedSpread(
            viewportSize: viewportSize, settings: settings,
            renditionSpread: renditionSpread, flow: renditionFlow)
        // 実際の内容寸法は、そのモードの余白で算出
        let active = Self.activeInsets(of: settings, isSpread: usesSpread)
        let size = CGSize(
            width: max(1, viewportSize.width - active.left - active.right),
            height: max(1, viewportSize.height - active.top - active.bottom))
        contentSize = size
        spread = usesSpread
        gutter = Double(Self.spreadGutter(forContentWidth: size.width))
        gap = settings.pageGap
        pagesPerScreen = spread ? 2 : 1
        self.layoutCSS = layoutCSS
        self.themedCSSLight = themedCSSLight
        self.themedCSSDark = themedCSSDark
        self.viewportSize = viewportSize
        insets = settings.insets
        spreadInsets = settings.spreadInsets
        columnMode = settings.columnMode
        allowsScriptedContent = settings.allowsScriptedContent
        self.fontScale = fontScale
        self.defaultFontCSS = defaultFontCSS
        self.renditionSpread = renditionSpread
        self.renditionFlow = renditionFlow
    }

    /// この画面を見開きで計画するか。`pagesPerScreen == 2` と同じ値を、CSS を含む
    /// メトリクスを組み立てずに求める。リーダーは余白の選択のためにレイアウトや
    /// 柱の更新のたびに尋ねるので、判定だけを切り出してある(Washi-6ui)
    static func plannedSpread(viewportSize: CGSize, settings: EPUBReaderSettings,
                              renditionSpread: RenditionSpread, flow: RenditionFlow) -> Bool {
        !isScrolled(flow) && plansSpread(
            viewportSize: viewportSize, settings: settings, renditionSpread: renditionSpread)
    }

    /// そのモードの余白。見開きは spreadInsets があればそちら、無ければ insets
    private static func activeInsets(of settings: EPUBReaderSettings,
                                     isSpread: Bool) -> EPUBReaderInsets {
        isSpread ? (settings.spreadInsets ?? settings.insets) : settings.insets
    }

    /// 基準余白後の内容幅と viewport の向きから見開きを計画する
    static func plansSpread(viewportSize: CGSize, settings: EPUBReaderSettings,
                            renditionSpread: RenditionSpread) -> Bool {
        let base = settings.insets
        let contentWidth = max(1, viewportSize.width - base.left - base.right)
        return usesSpread(
            contentWidth: contentWidth, columnMode: settings.columnMode,
            renditionSpread: renditionSpread,
            isLandscapeViewport: viewportSize.width > viewportSize.height)
    }

    /// この内容幅で見開きにするか。明示 columnMode を最優先し、auto の
    /// ときだけ著者の rendition:spread と viewport の向きを採用する
    static func usesSpread(contentWidth: CGFloat,
                           columnMode: EPUBColumnMode,
                           renditionSpread: RenditionSpread,
                           isLandscapeViewport: Bool) -> Bool {
        switch columnMode {
        case .single: false
        case .double: true
        case .auto:
            switch renditionSpread {
            case .none: false
            case .both: true
            case .landscape: isLandscapeViewport && contentWidth >= 700
            case .auto: contentWidth >= 700
            }
        }
    }

    /// 実効的な `rendition:spread` の指定を反映した、同等のメトリクスを返す。
    ///
    /// Returns equivalent metrics with an effective `rendition:spread`
    /// preference applied.
    public func applyingRenditionSpread(
        _ renditionSpread: RenditionSpread
    ) -> EPUBScreenMetrics {
        rederived(spread: renditionSpread, flow: renditionFlow)
    }

    /// フローを反映した画面計画。スクロールでは見開きを使わず、単ページ用余白を使う。
    ///
    /// Applies a flow preference. Scrolled content uses one viewport and the
    /// single-page insets, independently of the column preference.
    public func applyingRenditionFlow(_ flow: RenditionFlow) -> EPUBScreenMetrics {
        rederived(spread: renditionSpread, flow: flow)
    }

    /// 出版物全体の spread と flow を当てた、census の鍵の基底(roll の本は常に連続
    /// スクロール)。リーダーと EPUBScreenAtlas が同じ本に同じ鍵を使うための唯一の規則で、
    /// 食い違うと保存した実測値が黙って使われなくなる(Washi-6ui)。
    /// cooViewer の CollectionPageMapBuilder も、公開メソッドだけで同じ組み合わせを作る。
    func applyingPublicationDefaults(of publication: EPUBPublication) -> EPUBScreenMetrics {
        let rendition = publication.metadata.rendition
        return rederived(
            spread: rendition.spread,
            flow: rendition.layout == .roll ? .scrolledContinuous : rendition.flow)
    }

    /// CSS は作り直さずに、spread と flow だけを替えて画面を計画し直す。
    private func rederived(spread: RenditionSpread, flow: RenditionFlow) -> EPUBScreenMetrics {
        var settings = EPUBReaderSettings()
        settings.insets = insets
        settings.spreadInsets = spreadInsets
        settings.columnMode = columnMode
        settings.pageGap = gap
        settings.allowsScriptedContent = allowsScriptedContent
        return EPUBScreenMetrics(
            viewportSize: viewportSize, settings: settings,
            renditionSpread: spread, renditionFlow: flow,
            layoutCSS: layoutCSS, themedCSSLight: themedCSSLight,
            themedCSSDark: themedCSSDark, fontScale: fontScale,
            defaultFontCSS: defaultFontCSS)
    }

    static func isScrolled(_ flow: RenditionFlow) -> Bool {
        flow == .scrolledDoc || flow == .scrolledContinuous
    }

    /// その spine 項目を余白なしのビュー全面に置くか。census と画面サムネイルが
    /// `EPUBReaderView.contentFrame` と同じ判断で箱を作るために使う。
    /// roll・FXL・リフローの画像 1 枚だけの項目は全面。それ以外の scrolled は
    /// ページ数が高さに依存するため余白を残す。
    /// 画像だけの項目かが未判定なら、章の展開と解析を伴う。
    static func fillsViewport(_ publication: EPUBPublication, spineIndex: Int) -> Bool {
        knownFillsViewport(publication, spineIndex: spineIndex)
            ?? publication.isSingleImageItem(atSpineIndex: spineIndex)
    }

    /// 項目の宣言か判定済みの値だけで決まるときの fillsViewport の答え。
    /// 章を調べないと決まらないときは nil。
    static func knownFillsViewport(_ publication: EPUBPublication, spineIndex: Int) -> Bool? {
        guard publication.readingOrder.indices.contains(spineIndex) else { return false }
        let flow = publication.renderingFlow(at: spineIndex)
        let layout = publication.package.effectiveLayout(
            for: publication.readingOrder[spineIndex].itemRef)
        if flow == .scrolledContinuous { return layout != .reflowable }
        if isScrolled(flow) { return false }
        if layout == .prePaginated { return true }
        return publication.cachedSingleImageItem(atSpineIndex: spineIndex)
    }

    /// 見開き時の中央ノド幅(Apple Books の版面比を目安に内容幅の約 7%)
    static func spreadGutter(forContentWidth width: CGFloat) -> CGFloat {
        min(96, max(44, (width * 0.07).rounded()))
    }

    /// census 用オプション(配色なし)。sortedKeys で直列化が決定的なので
    /// メトリクスの同一性キーとしても使う
    var censusOptionsJSON: String { optionsJSON(userCSS: layoutCSS) }

    /// このメトリクスの同一性キー(ホストがキャッシュの判断に使う公開アクセサ)。
    ///
    /// Identity key for these metrics (a public accessor the host uses for
    /// cache decisions).
    public var cacheKey: String { censusOptionsJSON }

    /// サムネイル用オプション(census と同じページ割り+テーマ配色。
    /// 配色はページ数に影響しないため番号は census と一致する)
    func themedOptionsJSON(isDark: Bool) -> String {
        optionsJSON(userCSS: isDark ? themedCSSDark : themedCSSLight)
    }

    private func optionsJSON(userCSS: String) -> String {
        // 鍵は表示側の setupOptionsJSON() と同じ列挙で書く(文字列は rawValue のまま)
        let options = [String: Any](setupOptions: [
            // cooViewer-oxr.25: ページ割り規則が変わったリリースでは、旧 census
            // を一度だけ無効化して同じ寸法でも再計測する。
            .engine: Self.paginationVersion,
            .width: Double(contentSize.width.rounded(.down)),
            .height: Double(contentSize.height.rounded(.down)),
            .gap: gap,
            .spread: spread,
            .gutter: gutter,
            .fixedLayout: false,
            .flow: renditionFlow.rawValue,
            .keysEnabled: false,
            // cooViewer-oxr.60 / cooViewer-oxr.76 / cooViewer-oxr.77:
            // runtime 計測値と著者 CSS より前の既定フォントを全描画経路で共有する。
            .fontScale: fontScale,
            .defaultFontCSS: defaultFontCSS,
            // cooViewer-oxr.75: 著者スクリプトの有無で DOM・ページ数が変わるため、
            // オフスクリーン構成と census キーの両方へ含める。
            .allowsScriptedContent: allowsScriptedContent,
            .userCSS: userCSS,
            // cooViewer-oxr.51: census はこの不透明な文脈から項目ごとの
            // spread と実効余白を再計算する。JS は未知キーを安全に無視する。
            // 入れ子の鍵は setupPlan だけが読むので、列挙には含めない。
            .washiMetrics: [
                "viewportWidth": Double(viewportSize.width),
                "viewportHeight": Double(viewportSize.height),
                "singleTop": insets.top,
                "singleLeft": insets.left,
                "singleBottom": insets.bottom,
                "singleRight": insets.right,
                "spreadTop": (spreadInsets ?? insets).top,
                "spreadLeft": (spreadInsets ?? insets).left,
                "spreadBottom": (spreadInsets ?? insets).bottom,
                "spreadRight": (spreadInsets ?? insets).right,
                "columnMode": columnMode.rawValue,
            ],
        ])
        let data = (try? JSONSerialization.data(
            withJSONObject: options, options: [.sortedKeys])) ?? Data("{}".utf8)
        return String(data: data, encoding: .utf8) ?? "{}"
    }

    /// cooViewer-oxr.25: 永続化された census キーが現在のページ割り
    /// エンジン用かを検証する。
    static func usesCurrentPaginationVersion(_ metricsKey: String) -> Bool {
        struct VersionEnvelope: Decodable { let engine: Int }
        guard let data = metricsKey.data(using: .utf8),
              let envelope = try? JSONDecoder().decode(
                VersionEnvelope.self, from: data)
        else { return false }
        return envelope.engine == paginationVersion
    }

    /// cooViewer-oxr.75: setup JSON から著者スクリプト許可を復元する。
    static func allowsScriptedContent(in optionsJSON: String) -> Bool {
        guard let data = optionsJSON.data(using: .utf8),
              let options = try? JSONSerialization.jsonObject(with: data)
                as? [String: Any]
        else { return false }
        return options[.allowsScriptedContent] as? Bool ?? false
    }

    /// cooViewer-oxr.51: atlas/reader が共有する基底 JSON から、特定
    /// itemref の spread を反映した setup と WebView 寸法を導出する。
    static func setupPlan(
        optionsJSON: String,
        applying renditionSpread: RenditionSpread,
        flow: RenditionFlow = .auto,
        fullViewport: Bool = false
    ) -> (optionsJSON: String, contentSize: CGSize) {
        guard let data = optionsJSON.data(using: .utf8),
              var options = try? JSONSerialization.jsonObject(with: data)
                as? [String: Any]
        else { return (optionsJSON, .zero) }

        func number(_ value: Any?) -> Double? {
            (value as? NSNumber)?.doubleValue
        }
        let fallbackSize = CGSize(
            width: number(options[.width]) ?? 0,
            height: number(options[.height]) ?? 0)
        guard let context = options[.washiMetrics] as? [String: Any],
              let viewportWidth = number(context["viewportWidth"]),
              let viewportHeight = number(context["viewportHeight"]),
              let singleTop = number(context["singleTop"]),
              let singleLeft = number(context["singleLeft"]),
              let singleBottom = number(context["singleBottom"]),
              let singleRight = number(context["singleRight"]),
              let spreadTop = number(context["spreadTop"]),
              let spreadLeft = number(context["spreadLeft"]),
              let spreadBottom = number(context["spreadBottom"]),
              let spreadRight = number(context["spreadRight"]),
              let rawColumnMode = number(context["columnMode"]),
              let columnMode = EPUBColumnMode(rawValue: Int(rawColumnMode))
        else {
            options[.flow] = flow.rawValue
            if isScrolled(flow) { options[.spread] = false }
            let data = try? JSONSerialization.data(withJSONObject: options, options: [.sortedKeys])
            return (data.flatMap { String(data: $0, encoding: .utf8) } ?? optionsJSON, fallbackSize)
        }

        // 見開きにするかと、どの余白を使うかは、鍵を作る init と同じ規則で決める
        var settings = EPUBReaderSettings()
        settings.columnMode = columnMode
        settings.insets = EPUBReaderInsets(
            top: singleTop, left: singleLeft, bottom: singleBottom, right: singleRight)
        settings.spreadInsets = EPUBReaderInsets(
            top: spreadTop, left: spreadLeft, bottom: spreadBottom, right: spreadRight)
        let usesSpread = plannedSpread(
            viewportSize: CGSize(width: viewportWidth, height: viewportHeight),
            settings: settings, renditionSpread: renditionSpread, flow: flow)
        let active = activeInsets(of: settings, isSpread: usesSpread)
        // 余白は先に足してから引く。init は 1 つずつ引くので、小数の余白では最後の桁が
        // 違い、切り捨てた寸法が 1 px ずれることがある。JS へ渡す文字列を変えないため、
        // ここではそろえない(Washi-6ui)
        let size = CGSize(
            width: max(1, viewportWidth - (fullViewport ? 0 : active.left + active.right)),
            height: max(1, viewportHeight - (fullViewport ? 0 : active.top + active.bottom)))
        options[.width] = Double(size.width.rounded(.down))
        options[.height] = Double(size.height.rounded(.down))
        options[.spread] = usesSpread
        options[.flow] = flow.rawValue
        options[.gutter] = Double(spreadGutter(forContentWidth: size.width))
        guard let derived = try? JSONSerialization.data(
            withJSONObject: options, options: [.sortedKeys])
        else { return (optionsJSON, fallbackSize) }
        return (String(data: derived, encoding: .utf8) ?? optionsJSON, size)
    }
}
