import AppKit
import OSLog
import WebKit

// このファイルは EPUBReaderView の状態の一覧表: stored property は extension に
// 置けないため、すべての stored property と didSet、状態を持つ入れ子型、init と
// ライフサイクルをここに集め、各責務の処理は EPUBReaderView+*.swift の extension に置く。
// NSView や @objc メソッドの override が extension にあるのは、上位クラスのメソッドが
// Objective-C だからで、Swift だけのメンバーではできない(クラス本体へ戻さないこと)。

/// WKWebView ベースの EPUB リーダービュー。
/// リフローコンテンツは `ReaderScripts` のページ割りで描画し、
/// 固定レイアウトのコンテンツは pageZoom とフレーム調整により、
/// 縦横比を保って ICB 内に収める。
/// 余白はネイティブ側で実現する(webView のインセット配置とレイヤーの
/// 背景)。これにより CSS マルチカラムの座標計算を単純に保つ。
///
/// An EPUB reader view (WKWebView-based).
/// Reflowable content is drawn via `ReaderScripts` pagination; fixed-layout
/// content is aspect-fitted into its ICB (pageZoom + frame adjustment).
/// Margins are realized natively (inset placement of the webView + layer
/// background), which keeps the CSS multicol coordinate math simple.
@MainActor
public final class EPUBReaderView: NSView {
    static let logger = Logger(
        subsystem: "org.cocoadialog.Washi", category: "EPUBReaderView")

    // スクロール表示の地図: 連続スクロール(scrolled-continuous / roll)は
    // EPUBScrollDocument が章をつないだ 1 文書として表示し、その JS は
    // ReaderScripts+ContinuousScroll にある。リーダー側でスクロール表示に固有の分岐は
    // 次の箇所だけ:
    // - loadedScrollGroup / scrollProgression(読み込み状態): つないだ章の範囲と進行率
    // - isRollItem(+Loading): roll 項目は余白なしで全面に置く
    // - spineLoadURL(+Loading): scrolledContinuous では scrollDocumentURL を読む
    // - advanceSpine(+Navigation): 章ではなく群(group)の端へ進む
    // - setupOptionsJSON(+Layout): EPUBScrollDocument.options で章の一覧を足す
    // - go(to:textRange:)(+Selection): roll 項目でもテキスト範囲の移動を許す
    // - censusProgressionDivisions(+Census): 群の途中の章は count 分割で進行率を出す
    // - scrollFailure(+ScriptBridge): 遅延読み込みの失敗を delegate へ伝える

    public internal(set) var publication: EPUBPublication? {
        didSet {
            // page-list と読み上げの解析結果は本に紐づく(EPUBPublication は不変)
            if oldValue !== publication {
                resolvedPrintPageListCache = nil
                parsedMediaOverlayCache = nil
                scrollConfigurationCache = nil
            }
        }
    }
    public weak var delegate: (any EPUBReaderViewDelegate)?

    /// 現在の正規化済みテキスト選択。選択が空、または始点と終点が
    /// 同じ場合は `nil`。
    ///
    /// The current normalized text selection, or `nil` when the selection is
    /// empty or collapsed.
    public internal(set) var currentSelection: EPUBTextSelection?

    // cooViewer-oxr.46 C40
    /// 本文に重ねて描画する、保存済みのハイライトとメモ。
    ///
    /// Saved highlights (and notes) to draw over the book.
    ///
    /// `spineIndex` または `idref` が表示中の項目と一致するものだけを
    /// 描画する。残りも保持するため、ページをめくった際に追加の
    /// やり取りなしで表示できる。描画には CSS Custom Highlight API を使い、
    /// 本の DOM を変更せず、範囲が重なっても要素を入れ子にしない。
    /// 錨は抽出本文の UTF-16 範囲なので、文字サイズ・ビューポート・
    /// テーマを変えてもずれない。
    ///
    /// Only the ones whose `spineIndex` (or `idref`) matches the item on screen
    /// are drawn; the rest are kept so a page turn shows them without another
    /// round trip. Drawing uses the CSS Custom Highlight API, so the book's DOM
    /// is never modified and overlapping ranges do not nest elements.
    /// Anchors are extracted-text UTF-16 ranges, so they survive font-size,
    /// viewport and theme changes.
    ///
    /// 一覧はホストが持ち、開いている本とは結び付かない。`unload()` は一覧を
    /// 空にするが、本を開いたまま `load(publication:at:)` で別の本へ替えても
    /// 一覧は残り、前の本の範囲が新しい本に描かれうる。`load` で本を替える
    /// ホストは、一覧も差し替える。読み込みの前に設定した一覧は、章の
    /// 読み込みが終わり次第描かれる。
    ///
    /// The list belongs to the host and is not tied to a publication.
    /// `unload()` clears it, but `load(publication:at:)` over an open book keeps
    /// it, so ranges of the previous book may be drawn in the new one. A host
    /// that switches books with `load` must replace the list. A list assigned
    /// before a load is drawn as soon as the chapter is loaded.
    public var highlights: [EPUBHighlight] = [] {
        didSet {
            guard highlights != oldValue else { return }
            applyHighlights()
            // 現在の項目に描くハイライトが変わったときだけ撮り直す。撮り直すまでは前の控えを残す
            // (控えなしで地色が見えるより害が小さい。検索の例のように別の章のハイライトを
            // 設定してすぐ移動しても控えを使える)。
            if highlightsOnCurrentItem(oldValue) != highlightsOnCurrentItem(highlights) {
                schedulePageCoverPrefetchAfterFrames()
            }
        }
    }

    /// 出版物のページリストで宣言された印刷ページのラベル(文書順)。
    ///
    /// Print page labels declared by the publication's page list, in document
    /// order.
    public var printPageLabels: [String] {
        resolvedPrintPageList.map { $0.item.title }
    }

    /// 確定した読書位置、またはそれ以前にある最後の印刷ページマーカー。
    ///
    /// The last print page marker at or before the settled reading position.
    public internal(set) var currentPrintPage: String?

    public var settings = EPUBReaderSettings() {
        didSet { applySettingsChange(from: oldValue) }
    }

    var webView: WKWebView?
    var schemeHandler: EPUBSchemeHandler?
    var messageProxy: MessageProxy?

    struct PrintPageMarker: Equatable {
        let label: String
        let page: Int
    }
    var printPageMarkers: [PrintPageMarker] = []
    /// 本の page-list を文書順に平坦化し、各項目の spine 番号を解決したもの。
    /// 連続スクロールでは scroll イベントごと(ProMotion で毎秒 ~120 回)に
    /// updateCurrentPrintPage が走るので、本ごとに一度だけ作って保持する
    /// (publication の didSet で捨てる。resolvedPrintPageList が遅延構築する)
    struct ResolvedPrintPage {
        let item: EPUBNavItem
        let spineIndex: Int?
    }
    var resolvedPrintPageListCache: [ResolvedPrintPage]?
    /// 直近に解析した SMIL 1 件(`mediaOverlay(forSpineIndex:)` が使う)
    var parsedMediaOverlayCache: MediaOverlay?
    /// テスト用: applySetupResult を適用した累計回数(連続スクロールの
    /// pageChanged で同じ markers を読み飛ばすことの観測点)
    var appliedSetupResultCount = 0

    var accessibilityShouldReduceMotion: Bool {
        accessibilityReduceMotionOverride
            ?? NSWorkspace.shared.accessibilityDisplayShouldReduceMotion
    }
    var accessibilityAnnouncementTask: Task<Void, Never>?
    struct SettledPageIdentity: Equatable {
        let spineIndex: Int
        let page: Int
        let pageCount: Int
    }
    var lastAnnouncedPage: SettledPageIdentity?

    /// ノンブル(各ページの下部中央に素のページ番号。Apple Books 風)。
    /// 見開き時は左右 1 つずつ、単ページ時は先頭だけ使う
    let pageNumberLabels = [NSTextField(labelWithString: ""),
                                    NSTextField(labelWithString: "")]
    /// 現在ページが「画像 1 枚だけのページ」(表紙等)か。ノンブルを隠す
    var isImagePage = false
    /// 画像 1 枚だけの項目(表紙・挿絵)か。項目の読み込み時に publication から判定するので、
    /// JS のページ割り結果を待つ ``isImagePage`` と違い、最初のページ割りの前に決まる。
    var isImageOnlyItem = false
    /// 実行時の 1 画面あたりのページ数(1 = 単ページ / 2 = 見開き)。
    /// 画像 1 枚だけのページでは見開きモードでも 1 になる。見開きの
    /// 切り替えには ``plannedPagesPerScreen`` または
    /// ``toggleColumnMode()`` を使う。
    ///
    /// Run-time number of pages per screen (1 = single page / 2 = spread).
    /// Single-image pages report 1 even in spread mode; use
    /// ``plannedPagesPerScreen`` or ``toggleColumnMode()`` for a spread toggle.
    public internal(set) var pagesPerScreen = 1

    /// この WebKit が縦組みの見開きに必要な column-axis 機能を
    /// サポートするかどうか。未対応のエンジンでは単ページに切り替わる。
    ///
    /// Whether this WebKit supports the column-axis feature required for
    /// vertical two-page spreads. Unsupported engines fall back to one page.
    public internal(set) var columnAxisSupported = true
    /// JS が実測した先頭読書スロット。OPF の綴じ方向と本文 CSS が食い違う本でも、
    /// 可視ページとネイティブのノンブルを同じ側へ置く(cooViewer-oxr.58)。
    var firstPageOnRight = false

    // MARK: - 読み込み状態

    /// 現在の読書位置。
    ///
    /// Current position
    public internal(set) var currentSpineIndex = 0
    public internal(set) var pageInItem = 0
    public internal(set) var pageCountInItem = 1
    var isFixedLayoutItem = false
    /// スクロール表示の進行率(0...1。JS の pageChanged が付ける)。ページ表示では nil で、
    /// currentLocator はページ番号から進行率を出す
    var scrollProgression: Double?
    /// スクロールコンテナ文書が保持する章の spine 範囲(通常の文書では nil)。
    /// 大きな連続表示 group の縮退後もコンテナを使うので、表示 flow とは別に管理する。
    /// spineIndex 付きの JS 通知はこの範囲の章からだけ受け入れる
    var loadedScrollGroup: Range<Int>?
    var effectiveFlow: RenditionFlow {
        currentScrollConfiguration?.flow ?? .auto
    }
    /// currentSpineIndex の項目の scrollConfiguration。連続表示では群の全項目を調べる走査に
    /// なり、ホイールと scroll イベントのたびに尋ねられるので、直前の 1 項目分を覚える。
    /// 覚えた項目の番号が違えば調べ直すので、currentSpineIndex を書き換える側は何もしなくて
    /// よく、読み込み中も新しい項目の答えになる。読み込んだ文書の範囲である
    /// loadedScrollGroup とは別に持つ(Washi-6ui)
    var currentScrollConfiguration: (range: Range<Int>, flow: RenditionFlow)? {
        guard let publication else { return nil }
        if let cached = scrollConfigurationCache, cached.spineIndex == currentSpineIndex {
            return (cached.range, cached.flow)
        }
        let configuration = publication.scrollConfiguration(containing: currentSpineIndex)
        scrollConfigurationScanCount += 1
        scrollConfigurationCache = (currentSpineIndex, configuration.range, configuration.flow)
        return configuration
    }
    /// 上の答えを項目の番号と一緒に持つ(publication の didSet で捨てる)
    var scrollConfigurationCache: (spineIndex: Int, range: Range<Int>, flow: RenditionFlow)?
    /// テスト用: scrollConfiguration の走査を起こした累計回数
    var scrollConfigurationScanCount = 0

    /// 過去に記録した移動位置へ戻れるかどうか。
    ///
    /// Whether a previously recorded navigation position is available.
    public internal(set) var canGoBack = false
    /// cooViewer-oxr.31: ページめくりとは分離したジャンプ履歴を有限に保つ。
    var navigationHistory: [EPUBLocator] = []
    static let navigationHistoryLimit = 50

    /// 読み込み完了時に適用する表示位置
    enum PendingTarget {
        case start
        case end
        case progression(Double)
        case fragment(String)
        case textRange(utf16Offset: Int, utf16Length: Int, fallbackProgression: Double)

        /// 保存した位置にテキストの錨があれば同じ文へ、無ければ進行率へ戻る。
        /// 再オープン・go(to:)・読み込み失敗からの復旧が同じアンカーを使う
        init(restoring locator: EPUBLocator) {
            if let offset = locator.textOffset {
                self = .textRange(utf16Offset: offset, utf16Length: 1,
                                  fallbackProgression: locator.progression)
            } else {
                self = .progression(locator.progression)
            }
        }

        /// setup 後の exact landing を待つ textRange か
        var isTextRange: Bool {
            if case .textRange = self { return true }
            return false
        }
    }
    struct PendingTextRangeRequest {
        let id: UUID
        let continuation: CheckedContinuation<EPUBTextRangeLanding?, Never>
    }
    var pendingTextRangeRequest: PendingTextRangeRequest?
    var textRangeTask: Task<Void, Never>?

    /// spine 項目の読み込みの進行状態。unload では丸ごと既定値へ戻す
    struct SpineLoadState {
        /// 読み込みの失敗から戻る先。setup 済みの文書を離れた後も、その文書を
        /// 復旧先として覚えておく
        struct RecoveryState {
            /// setup 済みの文書を離れる最初の移動元。読み込みの置き換え中も保持する。
            var settledLocator: EPUBLocator?
            var isShowingSetUpDocument = false
            var isRecoveryLoad = false
        }

        /// 未キャッシュの画像判定。ロード発行と並走し、初回 setup の前にだけ待つ。
        /// 中断時は取消済みの Task を残し、同じ世代の遅い setup も止める。
        var imageClassificationTask: Task<Bool, Never>?
        var isSettingUp = false
        /// spine 項目の読み込み中(旧文書から届く境界イベントを捨てて
        /// 章の飛び越しを防ぐ)
        var isLoadingSpineItem = false
        var recovery = RecoveryState()
        var pendingTarget: PendingTarget = .start
        /// 復元先(復元完了まで currentLocator の答えとして使う。復元前の保存で
        /// 位置が (0,0) に潰れるのを防ぐ)
        var pendingRestoreLocator: EPUBLocator?
        /// テキストの錨への着地待ち(cooViewer-mzvd)。textRange の target を予約してから
        /// locateAndShow が終わるまで true。この間の pageChanged は状態には写すが、
        /// didMoveTo と pendingRestoreLocator の解除だけ見送る(章頭などの一時的な位置を
        /// ホストに保存させない)。着地後は JS に位置を再報告させる(reportPosition)
        var isAwaitingTextAnchorLanding = false
        /// setup を終えた文書へハイライトを送ったことがあるか。あれば、空になったことも
        /// 送って解除する
        var documentHasHighlights = false
        /// 読み込み前に決め、didCommit で当てる WebView の矩形と倍率
        var pendingWebViewLayout: (frame: NSRect, zoom: CGFloat, generation: Int)?
        /// spine の読み込みを始めてからコミットまでの間か(置き換えた前の読み込みの
        /// コミットでも終わる)。前の文書が見えているのでノンブルを隠す
        /// (新しい項目の番号を前のページの上に出さない)
        /// この間に次の読み込みが始まったら、取り置いた控えを引き継ぐ(Washi-3b1)
        var isAwaitingCommit = false
        /// 最後にコミットした文書の章(連続表示ではつないだ群、ほかは 1 章)
        var committedChapters: Range<Int>?

        /// 復旧先を忘れる(WebView の作り直し・復旧できない失敗・WebContent の終了)
        mutating func resetRecovery() {
            recovery = RecoveryState()
        }
    }
    var spineLoad = SpineLoadState()

    /// spine 読み込みの世代。loadSpineItem のたびに進める。
    /// runSetup は「開始時と各 await 後」に世代一致を確認し、高速なページ
    /// 送りで古いセットアップが新しい文書の状態(pendingTarget・
    /// isLoadingSpineItem・復元位置)を消費・破壊しないようにする
    var spineLoadGeneration = 0
    /// cooViewer-oxr.46 C35: setup ごとに更新する文書の印。JS からの通知に
    /// 同じ値が付いていなければ、差し替え前の文書からの遅配とみなして捨てる。
    /// (isLoadingSpineItem のガードは「読み込み中」しか見ないため、新文書が
    /// 確定した後に届く旧文書の report を弾けない)
    var currentDocumentToken: String { "g\(spineLoadGeneration)" }
    /// 印を持たない通知(古い注入・ラスタライザ経路)は従来どおり受け入れる
    func isFromCurrentDocument(_ dict: [String: Any]) -> Bool {
        guard let token = dict["token"] as? String else { return true }
        return token == currentDocumentToken
    }
    // delegate 通知中の load/go は新しい要求。外側の旧要求を続行させない。
    var navigationRequestGeneration: UInt = 0

    func beginNavigationRequest() -> UInt {
        navigationRequestGeneration &+= 1
        return navigationRequestGeneration
    }
    /// 現在有効なナビゲーション(didFinish/didFail の遅延配達を、後続の
    /// loadSpineItem 後に古い文書ぶんとして無視するための同一性チェック)
    var currentNavigation: WKNavigation?
    /// loadSpineItem 自身の .other と文書内遷移の .other を区別する
    var spineNavigationGate = SpineNavigationGate()

    // MARK: - 入力

    /// ネイティブキー横取りのローカルモニタ(forwardsKeyEventsNatively)
    var keyEventMonitor: Any?
    var isRoutingKeyDown = false
    // WebKit は未処理キーを同じ NSEvent で NSApp へ再送する。
    // 弱い同一性キーで配達結果を保持し、再送・同期再入でも delegate は一度にする。
    let nativeKeyResults = NSMapTable<NSEvent, NSNumber>(
        keyOptions: [.weakMemory, .objectPointerPersonality], valueOptions: .strongMemory)

    /// ピンチ開始時の倍率(確定は指を離したとき)
    var pinchBaseFontScale: Double?

    /// 余白で押し下げた時刻と位置(解放時にクリックかドラッグ・長押しかを判定する)
    struct MarginPress {
        var time: TimeInterval = 0
        var location = NSPoint.zero
    }
    var marginPress = MarginPress()

    /// 余白と WebView の上(ページ表示)のホイール/トラックパッドを
    /// 「1 ジェスチャ = 1 ページ」に量子化するラッチ。
    /// 定数(0.25 秒の静穏・±50 の蓄積・非精密デルタの ×40・軸のラッチ)は
    /// cooViewer が同じ値を持つので変えない
    struct WheelTurnLatch {
        var accumulator: CGFloat = 0
        var lastTime: TimeInterval = 0
        var latched = false
        var horizontal = false
        /// 読み込み開始で true。そのとき続いていたジェスチャ(と慣性)が読み込み後も
        /// 続く間は、行き先がスクロール表示でも WebView に渡さずラッチだけに回す
        /// (渡すと、現れたばかりの章が慣性の残りで先頭(戻るときは末尾)から動く)
        var holdsLoadGesture = false

        /// `event` が読み込みの前から続くジェスチャの続きか。新しいジェスチャの
        /// 始まり(began・mayBegin)・0.25 秒の静穏・ラッチの解除で保持を解き、
        /// 以後は次の読み込みまで false(スクロール表示で受け続けることはない)
        mutating func continuesLoadGesture(_ event: NSEvent) -> Bool {
            guard holdsLoadGesture else { return false }
            if !latched || event.phase == .began || event.phase == .mayBegin
                || event.timestamp - lastTime > 0.25 {
                holdsLoadGesture = false
            }
            return holdsLoadGesture
        }

        /// ホイールイベントを蓄積し、1 ページぶんに達したら軸と向きを返す
        /// (ラッチ中・蓄積が足りない間は nil)
        mutating func register(_ event: NSEvent) -> (horizontal: Bool, positive: Bool)? {
            // 「1 ジェスチャ = 1 ページ」量子化(250ms 静穏で解除・
            // 軸は最初のイベントで確定)。慣性はラッチが飲み込む
            if event.timestamp - lastTime > 0.25 {
                latched = false
                accumulator = 0
                horizontal =
                    abs(event.scrollingDeltaX) > abs(event.scrollingDeltaY)
            }
            lastTime = event.timestamp
            guard !latched else { return nil }
            let scale: CGFloat = event.hasPreciseScrollingDeltas ? 1 : WheelInput.pixelsPerLine
            accumulator += scale * (horizontal
                ? event.scrollingDeltaX : event.scrollingDeltaY)
            guard abs(accumulator) >= 50 else { return nil }
            let positive = accumulator > 0
            accumulator = 0
            latched = true
            return (horizontal, positive)
        }
    }
    var wheelTurnLatch = WheelTurnLatch()
    var scrolledWheel = ScrolledWheelState()

    // MARK: - メディアオーバーレイ

    /// メディアオーバーレイ(SMIL)再生エンジン(再生時に生成)
    var mediaOverlayController: MediaOverlayController?
    /// 読み込み中の読み上げハイライトは旧文書へ送らず、新文書の setup 後に適用する。
    /// 解除(fragmentID が nil)も保持し、読み込み中は最後の要求だけを使う。
    var pendingMediaOverlayHighlight: (fragmentID: String?, cssClass: String)?
    /// `playMediaOverlayFromCurrentPage()` の JS 応答より後に届いた操作が、
    /// 古い応答から再生を開始しないためのコマンド世代。
    var mediaOverlayCommandGeneration: UInt = 0
    struct MediaOverlayDocumentContext: Equatable {
        let publication: ObjectIdentifier?
        let navigationRequest: UInt
        let spineLoad: Int
        let spineIndex: Int
        let pageInItem: Int
    }

    // MARK: - カバーと転換

    /// めくり演出と spine 遷移のカバーの状態
    struct TurnState {
        /// めくりアニメーションのオーバーレイ(spine 切替時に掃除)
        var turnOverlays: [NSView] = []
        var pendingSpineTurn: PendingSpineTurn?
        /// カバー同一性 → 時間切れ回収タスク。所有権を失った(上書きされた)カバーも
        /// membership で回収するため、pendingSpineTurn ではなくカバーごとに持つ。
        /// 演出中(runTurnEffect)や仕上げ時は明示 cancel してスライド途中で
        /// カバーを引き剥がさない
        var spineTurnTimeouts: [ObjectIdentifier: Task<Void, Never>] = [:]
        /// 直前のめくり時刻(高速連打時はアニメーションを省略して即めくり)
        var lastTurnDate = Date.distantPast
        // 直近に予約した演出処理。テストは固定時間の sleep でなく、この終了を待つ。
        var lastAnimatedTurnTask: Task<Void, Never>?
    }
    var turn = TurnState()

    /// spine 遷移中に地色を見せないための、現在ページの控えの状態
    struct PageCoverState {
        /// 控えは常に 1 枚だけ持つ(等倍なので全画面では数十 MB になる)
        var prefetchedPageCover: PrefetchedPageCover?
        var pageCoverPrefetchTask: Task<Void, Never>?
        var pageCoverPrefetchRetries = 0
        /// spine を離れる直前に、離れるページのものと確認できた控え。didCommit で貼る
        var armedSpineCover: PrefetchedPageCover?
    }
    var pageCover = PageCoverState()

    /// めくりカバー掲示中はライブのノンブルを隠す。番号はカバー(全面合成)に
    /// 焼き込み済みで、カバーはラベルより背面に入るため、隠さないと演出中に
    /// ライブ側の新番号と焼き込みの旧番号が二重に見える。章の読み込み中も
    /// カバーが隠すので、ラベルが新しい項目の「1」へ戻る瞬間は見えない
    var furnitureSuppressed = false {
        didSet { if furnitureSuppressed != oldValue { updateFurniture() } }
    }

    // MARK: - レイアウトと再ページ割り

    /// 再ページ割りの予約と、不可視中に畳んだレイアウトの状態
    struct RepaginationState {
        /// セットアップ実行中に届いた再ページ割り要求(捨てずに後追い実行する)
        var pendingRepaginate = false
        var repaginateWork: Task<Void, Never>?
        var lastLaidOutSize: CGSize = .zero
        /// cooViewer-oxr.54: 不可視中に畳んだレイアウトを、再表示時に一度だけ行う。
        var pendingVisibleLayout = false
    }
    var repagination = RepaginationState()

    /// FXL の viewport キャッシュ(layoutFixedItem がリサイズ毎に XHTML を
    /// 再パースしないため)
    struct FixedLayoutViewportCache {
        var sizes: [Int: CGSize] = [:]
        /// cooViewer-oxr.50: device-* viewport は寸法でなく種別だけをキャッシュし、
        /// 実寸は毎回現在の表示領域から取る。
        var deviceSizedItems: Set<Int> = []

        /// 項目の viewport 寸法(初回は XHTML を解析してキャッシュする)
        mutating func viewport(forSpineIndex index: Int, available: CGSize,
                               publication: EPUBPublication) -> CGSize {
            if deviceSizedItems.contains(index) {
                return available
            }
            if let cached = sizes[index] {
                return cached
            }
            let info = try? publication.fixedLayoutInfo(forSpineIndex: index)
            if info?.viewportIsDeviceSized == true {
                deviceSizedItems.insert(index)
                return available
            }
            let viewport = FixedLayoutViewport.declared(info, deviceSize: available)
            // Washi-1mg: 取消しによる仮寸法は残さず、破損時の既定寸法は再利用する。
            if !Task.isCancelled { sizes[index] = viewport }
            return viewport
        }
    }
    var fxlViewportCache = FixedLayoutViewportCache()

    // MARK: - census

    /// 現在のメトリクスでの各 spine 項目のページ数(実測完了までは nil)。
    /// 文字サイズ、ウインドウ寸法、見開きモードが変わるたびに再実測する。
    ///
    /// Page count of each spine item at the current metrics (nil until the
    /// measurement completes). Re-measured whenever the font size, window
    /// dimensions, or spread mode change.
    public internal(set) var pageCensus: [Int]?

    /// 全文ページ数の実測(census)の状態。本に紐づくので本の差し替えで丸ごと戻す
    struct CensusState {
        var engine: EPUBPaginationCensus?
        var task: Task<Void, Never>?
        /// テストでは待機を差し替え、初回の即開始と再実測の合流を決定的に検証する。
        var debounceSleep: @MainActor () async throws -> Void = {
            try await Task.sleep(for: .milliseconds(300))
        }
        /// 計測時のメトリクスキー(census 用オプション JSON。sortedKeys で決定的)
        var key: String?
        /// メトリクスキー → 実測結果(フォントを行き来したときの再計測を省く)。
        /// 上限付きで、表示中のキーは追い出さない
        var cache = CensusKeyedStore<[Int]>()
        /// メトリクスキー → 中断した実測が測り終えていた先頭部分。非表示・
        /// ウインドウ離脱・タイムアウトで止まった census を、同じキーの次回に
        /// 続きから測るための控え(大きい本で毎回 spine 先頭から測り直さない)。
        /// 項目ごとのページ数は(本, キー, spine 位置)だけで決まるので、
        /// 本が替われば CensusState ごと捨て、キーが違えば使わない
        var partialCounts = CensusKeyedStore<[Int]>()
        /// ライブリサイズ中に届いた予約の控え。終了時に最終キーで一度だけ予約する
        var deferredForLiveResize = false
        /// テスト用: 実測タスクを起動した回数(ライブリサイズ後に 1 回だけ
        /// 始まることの観測点)
        var startCount = 0
        /// メトリクスごとの実測失敗台帳(2-strike + TTL)。上限を超えたキーは
        /// 再スケジュールしない(壊れた spine を持つ本で runSetup のたびに 15 秒
        /// タイムアウトを繰り返さないため)が、TTL 経過で赦して再挑戦させる
        /// (一時要因で欠けたページ数がセッション中ずっと出ないのを防ぐ)
        var failures = CensusFailureLedger()
    }
    var census = CensusState()

    var thumbnailRenderer: EPUBScreenThumbnailRenderer?

    /// オフスクリーン WebKit 処理(census と画面サムネイル)の省エネ方針。既定の
    /// ``EPUBOffscreenEnergyPolicy/unrestricted`` は従来どおり。実行中に変えると
    /// 次の spine 項目/ジョブから反映され、ページ数と画像は変わらない。
    /// 本を差し替えても保たれる。
    ///
    /// Energy policy for the offscreen WebKit work (census and screen
    /// thumbnails). The default ``EPUBOffscreenEnergyPolicy/unrestricted``
    /// behaves exactly as before. Changing it at run time applies from the next
    /// spine item or job; page counts and images are unaffected. The value
    /// survives loading another book.
    public var offscreenEnergyPolicy: EPUBOffscreenEnergyPolicy {
        get { offscreenEnergyPacer.policy }
        set { offscreenEnergyPacer.policy = newValue }
    }

    /// 省エネ方針の実体。census エンジンとサムネイルレンダラへ渡して共有するので、
    /// 本の差し替えで CensusState が戻っても方針は保たれる
    let offscreenEnergyPacer = EPUBOffscreenEnergyPacer()

    // MARK: - WebContent 再読込

    /// WebContent 終了後の再読み込みの状態。同一 spine の短時間ループを有限にする
    struct WebContentReloadState {
        var limiter = WebContentReloadLimiter()
        var pendingDelay: Duration?
        var task: Task<Void, Never>?
        var requestCount = 0
        var attemptCount = 0
    }
    var webContentReload = WebContentReloadState()

    // MARK: - テスト用の差し替え点

    /// 描画フレームを 2 回待つ処理。テストで差し替えられる
    var animationFrameWait: @MainActor (WKWebView) async -> Void = { webView in
        await EPUBReaderView.waitForWashiScript(
            "await new Promise(r => requestAnimationFrame(() => requestAnimationFrame(r))); return true;",
            in: webView)
    }

    /// 描画フレームの待ちを打ち切るまでの時間。テストで差し替えられる
    var animationFrameWaitTimeout = Duration.milliseconds(600)

    /// 読み上げの通知までの待ち。テストで差し替えられる
    var accessibilityAnnouncementDelay: Duration = .milliseconds(150)

    /// テスト用: ウインドウが画面に出ているかを OS の遮蔽判定に依らず決める。
    /// 画面外に置いたテストウインドウは遮蔽扱いで、控えを撮らないため
    var isWindowOnScreenOverride: Bool?

    /// テスト用: ライブリサイズ中かを、実際のウインドウ操作に依らず決める
    /// (XCTest から本物のライブリサイズは起こせない)
    var isInLiveResizeOverride: Bool?

    // cooViewer-oxr.37
    /// テスト用: VoiceOver プロセスへ依存せず、確定したアナウンス文字列を捕捉する。
    var accessibilityAnnouncementHandler: ((String) -> Void)?
    /// テスト用: 読み上げ文の言語を OS の設定に依らず決める
    var accessibilityPreferredLanguageOverride: String?
    /// テスト用: コントラスト増加の設定を OS に依らず決める
    var accessibilityIncreaseContrastOverride: Bool? {
        didSet { accessibilityDisplayOptionsDidChange() }
    }
    /// テスト用: 色以外の区別の設定を OS に依らず決める
    var accessibilityDifferentiateWithoutColorOverride: Bool? {
        didSet { accessibilityDisplayOptionsDidChange() }
    }
    /// テスト用: 視差効果を減らす設定を OS に依らず決める。
    /// OS の設定を変更せず、演出の有無と取り消しを両方検証する。
    /// 未指定なら常に現在のアクセシビリティ設定に従う。
    var accessibilityReduceMotionOverride: Bool?

    /// テスト用: JS との境界だけを差し替え、実 WebKit なしでアンカー移動と取消を検証する。
    var textRangeLocationHandler: ((Int, Int) async -> EPUBTextRangeLanding?)?
    /// テスト用: 送り出す JS を捕捉する(実 WebKit なしで評価内容を検証する)
    var scriptEvaluationHandler: ((String) -> Void)?
    /// テスト用: WebKit が読み込みを開始しない場合を、実際の再読み込みと組み合わせて検証する。
    var spineLoadHandler: ((URLRequest) -> WKNavigation?)?

    /// 初回読み込みの前に用意する通信ルール。テストではインスタンスごと差し替える。
    var networkLockdown = NetworkLockdownRuleList.shared
    /// 現在の WebView に対する準備が完了したか(失敗時の描画継続も含む)。
    var networkLockdownReady = false
    var networkLockdownTask: Task<Void, Never>?

    // MARK: - ライフサイクル

    public override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        commonInit()
    }

    public required init?(coder: NSCoder) {
        super.init(coder: coder)
        commonInit()
    }

    private func commonInit() {
        wantsLayer = true
        for label in pageNumberLabels {
            label.font = .monospacedDigitSystemFont(ofSize: 11, weight: .regular)
            label.alignment = .center
            label.lineBreakMode = .byTruncatingTail
            label.isHidden = true
            // cooViewer-oxr.37: ノンブルは独立要素にせず reader の value とする。
            label.setAccessibilityElement(false)
            addSubview(label)
        }
        setAccessibilityElement(true)
        setAccessibilityRole(.group)
        updateAccessibilityMetadata()
        NSWorkspace.shared.notificationCenter.addObserver(
            self,
            selector: #selector(accessibilityDisplayOptionsDidChange),
            name: NSWorkspace.accessibilityDisplayOptionsDidChangeNotification,
            object: nil)
        // ファイルドロップはホスト(delegate)に委ねる(「別の本を開く」等)
        registerForDraggedTypes([.fileURL])
        // ピンチ=フォント倍率(リフローの自然な拡大。認識器なら WKWebView 上の
        // ジェスチャも確実に届く)
        addGestureRecognizer(NSMagnificationGestureRecognizer(
            target: self, action: #selector(handleMagnification(_:))))
        applyTheme()
    }
}
