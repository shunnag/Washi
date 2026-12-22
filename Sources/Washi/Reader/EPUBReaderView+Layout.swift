import AppKit
import OSLog
import WebKit

/// EPUBReaderView のレイアウトと再ページ割り: 余白と本文領域、画面計画
/// (EPUBScreenMetrics)、WebView の配置、setup/repaginate の実行と結果の反映、
/// 設定変更の反映(再ページ割りか配色だけかの振り分け)。
extension EPUBReaderView {
    // MARK: - 設定変更の反映

    /// settings の didSet。組版に効く変更は進行率を保った再ページ割り、配色だけの
    /// 変更は CSS の差し替えで反映する。直接代入では didChangeFontScale を出さない
    /// (adjustFontScale(by:) とピンチだけが出す)
    func applySettingsChange(from oldValue: EPUBReaderSettings) {
        guard oldValue != settings else { return }
        let layoutChanged = layoutKey(for: oldValue) != layoutKey(for: settings)
        applyTheme()
        updateAccessibilityMetadata()
        if oldValue.announcesPageChanges && !settings.announcesPageChanges {
            cancelAccessibilityAnnouncement()
        }
        if oldValue.forwardsKeyEventsNatively
            != settings.forwardsKeyEventsNatively {
            updateNativeKeyMonitor()
        }
        if oldValue.handlesKeyboardNavigation
            != settings.handlesKeyboardNavigation {
            // cooViewer-oxr.24: setup 後の切替も現在の文書へ即時反映する。
            evaluate("__washi.setKeysEnabled(\(settings.handlesKeyboardNavigation));")
        }
        if oldValue.defersTapsForDoubleClick
            != settings.defersTapsForDoubleClick {
            // cooViewer-oxr.27: ページ割りを伴わない入力設定も現在文書へ即時反映する。
            updateTapDeferral()
        }
        if oldValue.allowsScriptedContent != settings.allowsScriptedContent
            || oldValue.allowsMediaAutoplay != settings.allowsMediaAutoplay {
            // JS・自動再生の許可はビュー構成ごと作り直す(WKWebViewConfiguration は不変)
            reloadCurrentPublication()
        } else if layoutChanged {
            // cooViewer-oxr.24: 個別フィールド列挙ではなく census と同じ
            // 導出キーを正とし、userCSS を含む変更漏れを防ぐ。
            needsLayout = true
            // 組版(同じ代入で変えた配色を含む)が変わるので今の控えは使えない。
            // 撮り直しは runSetup の最後。
            dropPrefetchedPageCover()
            schedulePagination(preserveProgression: true)
        } else {
            // 配色・めくり演出・柱の表示などはページ割りを保ったまま反映
            let appearanceChanged = oldValue.composedUserCSS(
                isDark: isDark(for: oldValue.theme),
                increaseContrast: shouldIncreaseContrast,
                differentiateWithoutColor: shouldDifferentiateWithoutColor)
                != settings.composedUserCSS(
                    isDark: isDark(for: settings.theme),
                    increaseContrast: shouldIncreaseContrast,
                    differentiateWithoutColor: shouldDifferentiateWithoutColor)
            // 配色の CSS が変わらない設定(キー操作・読み上げの通知・柱の表示など)では控えを捨てない。
            applyThemeCSSOnly(retakesCover: appearanceChanged)
            updateFurniture()
        }
    }

    /// リフロー時の webView 配置(設定の余白でインセット)。
    /// FXL・roll・画像 1 枚だけの項目は全面(余白なし)に配置してページ自体を版面として見せる
    /// 現在の表示モード(単ページ/見開き)に応じた実効余白。見開きは
    /// spreadInsets があればそちら、無ければ insets(EPUBScreenMetrics と同じ規則)
    var activeInsets: EPUBReaderInsets {
        return isSpread ? (settings.spreadInsets ?? settings.insets)
                        : settings.insets
    }

    /// 現在の項目を見開きで計画するか。currentScreenMetrics.pagesPerScreen == 2 と同じ値で、
    /// 渡す値も screenMetrics(for:spineIndex:) と揃える(flow は降格を含む effectiveFlow
    /// ではなく renderingFlow)
    var isSpread: Bool {
        EPUBScreenMetrics.plannedSpread(
            viewportSize: bounds.size, settings: settings,
            renditionSpread: effectiveSpread(forSpineIndex: currentSpineIndex),
            flow: publication?.renderingFlow(at: currentSpineIndex) ?? .auto)
    }

    /// 現在のネイティブ余白の内側にある本文ページ領域。
    /// リーダービューの座標系で表す。FXL・roll・画像 1 枚だけの項目(表紙・挿絵)では
    /// 余白を使わず、ビューの全面を返す。spine 項目の読み込み中は、新しい項目の
    /// 領域を返す(WebView には新しい文書のコミット時に当てる)。未キャッシュの
    /// 画像判定は主スレッド外で行い、初回ページ割りの前に領域を確定する。
    ///
    /// The content page area inside the active native margins, expressed in
    /// reader-view coordinates. For FXL, roll, and single-image items (cover,
    /// illustration), this returns the full view with no margins. While a spine
    /// item is loading, this returns the new item's area; the web view adopts it
    /// when the new document commits. Uncached image classification runs off
    /// the main thread and finalizes the area before the first pagination.
    public var contentFrame: CGRect {
        // census・サムネイルは EPUBScreenMetrics.fillsViewport で同じ判断をする
        if isFixedLayoutItem || isRollItem || isImageOnlyItem {
            return NSRect(origin: .zero, size: bounds.size)
        }
        let insets = activeInsets
        return NSRect(
            x: insets.left,
            y: insets.bottom,
            width: max(1, bounds.width - insets.left - insets.right),
            height: max(1, bounds.height - insets.top - insets.bottom))
    }

    // 見開き判定・ノド幅は EPUBScreenMetrics が単一の正(リーダー外の
    // 一覧展開と式を共有し、ページ割りの一致を保証する)

    /// 現在の表示寸法で、与えた設定と項目(その spread と flow)の画面計画を立てる
    func screenMetrics(for settings: EPUBReaderSettings,
                       spineIndex: Int) -> EPUBScreenMetrics {
        EPUBScreenMetrics(
            viewportSize: bounds.size, settings: settings,
            renditionSpread: effectiveSpread(forSpineIndex: spineIndex))
            .applyingRenditionFlow(publication?.renderingFlow(at: spineIndex) ?? .auto)
    }

    /// 現在の表示条件の画面計画(census・サムネイルのオプションもここから)
    var currentScreenMetrics: EPUBScreenMetrics {
        screenMetrics(for: settings, spineIndex: currentSpineIndex)
    }

    /// cooViewer-oxr.24: ライブ再ページ割りの判定にも census と同じ導出値を使う。
    func layoutKey(for settings: EPUBReaderSettings) -> String {
        screenMetrics(for: settings, spineIndex: currentSpineIndex).cacheKey
    }

    /// census のキーは表示中の項目で揺らさず、文書既定を基底にする。
    /// 実測時は EPUBPaginationCensus が各 itemref の override を適用する。
    var censusScreenMetrics: EPUBScreenMetrics {
        let metrics = EPUBScreenMetrics(viewportSize: bounds.size, settings: settings)
        guard let publication else { return metrics }
        return metrics.applyingPublicationDefaults(of: publication)
    }

    func effectiveSpread(forSpineIndex index: Int) -> RenditionSpread {
        guard let publication,
              publication.readingOrder.indices.contains(index) else {
            return publication?.metadata.rendition.spread ?? .auto
        }
        // cooViewer-oxr.51: 見開き可否は現在項目の itemref override を使う。
        return publication.package.effectiveSpread(
            for: publication.readingOrder[index].itemRef)
    }

    // MARK: - レイアウト

    public override func layout() {
        super.layout()
        layoutFurniture()
        guard let webView else { return }
        guard allowsVisibleRenderingWork else {
            // cooViewer-oxr.54: 非表示中は WebKit の再ページ割りと census を
            // 起動せず、最後の寸法を表示復帰時に一度だけ反映する。
            repagination.pendingVisibleLayout = true
            return
        }
        layoutVisibleContent(webView, forcePagination: false)
    }

    /// ライブリサイズ中に延期した census を、最終寸法のキーで一度だけ予約する
    /// (ドラッグ中はフレームごとにキーが変わり、起動しては中断する census が
    /// WebKit の仕事を無駄にするうえ、本番の再ページ割りと CPU を争う)
    ///
    /// Schedules the census deferred during live resize once, using the final
    /// dimensions as its key. During a drag, the key changes with every frame;
    /// repeatedly starting and cancelling the census wastes WebKit work and
    /// competes with visible repagination for CPU time.
    public override func viewDidEndLiveResize() {
        super.viewDidEndLiveResize()
        guard census.deferredForLiveResize else { return }
        census.deferredForLiveResize = false
        scheduleCensusIfNeeded()
    }

    var allowsVisibleRenderingWork: Bool {
        window != nil && !isHiddenOrHasHiddenAncestor
    }

    /// ライブリサイズ中か(テストでは差し替えられる)
    var isInLiveResize: Bool { isInLiveResizeOverride ?? inLiveResize }

    func layoutVisibleContent(_ webView: WKWebView,
                                      forcePagination: Bool) {
        if isFixedLayoutItem {
            layoutFixedItem()
            // FXL 項目の表示中でもリサイズで census のメトリクスは変わる
            // (再ページ割りは不要だが、N/M とジャンプ写像は寸法依存)。
            // scheduleCensusIfNeeded はキーで重複排除するので毎回呼んで安全
            scheduleCensusIfNeeded()
        } else {
            placeWebView(contentFrame, zoom: 1)
            if forcePagination || repagination.lastLaidOutSize != bounds.size {
                schedulePagination(preserveProgression: true)
            }
        }
        repagination.lastLaidOutSize = bounds.size
    }

    /// FXL: ICB へのアスペクトフィット。中央寄せは webView フレームで行う。
    /// viewport はキャッシュする(リサイズ毎の XHTML 再パースを避ける)
    func layoutFixedItem() {
        guard let layout = fixedItemLayout() else { return }
        placeWebView(layout.frame, zoom: layout.zoom)
    }

    /// WebView の矩形と倍率を当てる。コミット待ちの間は、当てる予定の値だけを更新する
    private func placeWebView(_ frame: NSRect, zoom: CGFloat) {
        if spineLoad.pendingWebViewLayout != nil {
            spineLoad.pendingWebViewLayout?.frame = frame
            spineLoad.pendingWebViewLayout?.zoom = zoom
            return
        }
        applyWebViewLayout(frame, zoom: zoom)
    }

    /// コミット待ちの矩形と倍率を当てる(同じ読み込みのものに限る)。
    func applyPendingWebViewLayout() {
        guard let pending = spineLoad.pendingWebViewLayout else { return }
        spineLoad.pendingWebViewLayout = nil
        guard pending.generation == spineLoadGeneration else { return }
        applyWebViewLayout(pending.frame, zoom: pending.zoom)
    }

    /// FXL の収まる矩形と倍率(宣言された viewport と contentFrame から決まる)。
    func fixedItemLayout() -> (frame: NSRect, zoom: CGFloat)? {
        guard webView != nil, let publication else { return nil }
        let available = contentFrame
        var viewport = fxlViewportCache.viewport(
            forSpineIndex: currentSpineIndex, available: available.size,
            publication: publication)
        guard viewport.width > 0, viewport.height > 0,
              available.width > 0, available.height > 0 else { return nil }
        func fittingScale(_ viewport: CGSize) -> CGFloat {
            min(available.width / viewport.width, available.height / viewport.height)
        }
        var scale = fittingScale(viewport)
        // 倍率を正の有限の数で表せない極端な寸法は、宣言が無いのと同じに扱う。非有限の矩形を
        // 当てると AppKit がプロセスを止める。1 未満の辺は直さない(viewBox が比だけを表す
        // SVG もあり、リーダーは比しか使わない)(Washi-6ui)。
        if !(scale > 0 && scale.isFinite) {
            viewport = FixedLayoutViewport.fallback
            scale = fittingScale(viewport)
        }
        let size = NSSize(width: viewport.width * scale,
                          height: viewport.height * scale)
        let fitted = NSRect(
            x: available.minX + (available.width - size.width) / 2,
            y: available.minY + (available.height - size.height) / 2,
            width: size.width, height: size.height)
        return (fitted, scale)
    }

    func applyWebViewLayout(_ fitted: NSRect, zoom scale: CGFloat) {
        guard let webView else { return }
        webView.frame = fitted
        webView.pageZoom = scale
    }

    /// 予約と繰り越しの再ページ割りを捨てる(本の差し替え・非表示)
    func cancelScheduledRepagination() {
        repagination.repaginateWork?.cancel()
        repagination.repaginateWork = nil
        repagination.pendingRepaginate = false
    }

    /// リサイズ・設定変更後の再ページ割り(連続リサイズをデバウンス)。
    /// セットアップ実行中に届いた要求は捨てずに完了後へ繰り越す(捨てると
    /// lastLaidOutSize が先に更新され、以後そのサイズでは再ページ割りされない)
    func schedulePagination(preserveProgression: Bool) {
        guard webView != nil, publication != nil else { return }
        guard allowsVisibleRenderingWork else {
            // cooViewer-oxr.54: 設定変更経路も不可視中は同じ延期状態へ畳む。
            repagination.pendingVisibleLayout = true
            return
        }
        // spine 読み込み中(didFinish 前)は再ページ割りを走らせない。
        // ここで走らせると、文書のロード完了前に repaginate が isLoadingSpineItem
        // や alpha を早期リセットして、旧文書の境界イベント受理や表示のちらつきを
        // 招く(世代トークンは同一世代なので防げない)。didFinish 後の
        // runSetup 完了時に defer が pendingRepaginate を拾って正しい順序で走る
        if spineLoad.isSettingUp || spineLoad.isLoadingSpineItem {
            repagination.pendingRepaginate = true
            return
        }
        repagination.repaginateWork?.cancel()
        let generation = spineLoadGeneration
        repagination.repaginateWork = Task { [weak self] in
            try? await Task.sleep(for: .milliseconds(120))
            guard !Task.isCancelled else { return }
            await self?.runSetup(preserveProgression: preserveProgression,
                                 generation: generation)
        }
    }

    func setupOptionsJSON() -> String {
        let frame = contentFrame
        var options = [String: Any](setupOptions: [
            .width: Double(frame.width.rounded(.down)),
            .height: Double(frame.height.rounded(.down)),
            .gap: settings.pageGap,
            .spread: isSpread,
            .gutter: Double(EPUBScreenMetrics.spreadGutter(forContentWidth: frame.width)),
            .fixedLayout: isFixedLayoutItem,
            .flow: effectiveFlow.rawValue,
            .keysEnabled: settings.handlesKeyboardNavigation,
            // cooViewer-oxr.46 C35: 通知が今の文書のものかを判別する印。
            .documentToken: currentDocumentToken,
            // cooViewer-oxr.27: 既定は即時。明示 opt-in 時だけ click を保留する。
            .deferTaps: settings.defersTapsForDoubleClick,
            .fontScale: settings.fontScale,
            .defaultFontCSS: settings.defaultFontCSS(),
            .userCSS: settings.composedUserCSS(
                isDark: isDarkEffective,
                increaseContrast: shouldIncreaseContrast,
                differentiateWithoutColor: shouldDifferentiateWithoutColor),
        ])
        if settings.defersTapsForDoubleClick {
            let interval = NSEvent.doubleClickInterval
            options[.doubleClickDelayMS] = 1_000 * (interval > 0 ? interval : 0.5)
        }
        if isFixedLayoutItem { options[.width] = 0; options[.height] = 0 }
        if let publication, let schemeHandler,
           let json = EPUBScrollDocument.options(options, publication: publication,
                                                 index: currentSpineIndex, handler: schemeHandler) {
            return json
        }
        let data = (try? JSONSerialization.data(withJSONObject: options)) ?? Data("{}".utf8)
        return String(data: data, encoding: .utf8) ?? "{}"
    }

    /// JS へ復元先の適用を依頼した時点では実位置が未確定なので、locator は
    /// pageChanged が届くまで保持する
    func applyPendingTargetAfterSetup() {
        applyTarget(spineLoad.pendingTarget)
    }

    /// didFinish 後(または再ページ割り時)のセットアップ実行。
    /// generation が現在の spine 読み込み世代と食い違ったら何もしない
    /// (guard は JS await の後にも必要 — await 中に別の spine へ
    /// 移っていたら、その文書の状態を消費・破壊してはならない)
    func runSetup(preserveProgression: Bool, generation: Int) async {
        guard let webView, generation == spineLoadGeneration else { return }
        // 読み込み完了までは通常どおりナビゲーションを進め、版面が必要なここで合流する。
        // 古い待機は、新しい setup の isSettingUp や再ページ割り予約にも触れない。
        guard await prepareImageOnlyItemForSetup(in: webView, generation: generation),
              !Task.isCancelled, generation == spineLoadGeneration,
              webView === self.webView else { return }
        spineLoad.isSettingUp = true
        defer {
            spineLoad.isSettingUp = false
            // 実行中に届いた再ページ割り(リサイズ・設定変更)を後追いする
            if repagination.pendingRepaginate {
                repagination.pendingRepaginate = false
                schedulePagination(preserveProgression: true)
            }
        }
        let call = preserveProgression
            ? "return __washi.repaginate(\(setupOptionsJSON()));"
            : "return __washi.setup(\(setupOptionsJSON()));"
        do {
            let result = try await webView.callAsyncJavaScript(
                call, arguments: [:], in: nil, contentWorld: WashiContentWorld.world)
            guard !Task.isCancelled,
                  generation == spineLoadGeneration,
                  webView === self.webView else { return }
            settleDocument(after: result, preserveProgression: preserveProgression,
                           generation: generation)
            guard generation == spineLoadGeneration,
                  webView === self.webView else { return }
            await revealAfterSetup(webView: webView, generation: generation)
            // 再ページ割りの完了は、表示を戻した後にホストへ知らせる(初回の setup では
            // 出さない)。ここでは読み込み中の gate は解けているが isSettingUp は立った
            // ままなので、ホストの go(to:) はそのまま着地へ進み、組版に効く設定の代入は
            // pendingRepaginate になって defer が繰り越す。下の guard は、revealAfterSetup の
            // await の間に取り消し・別の項目への移動があった場合のためのもの
            guard preserveProgression, !Task.isCancelled,
                  generation == spineLoadGeneration,
                  webView === self.webView else { return }
            delegate?.readerViewDidFinishRepagination(self)
        } catch {
            guard !Task.isCancelled else { return }
            // 古い文書の JS 失敗で新しい文書の読み込み状態を壊さない
            guard generation == spineLoadGeneration else { return }
            if !preserveProgression {
                spineLoad.resetRecovery()
            }
            cancelPendingTextRangeRequest()
            spineLoad.isLoadingSpineItem = false
            pendingMediaOverlayHighlight = nil
            clearPendingSpineTurn()
            webView.alphaValue = 1
            delegate?.readerView(self, didFailWith: error)
        }
    }

    /// setup / repaginate の応答を状態へ写し、初回は読み込み中の gate を解いて
    /// 予約した target を適用する(runSetup の JS 応答直後。await を挟まない)
    private func settleDocument(after result: Any?, preserveProgression: Bool,
                                generation: Int) {
        if let dict = result as? [String: Any] {
            applySetupResult(dict)
        }
        if !preserveProgression {
            spineNavigationGate.dropExpectations(through: generation)
            // フレーム待ち中に次の移動が始まっても、この文書を復旧先にする。
            spineLoad.recovery.isShowingSetUpDocument = true
            spineLoad.recovery.settledLocator = nil
            spineLoad.recovery.isRecoveryLoad = false
            // cooViewer-oxr.23: 新文書の target が発行する pageChanged は
            // 受けつつ、それ以前の旧文書通知だけを loading gate で捨てる。
            spineLoad.isLoadingSpineItem = false
            // 新しい文書にはまだ何も描いていない。読み込みの開始時に戻すと、打ち切られて
            // 残った前の文書の解除を省いてしまうので、setup を終えた今戻す。
            spineLoad.documentHasHighlights = false
            applyPendingTargetAfterSetup()
        }
        // 再ページ割りの経路では通常もう false(読み込み中は予約を見送る)。取り残しへの保険
        spineLoad.isLoadingSpineItem = false
        spineLoad.pendingTarget = .start
        // cooViewer-oxr.46 C40: ページ割りが決まった後に描き直す
        // (Range は文書に紐づくので、再ページ割りでも作り直す必要がある)。
        // applyHighlights は読み込み中には何も送らないので、上で解いた後に呼ぶ(Washi-6ui)
        applyHighlights()
        if let highlight = pendingMediaOverlayHighlight {
            pendingMediaOverlayHighlight = nil
            // 新しい章の最初の区間を、表示を戻す前に強調する。
            // setup 中の撮影予約は何もしないので、下の撮影にまとめる。
            mediaOverlayHighlight(fragmentID: highlight.fragmentID,
                                  cssClass: highlight.cssClass)
        }
        updateFurniture()
        scheduleCensusIfNeeded()  // メトリクス変化(フォント・寸法)に追従
    }

    /// 描画フレームを待ってから表示を戻し、控えを撮り直して持ち越しカバーを畳む
    /// (runSetup の末尾。await の後は世代と webView を確かめてから続ける)
    private func revealAfterSetup(webView: WKWebView, generation: Int) async {
        // 透明から戻すときは、描画フレームが 2 回進むのを待つ。直後はまだ前の
        // フレームが合成されていて、引き伸ばされた古い絵が一瞬見えるため。
        // 既に見えている再ページ割りでは待たない
        if webView.alphaValue < 1 {
            let wait = animationFrameWait
            _ = await TimeoutRace.run({ await wait(webView) },
                                      timeout: animationFrameWaitTimeout)
            guard generation == spineLoadGeneration,
                  webView === self.webView else { return }
        }
        webView.alphaValue = 1  // 持ち越しカバーがあればその下で戻る
        // 次の spine 遷移にそなえて控えを撮り直す(カバーを畳んだ後に走る)
        schedulePageCoverPrefetch()
        if let pending = turn.pendingSpineTurn, !pending.animated {
            // 控えのカバーは、新しいページが合成された今の時点で演出なしに畳む
            turn.pendingSpineTurn = nil
            foldTurnCover(pending.cover)
        } else if let pending = turn.pendingSpineTurn {
            await finishPendingSpineTurn(pending, webView: webView, generation: generation)
        }
    }

    /// cooViewer-oxr.48: JS の機能検出結果を公開状態へ写し、縦見開きの
    /// 単ページ縮退を診断可能にする。
    func applySetupResult(_ result: [String: Any]) {
        appliedSetupResultCount += 1
        // CSS の書字方向は JS の計測結果を使い、イベントごとの問い合わせを避ける。
        if let mode = result[.mode] as? String, mode != scrolledWheel.mode {
            scrolledWheel.reset(mode: mode)
        }
        if let count = result[.pageCount] as? Int {
            pageCountInItem = max(1, count)
        }
        isImagePage = result[.imagePage] as? Bool ?? false
        pagesPerScreen = max(1, result[.pagesPerScreen] as? Int ?? 1)
        if let measured = result[.firstPageOnRight] as? Bool {
            firstPageOnRight = measured
        }
        if let markers = result[.printPageMarkers] as? [[String: Any]] {
            printPageMarkers = Self.printPageMarkers(from: markers)
        }
        guard let supported = result[.supportsColumnAxis] as? Bool else { return }
        let shouldLog = columnAxisSupported && !supported && isSpread
            && ["vrl", "vlr"].contains(result[.mode] as? String ?? "")
        columnAxisSupported = supported
        if shouldLog {
            Self.logger.warning(
                "Vertical spread fell back to one page because column-axis is unsupported")
        }
    }

    /// setup / pageChanged の printPageMarkers([{ label, page }])を読む。
    /// cooViewer-oxr.38: JS の文書順を保ち、壊れた値だけを捨てる。
    static func printPageMarkers(from markers: [[String: Any]]) -> [PrintPageMarker] {
        markers.compactMap { marker in
            guard let label = marker["label"] as? String, !label.isEmpty,
                  let page = marker["page"] as? Int, page >= 0 else {
                return nil
            }
            return PrintPageMarker(label: label, page: page)
        }
    }
}
