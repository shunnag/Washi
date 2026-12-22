import Foundation

/// メディアオーバーレイ(SMIL)再生の公開 API と、コントローラが使う内部フック。
/// 再生・一時停止・停止と、テキストのハイライト/ページ追従を仲介する
extension EPUBReaderView {
    /// media:active-class の既定(本が宣言していないとき)
    static let defaultActiveClass = "-epub-media-overlay-active"

    /// 現在の spine 項目がメディアオーバーレイ(音声同期)を持つか
    ///
    /// Whether the current spine item has a media overlay (synchronized audio).
    public var hasMediaOverlayForCurrentItem: Bool {
        mediaOverlay(forSpineIndex: currentSpineIndex) != nil
    }

    /// 表示中の本の、spine 項目に対応するオーバーレイ。直近の 1 件を使い回す。
    /// ホストはメニューを開くたびに `hasMediaOverlayForCurrentItem` を見て、再生の開始も
    /// 同じ SMIL を 2〜3 回引く。そのたびにメインスレッドで展開と XML 解析をしていた
    /// (Washi-6ui)。朗読 1 冊分の SMIL は大きいので 2 件以上は持たない。読めなかった結果は、
    /// 取消しや一時的な失敗かもしれないので残さない。
    func mediaOverlay(forSpineIndex index: Int) -> MediaOverlay? {
        guard let publication,
              let path = publication.mediaOverlayPath(forSpineIndex: index) else { return nil }
        if let cached = parsedMediaOverlayCache, cached.basePath == path { return cached }
        guard let overlay = publication.mediaOverlay(forSpineIndex: index) else { return nil }
        parsedMediaOverlayCache = overlay
        return overlay
    }

    /// この本のどこかにメディアオーバーレイがあるか
    ///
    /// Whether any part of this book has a media overlay.
    public var hasMediaOverlays: Bool {
        publication?.hasMediaOverlays ?? false
    }

    /// メディアオーバーレイを再生中か
    ///
    /// Whether a media overlay is currently playing.
    public var isPlayingMediaOverlay: Bool {
        mediaOverlayController?.isPlaying ?? false
    }

    /// メディアオーバーレイの再生を開始/再開する。現在の項目が音声を持たない
    /// ときは何もしない。項目末尾では次の音声付き項目へ連続再生する
    ///
    /// Starts or resumes media overlay playback. Does nothing if the current
    /// spine item has no audio. At the end of the item, playback continues
    /// with the next item that has audio.
    public func playMediaOverlay() {
        mediaOverlayCommandGeneration &+= 1
        guard let publication, hasMediaOverlayForCurrentItem else { return }
        if let controller = mediaOverlayController {
            if controller.isPlaying { return }
            // 一時停止後に別の章へ移動していたら、その章の先頭から始め直す
            // (古い章の音声を再開しない)
            if controller.spineIndex == currentSpineIndex {
                controller.resume()
            } else {
                controller.play(fromSpineIndex: currentSpineIndex)
            }
            return
        }
        configuredMediaOverlayController(for: publication)
            .play(fromSpineIndex: currentSpineIndex)
    }

    /// 現在のコントローラ(無ければ本の active-class で新しく作る)に、設定の
    /// 再生速度と読み飛ばし種別を写して返す
    private func configuredMediaOverlayController(
        for publication: EPUBPublication
    ) -> MediaOverlayController {
        let activeClass = publication.metadata.mediaOverlayActiveClass
            ?? Self.defaultActiveClass
        let controller = mediaOverlayController
            ?? MediaOverlayController(reader: self, publication: publication,
                                      activeClass: activeClass)
        controller.playbackRate = settings.mediaOverlayPlaybackRate
        controller.skippedTypes = settings.mediaOverlaySkippedTypes
        mediaOverlayController = controller
        return controller
    }

    // cooViewer-oxr.46 C26
    /// 章の先頭ではなく、現在のページに本文が見えているクリップから
    /// 読み上げを開始する。ページ内に読み上げ対象が
    /// なければ、章の先頭から始める。
    ///
    /// Starts narration at the clip whose text is visible on the current page,
    /// instead of at the start of the chapter.
    /// Falls back to the chapter start when nothing on the page is narrated.
    public func playMediaOverlayFromCurrentPage() async {
        mediaOverlayCommandGeneration &+= 1
        let command = mediaOverlayCommandGeneration
        guard let publication,
              let overlay = mediaOverlay(forSpineIndex: currentSpineIndex)
        else { return }
        let sourceSpineIndex = currentSpineIndex
        let sourceContext = mediaOverlayDocumentContext()
        func belongsToSourceSpine(_ par: MediaOverlay.Parallel) -> Bool {
            guard let href = par.textHref else { return false }
            let document = ContainerPath.documentPart(of: href)
            if document.isEmpty { return true }
            guard let path = ContainerPath.resolve(base: overlay.basePath,
                                                   href: document) else {
                return false
            }
            return publication.spineIndex(forContainerPath: path) == sourceSpineIndex
        }
        let candidates = overlay.parallels.enumerated().compactMap {
            index, par -> (index: Int, identifier: String)? in
            guard belongsToSourceSpine(par), let href = par.textHref,
                  let identifier = ContainerPath.fragment(of: href) else { return nil }
            return (index, identifier)
        }
        // Swift 6.0.3 / Xcode 16.2 で通すため、ローカル関数をクロージャで呼ぶ。
        var parIndex = overlay.parallels.firstIndex(where: { belongsToSourceSpine($0) }) ?? 0
        if !candidates.isEmpty,
           let result = await callWashiReturning(
               "return __washi.firstVisibleIdentifier(ids);",
               arguments: ["ids": candidates.map(\.identifier)]),
           let visible = result as? String,
           let candidate = candidates.first(where: { $0.identifier == visible }) {
            parIndex = candidate.index
        }
        // JS の往復は stop()・別の再生コマンド・ページ送り・spine の読み込み・
        // 本の差し替えより長引きうる。古い応答で、その新しい文脈の読み上げを
        // 始めてはならない。
        guard !Task.isCancelled,
              command == mediaOverlayCommandGeneration,
              sourceContext == mediaOverlayDocumentContext(),
              self.publication === publication else { return }
        _ = startMediaOverlay(publication: publication,
                              atSpineIndex: sourceSpineIndex,
                              parIndex: parIndex)
    }

    /// メディアオーバーレイの再生位置(spine 項目 + クリップ番号)。
    /// ホストが聴取の中断位置を保存するために使う。アイドル時は `nil`。
    ///
    /// The media-overlay playback position (spine item + clip index), for a host
    /// that persists where the reader stopped listening. `nil` when idle.
    public var mediaOverlayPosition: (spineIndex: Int, parIndex: Int)? {
        mediaOverlayController?.position
    }

    /// 保存した位置から読み上げを再開する(``mediaOverlayPosition`` を参照)。
    /// 指定した spine 項目にメディアオーバーレイがなければ false を返す。
    ///
    /// Resumes narration at a saved position (see ``mediaOverlayPosition``).
    /// Returns false when the book has no overlay at that spine item.
    @discardableResult
    public func playMediaOverlay(atSpineIndex index: Int, parIndex: Int) -> Bool {
        mediaOverlayCommandGeneration &+= 1
        guard let publication else { return false }
        return startMediaOverlay(publication: publication,
                                 atSpineIndex: index, parIndex: parIndex)
    }

    @discardableResult
    private func startMediaOverlay(publication: EPUBPublication,
                                   atSpineIndex index: Int,
                                   parIndex: Int) -> Bool {
        guard self.publication === publication,
              mediaOverlay(forSpineIndex: index) != nil else { return false }
        configuredMediaOverlayController(for: publication)
            .play(fromSpineIndex: index, parIndex: parIndex)
        return true
    }

    /// 一時停止(ハイライトは残す)
    ///
    /// Pauses playback, keeping the highlight.
    public func pauseMediaOverlay() {
        mediaOverlayCommandGeneration &+= 1
        mediaOverlayController?.pause()
    }

    /// 停止してハイライトを消す
    ///
    /// Stops playback and clears the highlight.
    public func stopMediaOverlay() {
        mediaOverlayCommandGeneration &+= 1
        mediaOverlayController?.stop()
    }

    /// 再生⇔一時停止のトグル
    ///
    /// Toggles between playback and pause.
    public func toggleMediaOverlayPlayback() {
        if isPlayingMediaOverlay { pauseMediaOverlay() } else { playMediaOverlay() }
    }

    // MARK: - コントローラ用の内部フック

    /// 指定断片へハイライトを移し、必要ならそのページへめくる(id=nil で解除)。
    /// 断片 id・クラス名は EPUB 由来(信頼できない)ので、文字列連結ではなく
    /// callAsyncJavaScript の引数として渡し WebKit に完全にエスケープさせる
    /// (手動 \\・' エスケープでは \n・\r・U+2028・U+2029 を取りこぼす)
    func mediaOverlayHighlight(fragmentID: String?, cssClass: String) {
        guard !deferMediaOverlayHighlightIfLoading(fragmentID: fragmentID, cssClass: cssClass)
        else { return }
        let idArg: Any
        if let fragmentID { idArg = fragmentID } else { idArg = NSNull() }
        // 同じ文書の断片への go(to:) と再生開始が同じターンに重なると、
        // 強調の showPage より後に Task 経由の showFragment が走って最終ページを決める。
        // この端の場合の順序の変化は許容する(Washi-lgt)。
        sendWashiNow("return __washi.mediaOverlayHighlight(id, cls);",
                     arguments: ["id": idArg, "cls": cssClass])
        // 撮り直しが章送りに間に合わなくても控えなしにせず、前の控えで送るため捨てない。
        // 境界の画面でだけ撮るかは既存のガードが決める。区間が続くと前の予約を取り消し、
        // 最後の撮影にまとめる。読み込み中は撮らず、runSetup の撮影に任せる。
        schedulePageCoverPrefetchAfterFrames()
    }

    /// 連続再生で次の項目へ移動する(先頭から表示)
    /// 表示不能な章への移動は拒否する。現在項目が変わらないことを既存の
    /// コントローラが検出し、表示と同期できない再生を終了する(Washi-k0x)。
    func navigateForMediaOverlay(toSpineIndex index: Int) {
        guard let publication,
              publication.readingOrder.indices.contains(index) else { return }
        goToContainerPath(publication.readingOrder[index].containerPath,
                          fragment: nil, recordsHistory: false)
    }

    /// 再生状態の変化を delegate へ通知
    func mediaOverlayPlayingChanged(_ isPlaying: Bool) {
        delegate?.readerView(self, isPlayingMediaOverlayDidChange: isPlaying)
    }

    /// 本の末尾まで再生し終えた
    func mediaOverlayDidFinish() {
        delegate?.readerViewMediaOverlayDidFinish(self)
    }

    func mediaOverlayDocumentContext() -> MediaOverlayDocumentContext {
        MediaOverlayDocumentContext(
            publication: publication.map { ObjectIdentifier($0) },
            navigationRequest: navigationRequestGeneration,
            spineLoad: spineLoadGeneration,
            spineIndex: currentSpineIndex,
            pageInItem: pageInItem)
    }

    /// 読み込み中は旧文書の読み上げハイライトを消さず、最後の要求を保留する。
    func deferMediaOverlayHighlightIfLoading(fragmentID: String?, cssClass: String) -> Bool {
        guard spineLoad.isLoadingSpineItem else { return false }
        pendingMediaOverlayHighlight = (fragmentID, cssClass)
        return true
    }
}
