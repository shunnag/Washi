/// Washi-6ui: SetupOptionsPinningTests の期待値。手で編集しない
/// (書き出し方は SetupOptionsPinningTests の説明を参照)。
enum SetupOptionsPins {
    static let values: [String: String] = [
        "css/colored/dark":
            ##"sha256:231bb0959e306dfab9d6b2a12708fbb86eb23234a5c5550f213302af8d6820fb"##,
        "css/colored/dark+contrast":
            ##"sha256:6fa23af59ae68cbb4d655facdb937fd4ec31efeb9f6a612b92c93150481d8caf"##,
        "css/colored/dark+contrast+differentiate":
            ##"sha256:1352c4db2c9681ec872ac511dfc77756159e37d578d8e2d4908c2ff6ff3857ba"##,
        "css/colored/dark+differentiate":
            ##"sha256:a829e471e781ebea29f30cd09b87b4d28689f8c51b2217a4b8eea8c8710cddfa"##,
        "css/colored/font":
            ##""##,
        "css/colored/layout":
            ##""##,
        "css/colored/light":
            ##"sha256:b63edb3971e3bac800522663d74d77b313f519b080bcbe77e31d2bec81a14584"##,
        "css/colored/light+contrast":
            ##"sha256:c1661e1b639570a1a9ea5cd7dcb3e94ae48ce3f7aca4c3bdd46197ae22ab9686"##,
        "css/colored/light+contrast+differentiate":
            ##"sha256:189eb7230aada04afa759e59e09977dd0e5e1ae49fa7c1494d66ba777643734e"##,
        "css/colored/light+differentiate":
            ##"sha256:bd68c3aae656480933fea26273628c551a5f722c5bfc4c32b1faa0d24c3bf771"##,
        "css/default/dark":
            "#1a1a1c #d5d5d0\n:root { color-scheme: dark; }\nhtml { background-color: #1a1a1c !important; }\nbody { background-color: transparent !important; }\nbody { color: #d5d5d0; }\na { color: #7fb2ff; }\nimg.washi-glyph { filter: invert(1) !important; }\n:where(svg:not(svg *):not([fill]):not([style*=\"fill\" i])) { fill: currentColor; }\n:where(svg:is([stroke=\"black\" i], [stroke=\"#000\" i], [stroke=\"#000000\" i]), svg :is([stroke=\"black\" i], [stroke=\"#000\" i], [stroke=\"#000000\" i])) { stroke: currentColor; }\n",
        "css/default/dark+contrast":
            ##"sha256:6fa23af59ae68cbb4d655facdb937fd4ec31efeb9f6a612b92c93150481d8caf"##,
        "css/default/dark+contrast+differentiate":
            ##"sha256:1352c4db2c9681ec872ac511dfc77756159e37d578d8e2d4908c2ff6ff3857ba"##,
        "css/default/dark+differentiate":
            ##"sha256:6e9551fbc9e391c3b5bfcbb03449714b45560b793bb28858ac5baad2ebc80027"##,
        "css/default/font":
            ##""##,
        "css/default/layout":
            ##""##,
        "css/default/light":
            "#ffffff -\n:root { color-scheme: light; }\nhtml { background-color: #ffffff !important; }\n",
        "css/default/light+contrast":
            ##"sha256:c1661e1b639570a1a9ea5cd7dcb3e94ae48ce3f7aca4c3bdd46197ae22ab9686"##,
        "css/default/light+contrast+differentiate":
            ##"sha256:189eb7230aada04afa759e59e09977dd0e5e1ae49fa7c1494d66ba777643734e"##,
        "css/default/light+differentiate":
            ##"sha256:d65bdb7a0bbe7dd1eba8fc23192a324b7b7b82b758dec8940e5b05e8243f5cb7"##,
        "css/readable/dark":
            ##"sha256:4fd63c6409226a4d51c0f170341643a5ce025d98b4362fc544560866c4188711"##,
        "css/readable/dark+contrast":
            ##"sha256:ed4c611ac10744fc208589a9f96fdf95fb3d7ace8a84bacd452aaaac4d8c506c"##,
        "css/readable/dark+contrast+differentiate":
            ##"sha256:c45f14087e833ee04b4cab972b462b9dc3108e275b53bd71db8b686ae342dbb8"##,
        "css/readable/dark+differentiate":
            ##"sha256:7d13f690e214be82c37a1aa63d821f250b03e031b2398c8905e73b23bf4134e3"##,
        "css/readable/font":
            ##""##,
        "css/readable/layout":
            "/* washi-font-scale: 0.75 */\n",
        "css/readable/light":
            ##"sha256:37c5381367f3efe4474546a35254a5586ef38a32433770a8425193801502b967"##,
        "css/readable/light+contrast":
            ##"sha256:248f07fb63fe13fbae705f465a7c92e78e34ce4261590abd386358a3aeae0c96"##,
        "css/readable/light+contrast+differentiate":
            ##"sha256:8915df7ccfd8a308ebc5cf73366cbb76797db0c988cb8414ef0039d6b192597f"##,
        "css/readable/light+differentiate":
            ##"sha256:50be5e974b2332f4adf71c4b27c32a1cefd3bb08ae06505e5c7e78698770aa81"##,
        "css/typography/dark":
            ##"sha256:14adca6196a9699ecbc9ba4bab9f7487e666eef8379d93c76ae92ee4682af7ce"##,
        "css/typography/dark+contrast":
            ##"sha256:ae8d5544a5605b23832a8a8f0f1b0756a5a862330b58a57c37cda3fe90f22772"##,
        "css/typography/dark+contrast+differentiate":
            ##"sha256:7e5e8c4844fecff73fb9f1f9cad720b378b336465e87430338b40cbf0f7cea11"##,
        "css/typography/dark+differentiate":
            ##"sha256:41d30f4d02008eebde189c13a20655ea095f28d5493314d902969712997257ec"##,
        "css/typography/font":
            "@layer washi-reader-default { :where(html) { font-family: \"Hiragino Mincho ProN\", serif; } }\n",
        "css/typography/layout":
            "@namespace epub url(http://www.idpf.org/2007/ops);\naside[epub|type~=\"footnote\"], aside[epub|type~=\"endnote\"], aside[epub|type~=\"rearnote\"], aside[role=\"doc-footnote\"], aside[role=\"doc-endnote\"] { display: none !important; }\n/* washi-font-scale: 1.25 */\nhtml { --washi-line-height-scale: 1.5; }\nbody * { line-height: calc(var(--washi-line-height-base, 1.6) * var(--washi-line-height-scale)) !important; }\nhtml:not(.washi-vertical) body, html:not(.washi-vertical) body * { letter-spacing: 0.125em !important; }\np { margin-block-end: 0.5em !important; }\nbody, body *:not(code):not(pre):not(kbd):not(samp) { font-family: \"Quote\\\" Back\\\\slash改行\", serif !important; }\nrt, rp { display: none !important; }\np { text-indent: 1em; } /* 利用者 </style> */",
        "css/typography/light":
            ##"sha256:f582df01aa0451b68775fd4b4ae882deb4ba0dc16d381a80b9616f3d8b194b99"##,
        "css/typography/light+contrast":
            ##"sha256:9f1c8bd4ef5342b6b4c9579b1b7bab75801a178853dd4e070729173c00cd9ceb"##,
        "css/typography/light+contrast+differentiate":
            ##"sha256:32d3247e28748eb20690fc7520356516934074da988024936f0a21f7fe5337a9"##,
        "css/typography/light+differentiate":
            ##"sha256:14b94b9b1c0afdda3049317959ba7687af81b8c2dcaf15010195ba4c9ebb4fa2"##,
        "degenerate/inside-insets/auto/key":
            ##"{"_washiMetrics":{"columnMode":0,"singleBottom":36,"singleLeft":48,"singleRight":44,"singleTop":40,"spreadBottom":28,"spreadLeft":72,"spreadRight":68,"spreadTop":32,"viewportHeight":50,"viewportWidth":60},"allowsScriptedContent":false,"defaultFontCSS":"@layer washi-reader-default { :where(html) { font-family: \"Hiragino Mincho ProN\", serif; } }\n","engine":5,"fixedLayout":false,"flow":"auto","fontScale":1.25,"gap":32,"gutter":44,"height":1,"keysEnabled":false,"spread":false,"userCSS":"@namespace epub url(http:\/\/www.idpf.org\/2007\/ops);\naside[epub|type~=\"footnote\"], aside[epub|type~=\"endnote\"], aside[epub|type~=\"rearnote\"], aside[role=\"doc-footnote\"], aside[role=\"doc-endnote\"] { display: none !important; }\n\/* washi-font-scale: 1.25 *\/\nhtml { --washi-line-height-scale: 1.5; }\nbody * { line-height: calc(var(--washi-line-height-base, 1.6) * var(--washi-line-height-scale)) !important; }\nhtml:not(.washi-vertical) body, html:not(.washi-vertical) body * { letter-spacing: 0.125em !important; }\np { margin-block-end: 0.5em !important; }\nbody, body *:not(code):not(pre):not(kbd):not(samp) { font-family: \"Quote\\\" Back\\\\slash改行\", serif !important; }\nrt, rp { display: none !important; }\np { text-indent: 1em; } \/* 利用者 <\/style> *\/","width":1}"##,
        "degenerate/inside-insets/auto/plan":
            ##"sha256:62a4feba30349339ab5fe53087c199f5894a1d2b0adc94877f98a6c71f075e69"##,
        "degenerate/inside-insets/auto/plan-full":
            ##"sha256:fd5334a36bac1c6ccc3ce68adb1a43ea4433fb1830deca2827ef10e5573e16ed"##,
        "degenerate/inside-insets/auto/size":
            ##"1.0x1.0 pages=1 spread=false gap=32.0 gutter=44.0"##,
        "degenerate/inside-insets/double/key":
            ##"{"_washiMetrics":{"columnMode":2,"singleBottom":36,"singleLeft":48,"singleRight":44,"singleTop":40,"spreadBottom":28,"spreadLeft":72,"spreadRight":68,"spreadTop":32,"viewportHeight":50,"viewportWidth":60},"allowsScriptedContent":false,"defaultFontCSS":"@layer washi-reader-default { :where(html) { font-family: \"Hiragino Mincho ProN\", serif; } }\n","engine":5,"fixedLayout":false,"flow":"auto","fontScale":1.25,"gap":32,"gutter":44,"height":1,"keysEnabled":false,"spread":true,"userCSS":"@namespace epub url(http:\/\/www.idpf.org\/2007\/ops);\naside[epub|type~=\"footnote\"], aside[epub|type~=\"endnote\"], aside[epub|type~=\"rearnote\"], aside[role=\"doc-footnote\"], aside[role=\"doc-endnote\"] { display: none !important; }\n\/* washi-font-scale: 1.25 *\/\nhtml { --washi-line-height-scale: 1.5; }\nbody * { line-height: calc(var(--washi-line-height-base, 1.6) * var(--washi-line-height-scale)) !important; }\nhtml:not(.washi-vertical) body, html:not(.washi-vertical) body * { letter-spacing: 0.125em !important; }\np { margin-block-end: 0.5em !important; }\nbody, body *:not(code):not(pre):not(kbd):not(samp) { font-family: \"Quote\\\" Back\\\\slash改行\", serif !important; }\nrt, rp { display: none !important; }\np { text-indent: 1em; } \/* 利用者 <\/style> *\/","width":1}"##,
        "degenerate/inside-insets/double/plan":
            ##"sha256:f244eadf1a40d09aada8d65c4d58ef8560758507e27d4c88fda1a857ce9f0121"##,
        "degenerate/inside-insets/double/plan-full":
            ##"sha256:0e3096b8572d8c80e45d37a766f8b910d111378836619530a1c757f2877c7515"##,
        "degenerate/inside-insets/double/size":
            ##"1.0x1.0 pages=2 spread=true gap=32.0 gutter=44.0"##,
        "degenerate/inside-insets/single/key":
            ##"{"_washiMetrics":{"columnMode":1,"singleBottom":36,"singleLeft":48,"singleRight":44,"singleTop":40,"spreadBottom":28,"spreadLeft":72,"spreadRight":68,"spreadTop":32,"viewportHeight":50,"viewportWidth":60},"allowsScriptedContent":false,"defaultFontCSS":"@layer washi-reader-default { :where(html) { font-family: \"Hiragino Mincho ProN\", serif; } }\n","engine":5,"fixedLayout":false,"flow":"auto","fontScale":1.25,"gap":32,"gutter":44,"height":1,"keysEnabled":false,"spread":false,"userCSS":"@namespace epub url(http:\/\/www.idpf.org\/2007\/ops);\naside[epub|type~=\"footnote\"], aside[epub|type~=\"endnote\"], aside[epub|type~=\"rearnote\"], aside[role=\"doc-footnote\"], aside[role=\"doc-endnote\"] { display: none !important; }\n\/* washi-font-scale: 1.25 *\/\nhtml { --washi-line-height-scale: 1.5; }\nbody * { line-height: calc(var(--washi-line-height-base, 1.6) * var(--washi-line-height-scale)) !important; }\nhtml:not(.washi-vertical) body, html:not(.washi-vertical) body * { letter-spacing: 0.125em !important; }\np { margin-block-end: 0.5em !important; }\nbody, body *:not(code):not(pre):not(kbd):not(samp) { font-family: \"Quote\\\" Back\\\\slash改行\", serif !important; }\nrt, rp { display: none !important; }\np { text-indent: 1em; } \/* 利用者 <\/style> *\/","width":1}"##,
        "degenerate/inside-insets/single/plan":
            ##"sha256:e7469b0bed76876c84b3c09d05140307dc1f6f3e232dc7013019a0f943146a87"##,
        "degenerate/inside-insets/single/plan-full":
            ##"sha256:897784d33ea2f9ed1ac507077b29f22ddf896922d2857215145b109ec3d0730a"##,
        "degenerate/inside-insets/single/size":
            ##"1.0x1.0 pages=1 spread=false gap=32.0 gutter=44.0"##,
        "degenerate/no-height/auto/key":
            ##"{"_washiMetrics":{"columnMode":0,"singleBottom":36,"singleLeft":48,"singleRight":44,"singleTop":40,"spreadBottom":28,"spreadLeft":72,"spreadRight":68,"spreadTop":32,"viewportHeight":0,"viewportWidth":1440},"allowsScriptedContent":false,"defaultFontCSS":"@layer washi-reader-default { :where(html) { font-family: \"Hiragino Mincho ProN\", serif; } }\n","engine":5,"fixedLayout":false,"flow":"auto","fontScale":1.25,"gap":32,"gutter":91,"height":1,"keysEnabled":false,"spread":true,"userCSS":"@namespace epub url(http:\/\/www.idpf.org\/2007\/ops);\naside[epub|type~=\"footnote\"], aside[epub|type~=\"endnote\"], aside[epub|type~=\"rearnote\"], aside[role=\"doc-footnote\"], aside[role=\"doc-endnote\"] { display: none !important; }\n\/* washi-font-scale: 1.25 *\/\nhtml { --washi-line-height-scale: 1.5; }\nbody * { line-height: calc(var(--washi-line-height-base, 1.6) * var(--washi-line-height-scale)) !important; }\nhtml:not(.washi-vertical) body, html:not(.washi-vertical) body * { letter-spacing: 0.125em !important; }\np { margin-block-end: 0.5em !important; }\nbody, body *:not(code):not(pre):not(kbd):not(samp) { font-family: \"Quote\\\" Back\\\\slash改行\", serif !important; }\nrt, rp { display: none !important; }\np { text-indent: 1em; } \/* 利用者 <\/style> *\/","width":1300}"##,
        "degenerate/no-height/auto/plan":
            ##"sha256:026952aedb779b2fcda4b30478900bc5df8cf389ce76a6eacd9d1c6bf0972fa6"##,
        "degenerate/no-height/auto/plan-full":
            ##"sha256:e95ba136cad4234b42ddb0339e02d003d41b51bd52d1000d75e20ce51880e4c9"##,
        "degenerate/no-height/auto/size":
            ##"1300.0x1.0 pages=2 spread=true gap=32.0 gutter=91.0"##,
        "degenerate/no-height/double/key":
            ##"{"_washiMetrics":{"columnMode":2,"singleBottom":36,"singleLeft":48,"singleRight":44,"singleTop":40,"spreadBottom":28,"spreadLeft":72,"spreadRight":68,"spreadTop":32,"viewportHeight":0,"viewportWidth":1440},"allowsScriptedContent":false,"defaultFontCSS":"@layer washi-reader-default { :where(html) { font-family: \"Hiragino Mincho ProN\", serif; } }\n","engine":5,"fixedLayout":false,"flow":"auto","fontScale":1.25,"gap":32,"gutter":91,"height":1,"keysEnabled":false,"spread":true,"userCSS":"@namespace epub url(http:\/\/www.idpf.org\/2007\/ops);\naside[epub|type~=\"footnote\"], aside[epub|type~=\"endnote\"], aside[epub|type~=\"rearnote\"], aside[role=\"doc-footnote\"], aside[role=\"doc-endnote\"] { display: none !important; }\n\/* washi-font-scale: 1.25 *\/\nhtml { --washi-line-height-scale: 1.5; }\nbody * { line-height: calc(var(--washi-line-height-base, 1.6) * var(--washi-line-height-scale)) !important; }\nhtml:not(.washi-vertical) body, html:not(.washi-vertical) body * { letter-spacing: 0.125em !important; }\np { margin-block-end: 0.5em !important; }\nbody, body *:not(code):not(pre):not(kbd):not(samp) { font-family: \"Quote\\\" Back\\\\slash改行\", serif !important; }\nrt, rp { display: none !important; }\np { text-indent: 1em; } \/* 利用者 <\/style> *\/","width":1300}"##,
        "degenerate/no-height/double/plan":
            ##"sha256:8ca5cf2391b2a4a5b45f28dc6bff3987735237a66fe634725e5c4e27b40979a1"##,
        "degenerate/no-height/double/plan-full":
            ##"sha256:422e3f0b6f45463a0d2e1cb509c09d47291165d12b7caa3af92dbbcad6e25ab4"##,
        "degenerate/no-height/double/size":
            ##"1300.0x1.0 pages=2 spread=true gap=32.0 gutter=91.0"##,
        "degenerate/no-height/single/key":
            ##"{"_washiMetrics":{"columnMode":1,"singleBottom":36,"singleLeft":48,"singleRight":44,"singleTop":40,"spreadBottom":28,"spreadLeft":72,"spreadRight":68,"spreadTop":32,"viewportHeight":0,"viewportWidth":1440},"allowsScriptedContent":false,"defaultFontCSS":"@layer washi-reader-default { :where(html) { font-family: \"Hiragino Mincho ProN\", serif; } }\n","engine":5,"fixedLayout":false,"flow":"auto","fontScale":1.25,"gap":32,"gutter":94,"height":1,"keysEnabled":false,"spread":false,"userCSS":"@namespace epub url(http:\/\/www.idpf.org\/2007\/ops);\naside[epub|type~=\"footnote\"], aside[epub|type~=\"endnote\"], aside[epub|type~=\"rearnote\"], aside[role=\"doc-footnote\"], aside[role=\"doc-endnote\"] { display: none !important; }\n\/* washi-font-scale: 1.25 *\/\nhtml { --washi-line-height-scale: 1.5; }\nbody * { line-height: calc(var(--washi-line-height-base, 1.6) * var(--washi-line-height-scale)) !important; }\nhtml:not(.washi-vertical) body, html:not(.washi-vertical) body * { letter-spacing: 0.125em !important; }\np { margin-block-end: 0.5em !important; }\nbody, body *:not(code):not(pre):not(kbd):not(samp) { font-family: \"Quote\\\" Back\\\\slash改行\", serif !important; }\nrt, rp { display: none !important; }\np { text-indent: 1em; } \/* 利用者 <\/style> *\/","width":1348}"##,
        "degenerate/no-height/single/plan":
            ##"sha256:e7e2e5bb424355cceac1262958dc4d600d62f263b3242d7545e9e08d07919a5d"##,
        "degenerate/no-height/single/plan-full":
            ##"sha256:c4bec1e768b22134d7c24eab0505e0f35f2dd8a0a4a478c84a24e6a4751cf3bc"##,
        "degenerate/no-height/single/size":
            ##"1348.0x1.0 pages=1 spread=false gap=32.0 gutter=94.0"##,
        "degenerate/subpixel/auto/key":
            ##"{"_washiMetrics":{"columnMode":0,"singleBottom":36,"singleLeft":48,"singleRight":44,"singleTop":40,"spreadBottom":28,"spreadLeft":72,"spreadRight":68,"spreadTop":32,"viewportHeight":0.25,"viewportWidth":0.5},"allowsScriptedContent":false,"defaultFontCSS":"@layer washi-reader-default { :where(html) { font-family: \"Hiragino Mincho ProN\", serif; } }\n","engine":5,"fixedLayout":false,"flow":"auto","fontScale":1.25,"gap":32,"gutter":44,"height":1,"keysEnabled":false,"spread":false,"userCSS":"@namespace epub url(http:\/\/www.idpf.org\/2007\/ops);\naside[epub|type~=\"footnote\"], aside[epub|type~=\"endnote\"], aside[epub|type~=\"rearnote\"], aside[role=\"doc-footnote\"], aside[role=\"doc-endnote\"] { display: none !important; }\n\/* washi-font-scale: 1.25 *\/\nhtml { --washi-line-height-scale: 1.5; }\nbody * { line-height: calc(var(--washi-line-height-base, 1.6) * var(--washi-line-height-scale)) !important; }\nhtml:not(.washi-vertical) body, html:not(.washi-vertical) body * { letter-spacing: 0.125em !important; }\np { margin-block-end: 0.5em !important; }\nbody, body *:not(code):not(pre):not(kbd):not(samp) { font-family: \"Quote\\\" Back\\\\slash改行\", serif !important; }\nrt, rp { display: none !important; }\np { text-indent: 1em; } \/* 利用者 <\/style> *\/","width":1}"##,
        "degenerate/subpixel/auto/plan":
            ##"sha256:e0e4e732048ecddc22e7cfeef73ca70a05db9e54b6d75e2326425b3eaeafdb97"##,
        "degenerate/subpixel/auto/plan-full":
            ##"sha256:e0e4e732048ecddc22e7cfeef73ca70a05db9e54b6d75e2326425b3eaeafdb97"##,
        "degenerate/subpixel/auto/size":
            ##"1.0x1.0 pages=1 spread=false gap=32.0 gutter=44.0"##,
        "degenerate/subpixel/double/key":
            ##"{"_washiMetrics":{"columnMode":2,"singleBottom":36,"singleLeft":48,"singleRight":44,"singleTop":40,"spreadBottom":28,"spreadLeft":72,"spreadRight":68,"spreadTop":32,"viewportHeight":0.25,"viewportWidth":0.5},"allowsScriptedContent":false,"defaultFontCSS":"@layer washi-reader-default { :where(html) { font-family: \"Hiragino Mincho ProN\", serif; } }\n","engine":5,"fixedLayout":false,"flow":"auto","fontScale":1.25,"gap":32,"gutter":44,"height":1,"keysEnabled":false,"spread":true,"userCSS":"@namespace epub url(http:\/\/www.idpf.org\/2007\/ops);\naside[epub|type~=\"footnote\"], aside[epub|type~=\"endnote\"], aside[epub|type~=\"rearnote\"], aside[role=\"doc-footnote\"], aside[role=\"doc-endnote\"] { display: none !important; }\n\/* washi-font-scale: 1.25 *\/\nhtml { --washi-line-height-scale: 1.5; }\nbody * { line-height: calc(var(--washi-line-height-base, 1.6) * var(--washi-line-height-scale)) !important; }\nhtml:not(.washi-vertical) body, html:not(.washi-vertical) body * { letter-spacing: 0.125em !important; }\np { margin-block-end: 0.5em !important; }\nbody, body *:not(code):not(pre):not(kbd):not(samp) { font-family: \"Quote\\\" Back\\\\slash改行\", serif !important; }\nrt, rp { display: none !important; }\np { text-indent: 1em; } \/* 利用者 <\/style> *\/","width":1}"##,
        "degenerate/subpixel/double/plan":
            ##"sha256:00619fdca3decc12eb277dad8b4a21430946e46133456f875fe06e917a8cb354"##,
        "degenerate/subpixel/double/plan-full":
            ##"sha256:00619fdca3decc12eb277dad8b4a21430946e46133456f875fe06e917a8cb354"##,
        "degenerate/subpixel/double/size":
            ##"1.0x1.0 pages=2 spread=true gap=32.0 gutter=44.0"##,
        "degenerate/subpixel/single/key":
            ##"{"_washiMetrics":{"columnMode":1,"singleBottom":36,"singleLeft":48,"singleRight":44,"singleTop":40,"spreadBottom":28,"spreadLeft":72,"spreadRight":68,"spreadTop":32,"viewportHeight":0.25,"viewportWidth":0.5},"allowsScriptedContent":false,"defaultFontCSS":"@layer washi-reader-default { :where(html) { font-family: \"Hiragino Mincho ProN\", serif; } }\n","engine":5,"fixedLayout":false,"flow":"auto","fontScale":1.25,"gap":32,"gutter":44,"height":1,"keysEnabled":false,"spread":false,"userCSS":"@namespace epub url(http:\/\/www.idpf.org\/2007\/ops);\naside[epub|type~=\"footnote\"], aside[epub|type~=\"endnote\"], aside[epub|type~=\"rearnote\"], aside[role=\"doc-footnote\"], aside[role=\"doc-endnote\"] { display: none !important; }\n\/* washi-font-scale: 1.25 *\/\nhtml { --washi-line-height-scale: 1.5; }\nbody * { line-height: calc(var(--washi-line-height-base, 1.6) * var(--washi-line-height-scale)) !important; }\nhtml:not(.washi-vertical) body, html:not(.washi-vertical) body * { letter-spacing: 0.125em !important; }\np { margin-block-end: 0.5em !important; }\nbody, body *:not(code):not(pre):not(kbd):not(samp) { font-family: \"Quote\\\" Back\\\\slash改行\", serif !important; }\nrt, rp { display: none !important; }\np { text-indent: 1em; } \/* 利用者 <\/style> *\/","width":1}"##,
        "degenerate/subpixel/single/plan":
            ##"sha256:c50fbf3a6d5607fc718efa7ea3c8cf2d3c4ebedcd7697271c2021873b1dc1390"##,
        "degenerate/subpixel/single/plan-full":
            ##"sha256:c50fbf3a6d5607fc718efa7ea3c8cf2d3c4ebedcd7697271c2021873b1dc1390"##,
        "degenerate/subpixel/single/size":
            ##"1.0x1.0 pages=1 spread=false gap=32.0 gutter=44.0"##,
        "degenerate/zero/auto/key":
            ##"{"_washiMetrics":{"columnMode":0,"singleBottom":36,"singleLeft":48,"singleRight":44,"singleTop":40,"spreadBottom":28,"spreadLeft":72,"spreadRight":68,"spreadTop":32,"viewportHeight":0,"viewportWidth":0},"allowsScriptedContent":false,"defaultFontCSS":"@layer washi-reader-default { :where(html) { font-family: \"Hiragino Mincho ProN\", serif; } }\n","engine":5,"fixedLayout":false,"flow":"auto","fontScale":1.25,"gap":32,"gutter":44,"height":1,"keysEnabled":false,"spread":false,"userCSS":"@namespace epub url(http:\/\/www.idpf.org\/2007\/ops);\naside[epub|type~=\"footnote\"], aside[epub|type~=\"endnote\"], aside[epub|type~=\"rearnote\"], aside[role=\"doc-footnote\"], aside[role=\"doc-endnote\"] { display: none !important; }\n\/* washi-font-scale: 1.25 *\/\nhtml { --washi-line-height-scale: 1.5; }\nbody * { line-height: calc(var(--washi-line-height-base, 1.6) * var(--washi-line-height-scale)) !important; }\nhtml:not(.washi-vertical) body, html:not(.washi-vertical) body * { letter-spacing: 0.125em !important; }\np { margin-block-end: 0.5em !important; }\nbody, body *:not(code):not(pre):not(kbd):not(samp) { font-family: \"Quote\\\" Back\\\\slash改行\", serif !important; }\nrt, rp { display: none !important; }\np { text-indent: 1em; } \/* 利用者 <\/style> *\/","width":1}"##,
        "degenerate/zero/auto/plan":
            ##"sha256:a3b5b8ee1b708ac0510431ed996e9de25d9b1be7938dcb7ab909246d3e3cafcd"##,
        "degenerate/zero/auto/plan-full":
            ##"sha256:a3b5b8ee1b708ac0510431ed996e9de25d9b1be7938dcb7ab909246d3e3cafcd"##,
        "degenerate/zero/auto/size":
            ##"1.0x1.0 pages=1 spread=false gap=32.0 gutter=44.0"##,
        "degenerate/zero/double/key":
            ##"{"_washiMetrics":{"columnMode":2,"singleBottom":36,"singleLeft":48,"singleRight":44,"singleTop":40,"spreadBottom":28,"spreadLeft":72,"spreadRight":68,"spreadTop":32,"viewportHeight":0,"viewportWidth":0},"allowsScriptedContent":false,"defaultFontCSS":"@layer washi-reader-default { :where(html) { font-family: \"Hiragino Mincho ProN\", serif; } }\n","engine":5,"fixedLayout":false,"flow":"auto","fontScale":1.25,"gap":32,"gutter":44,"height":1,"keysEnabled":false,"spread":true,"userCSS":"@namespace epub url(http:\/\/www.idpf.org\/2007\/ops);\naside[epub|type~=\"footnote\"], aside[epub|type~=\"endnote\"], aside[epub|type~=\"rearnote\"], aside[role=\"doc-footnote\"], aside[role=\"doc-endnote\"] { display: none !important; }\n\/* washi-font-scale: 1.25 *\/\nhtml { --washi-line-height-scale: 1.5; }\nbody * { line-height: calc(var(--washi-line-height-base, 1.6) * var(--washi-line-height-scale)) !important; }\nhtml:not(.washi-vertical) body, html:not(.washi-vertical) body * { letter-spacing: 0.125em !important; }\np { margin-block-end: 0.5em !important; }\nbody, body *:not(code):not(pre):not(kbd):not(samp) { font-family: \"Quote\\\" Back\\\\slash改行\", serif !important; }\nrt, rp { display: none !important; }\np { text-indent: 1em; } \/* 利用者 <\/style> *\/","width":1}"##,
        "degenerate/zero/double/plan":
            ##"sha256:b3924b220d8c84b0b68ac20a6c4a102f67bcfe869b350f101a5be78068b4663a"##,
        "degenerate/zero/double/plan-full":
            ##"sha256:b3924b220d8c84b0b68ac20a6c4a102f67bcfe869b350f101a5be78068b4663a"##,
        "degenerate/zero/double/size":
            ##"1.0x1.0 pages=2 spread=true gap=32.0 gutter=44.0"##,
        "degenerate/zero/single/key":
            ##"{"_washiMetrics":{"columnMode":1,"singleBottom":36,"singleLeft":48,"singleRight":44,"singleTop":40,"spreadBottom":28,"spreadLeft":72,"spreadRight":68,"spreadTop":32,"viewportHeight":0,"viewportWidth":0},"allowsScriptedContent":false,"defaultFontCSS":"@layer washi-reader-default { :where(html) { font-family: \"Hiragino Mincho ProN\", serif; } }\n","engine":5,"fixedLayout":false,"flow":"auto","fontScale":1.25,"gap":32,"gutter":44,"height":1,"keysEnabled":false,"spread":false,"userCSS":"@namespace epub url(http:\/\/www.idpf.org\/2007\/ops);\naside[epub|type~=\"footnote\"], aside[epub|type~=\"endnote\"], aside[epub|type~=\"rearnote\"], aside[role=\"doc-footnote\"], aside[role=\"doc-endnote\"] { display: none !important; }\n\/* washi-font-scale: 1.25 *\/\nhtml { --washi-line-height-scale: 1.5; }\nbody * { line-height: calc(var(--washi-line-height-base, 1.6) * var(--washi-line-height-scale)) !important; }\nhtml:not(.washi-vertical) body, html:not(.washi-vertical) body * { letter-spacing: 0.125em !important; }\np { margin-block-end: 0.5em !important; }\nbody, body *:not(code):not(pre):not(kbd):not(samp) { font-family: \"Quote\\\" Back\\\\slash改行\", serif !important; }\nrt, rp { display: none !important; }\np { text-indent: 1em; } \/* 利用者 <\/style> *\/","width":1}"##,
        "degenerate/zero/single/plan":
            ##"sha256:f97e90c0aeeebd51aee61169a53b9a68333deba4fd987a133240e5ba405b302e"##,
        "degenerate/zero/single/plan-full":
            ##"sha256:f97e90c0aeeebd51aee61169a53b9a68333deba4fd987a133240e5ba405b302e"##,
        "degenerate/zero/single/size":
            ##"1.0x1.0 pages=1 spread=false gap=32.0 gutter=44.0"##,
        "item/basic/0/census":
            ##"1328.0x792.0 {"_washiMetrics":{"columnMode":0,"singleBottom":52,"singleLeft":56,"singleRight":56,"singleTop":56,"spreadBottom":52,"spreadLeft":56,"spreadRight":56,"spreadTop":56,"viewportHeight":900,"viewportWidth":1440},"allowsScriptedContent":false,"defaultFontCSS":"","engine":5,"fixedLayout":false,"flow":"auto","fontScale":1,"gap":24,"gutter":93,"height":792,"keysEnabled":false,"skipPrintPageMarkers":true,"spread":true,"userCSS":"\/* setup-options-pin *\/","width":1328}"##,
        "item/basic/0/reader-dark":
            ##"sha256:6d60c94a21b2574cc7321088e890c8e5b7cb826aa7cedbde36c9c62068743f1d"##,
        "item/basic/0/reader-light":
            ##"{"defaultFontCSS":"","deferTaps":false,"documentToken":"TOKEN","fixedLayout":false,"flow":"auto","fontScale":1,"gap":24,"gutter":93,"height":792,"keysEnabled":true,"spread":true,"userCSS":":root { color-scheme: light; }\nhtml { background-color: #ffffff !important; }\n\/* setup-options-pin *\/","width":1328}"##,
        "item/basic/0/thumbnail-dark":
            ##"1328.0x792.0 {"_washiMetrics":{"columnMode":0,"singleBottom":52,"singleLeft":56,"singleRight":56,"singleTop":56,"spreadBottom":52,"spreadLeft":56,"spreadRight":56,"spreadTop":56,"viewportHeight":900,"viewportWidth":1440},"allowsScriptedContent":false,"defaultFontCSS":"","engine":5,"fixedLayout":false,"flow":"auto","fontScale":1,"gap":24,"gutter":93,"height":792,"keysEnabled":false,"spread":true,"userCSS":":root { color-scheme: dark; }\nhtml { background-color: #1a1a1c !important; }\nbody { background-color: transparent !important; }\nbody { color: #d5d5d0; }\na { color: #7fb2ff; }\nimg.washi-glyph { filter: invert(1) !important; }\n:where(svg:not(svg *):not([fill]):not([style*=\"fill\" i])) { fill: currentColor; }\n:where(svg:is([stroke=\"black\" i], [stroke=\"#000\" i], [stroke=\"#000000\" i]), svg :is([stroke=\"black\" i], [stroke=\"#000\" i], [stroke=\"#000000\" i])) { stroke: currentColor; }\n\/* setup-options-pin *\/","width":1328}"##,
        "item/basic/0/thumbnail-light":
            ##"sha256:4959e5b04d6b702957ded75cafd2a40902e1c2c03a59f126c46df3f40175c7d2"##,
        "item/basic/1/census":
            ##"1440.0x900.0 {"_washiMetrics":{"columnMode":0,"singleBottom":52,"singleLeft":56,"singleRight":56,"singleTop":56,"spreadBottom":52,"spreadLeft":56,"spreadRight":56,"spreadTop":56,"viewportHeight":900,"viewportWidth":1440},"allowsScriptedContent":false,"defaultFontCSS":"","engine":5,"fixedLayout":false,"flow":"auto","fontScale":1,"gap":24,"gutter":96,"height":900,"keysEnabled":false,"skipPrintPageMarkers":true,"spread":true,"userCSS":"\/* setup-options-pin *\/","width":1440}"##,
        "item/basic/1/reader-dark":
            ##"sha256:24eb12840b58bab6c2ba8469349d564ef3c29744a80a4ccd89a0271146cd1092"##,
        "item/basic/1/reader-light":
            ##"{"defaultFontCSS":"","deferTaps":false,"documentToken":"TOKEN","fixedLayout":false,"flow":"auto","fontScale":1,"gap":24,"gutter":96,"height":900,"keysEnabled":true,"spread":true,"userCSS":":root { color-scheme: light; }\nhtml { background-color: #ffffff !important; }\n\/* setup-options-pin *\/","width":1440}"##,
        "item/basic/1/thumbnail-dark":
            ##"1440.0x900.0 {"_washiMetrics":{"columnMode":0,"singleBottom":52,"singleLeft":56,"singleRight":56,"singleTop":56,"spreadBottom":52,"spreadLeft":56,"spreadRight":56,"spreadTop":56,"viewportHeight":900,"viewportWidth":1440},"allowsScriptedContent":false,"defaultFontCSS":"","engine":5,"fixedLayout":false,"flow":"auto","fontScale":1,"gap":24,"gutter":96,"height":900,"keysEnabled":false,"spread":true,"userCSS":":root { color-scheme: dark; }\nhtml { background-color: #1a1a1c !important; }\nbody { background-color: transparent !important; }\nbody { color: #d5d5d0; }\na { color: #7fb2ff; }\nimg.washi-glyph { filter: invert(1) !important; }\n:where(svg:not(svg *):not([fill]):not([style*=\"fill\" i])) { fill: currentColor; }\n:where(svg:is([stroke=\"black\" i], [stroke=\"#000\" i], [stroke=\"#000000\" i]), svg :is([stroke=\"black\" i], [stroke=\"#000\" i], [stroke=\"#000000\" i])) { stroke: currentColor; }\n\/* setup-options-pin *\/","width":1440}"##,
        "item/basic/1/thumbnail-light":
            ##"sha256:7b425bce41fdf0b24dcebbe6d0e8e7281929f9a76723cc146ba9a03557a63b4e"##,
        "item/basic/10/census":
            ##"1328.0x792.0 {"_washiMetrics":{"columnMode":0,"singleBottom":52,"singleLeft":56,"singleRight":56,"singleTop":56,"spreadBottom":52,"spreadLeft":56,"spreadRight":56,"spreadTop":56,"viewportHeight":900,"viewportWidth":1440},"allowsScriptedContent":false,"continuousItems":[{"index":10,"renderable":false,"roll":false,"url":"washi-epub:\/\/HOST\/OEBPS\/text\/c10.html"}],"defaultFontCSS":"","engine":5,"fixedLayout":false,"flow":"scrolled-continuous","fontScale":1,"gap":24,"gutter":93,"height":792,"keysEnabled":false,"skipPrintPageMarkers":true,"spineIndex":10,"spread":false,"userCSS":"\/* setup-options-pin *\/","width":1328}"##,
        "item/basic/10/thumbnail-dark":
            ##"1328.0x792.0 {"_washiMetrics":{"columnMode":0,"singleBottom":52,"singleLeft":56,"singleRight":56,"singleTop":56,"spreadBottom":52,"spreadLeft":56,"spreadRight":56,"spreadTop":56,"viewportHeight":900,"viewportWidth":1440},"allowsScriptedContent":false,"continuousItems":[{"index":7,"renderable":true,"roll":false,"url":"washi-epub:\/\/HOST\/OEBPS\/text\/c7.xhtml"},{"height":1280,"index":8,"renderable":true,"roll":true,"url":"washi-epub:\/\/HOST\/OEBPS\/text\/c8.xhtml","width":400},{"index":9,"renderable":false,"roll":false,"url":"washi-epub:\/\/HOST\/OEBPS\/text\/missing.xhtml"},{"index":10,"renderable":false,"roll":false,"url":"washi-epub:\/\/HOST\/OEBPS\/text\/c10.html"}],"defaultFontCSS":"","engine":5,"fixedLayout":false,"flow":"scrolled-continuous","fontScale":1,"gap":24,"gutter":93,"height":792,"keysEnabled":false,"spineIndex":10,"spread":false,"userCSS":":root { color-scheme: dark; }\nhtml { background-color: #1a1a1c !important; }\nbody { background-color: transparent !important; }\nbody { color: #d5d5d0; }\na { color: #7fb2ff; }\nimg.washi-glyph { filter: invert(1) !important; }\n:where(svg:not(svg *):not([fill]):not([style*=\"fill\" i])) { fill: currentColor; }\n:where(svg:is([stroke=\"black\" i], [stroke=\"#000\" i], [stroke=\"#000000\" i]), svg :is([stroke=\"black\" i], [stroke=\"#000\" i], [stroke=\"#000000\" i])) { stroke: currentColor; }\n\/* setup-options-pin *\/","width":1328}"##,
        "item/basic/10/thumbnail-light":
            ##"sha256:53f55853006480b07cf663fda0c200923a72cd5422945dc9316749bbf45dae54"##,
        "item/basic/2/census":
            ##"1328.0x792.0 {"_washiMetrics":{"columnMode":0,"singleBottom":52,"singleLeft":56,"singleRight":56,"singleTop":56,"spreadBottom":52,"spreadLeft":56,"spreadRight":56,"spreadTop":56,"viewportHeight":900,"viewportWidth":1440},"allowsScriptedContent":false,"defaultFontCSS":"","engine":5,"fixedLayout":false,"flow":"auto","fontScale":1,"gap":24,"gutter":93,"height":792,"keysEnabled":false,"skipPrintPageMarkers":true,"spread":false,"userCSS":"\/* setup-options-pin *\/","width":1328}"##,
        "item/basic/2/reader-dark":
            ##"sha256:b493ad4dbbdd01af7fca79e744fc50fa49bf955f1b7f95ee8214af7cf8332185"##,
        "item/basic/2/reader-light":
            ##"{"defaultFontCSS":"","deferTaps":false,"documentToken":"TOKEN","fixedLayout":false,"flow":"auto","fontScale":1,"gap":24,"gutter":93,"height":792,"keysEnabled":true,"spread":false,"userCSS":":root { color-scheme: light; }\nhtml { background-color: #ffffff !important; }\n\/* setup-options-pin *\/","width":1328}"##,
        "item/basic/2/thumbnail-dark":
            ##"1328.0x792.0 {"_washiMetrics":{"columnMode":0,"singleBottom":52,"singleLeft":56,"singleRight":56,"singleTop":56,"spreadBottom":52,"spreadLeft":56,"spreadRight":56,"spreadTop":56,"viewportHeight":900,"viewportWidth":1440},"allowsScriptedContent":false,"defaultFontCSS":"","engine":5,"fixedLayout":false,"flow":"auto","fontScale":1,"gap":24,"gutter":93,"height":792,"keysEnabled":false,"spread":false,"userCSS":":root { color-scheme: dark; }\nhtml { background-color: #1a1a1c !important; }\nbody { background-color: transparent !important; }\nbody { color: #d5d5d0; }\na { color: #7fb2ff; }\nimg.washi-glyph { filter: invert(1) !important; }\n:where(svg:not(svg *):not([fill]):not([style*=\"fill\" i])) { fill: currentColor; }\n:where(svg:is([stroke=\"black\" i], [stroke=\"#000\" i], [stroke=\"#000000\" i]), svg :is([stroke=\"black\" i], [stroke=\"#000\" i], [stroke=\"#000000\" i])) { stroke: currentColor; }\n\/* setup-options-pin *\/","width":1328}"##,
        "item/basic/2/thumbnail-light":
            ##"sha256:4957355a415b423182d98c2db965b4c62efd84bacb99330390b46b7164182a8a"##,
        "item/basic/3/reader-dark":
            ##"sha256:50d680280a1a3050a1150c6370fcb8a97e39823144464831e203784aecbce5a4"##,
        "item/basic/3/reader-light":
            ##"{"defaultFontCSS":"","deferTaps":false,"documentToken":"TOKEN","fixedLayout":true,"flow":"paginated","fontScale":1,"gap":24,"gutter":96,"height":0,"keysEnabled":true,"spread":true,"userCSS":":root { color-scheme: light; }\nhtml { background-color: #ffffff !important; }\n\/* setup-options-pin *\/","width":0}"##,
        "item/basic/4/census":
            ##"1328.0x792.0 {"_washiMetrics":{"columnMode":0,"singleBottom":52,"singleLeft":56,"singleRight":56,"singleTop":56,"spreadBottom":52,"spreadLeft":56,"spreadRight":56,"spreadTop":56,"viewportHeight":900,"viewportWidth":1440},"allowsScriptedContent":false,"defaultFontCSS":"","engine":5,"fixedLayout":false,"flow":"scrolled-doc","fontScale":1,"gap":24,"gutter":93,"height":792,"keysEnabled":false,"skipPrintPageMarkers":true,"spread":false,"userCSS":"\/* setup-options-pin *\/","width":1328}"##,
        "item/basic/4/reader-dark":
            ##"sha256:031f76189a0c6fd99abdd0d709962df0ced43dfd996ca0967722fdf5053365d4"##,
        "item/basic/4/reader-light":
            ##"{"defaultFontCSS":"","deferTaps":false,"documentToken":"TOKEN","fixedLayout":false,"flow":"scrolled-doc","fontScale":1,"gap":24,"gutter":93,"height":792,"keysEnabled":true,"spread":false,"userCSS":":root { color-scheme: light; }\nhtml { background-color: #ffffff !important; }\n\/* setup-options-pin *\/","width":1328}"##,
        "item/basic/4/thumbnail-dark":
            ##"1328.0x792.0 {"_washiMetrics":{"columnMode":0,"singleBottom":52,"singleLeft":56,"singleRight":56,"singleTop":56,"spreadBottom":52,"spreadLeft":56,"spreadRight":56,"spreadTop":56,"viewportHeight":900,"viewportWidth":1440},"allowsScriptedContent":false,"defaultFontCSS":"","engine":5,"fixedLayout":false,"flow":"scrolled-doc","fontScale":1,"gap":24,"gutter":93,"height":792,"keysEnabled":false,"spread":false,"userCSS":":root { color-scheme: dark; }\nhtml { background-color: #1a1a1c !important; }\nbody { background-color: transparent !important; }\nbody { color: #d5d5d0; }\na { color: #7fb2ff; }\nimg.washi-glyph { filter: invert(1) !important; }\n:where(svg:not(svg *):not([fill]):not([style*=\"fill\" i])) { fill: currentColor; }\n:where(svg:is([stroke=\"black\" i], [stroke=\"#000\" i], [stroke=\"#000000\" i]), svg :is([stroke=\"black\" i], [stroke=\"#000\" i], [stroke=\"#000000\" i])) { stroke: currentColor; }\n\/* setup-options-pin *\/","width":1328}"##,
        "item/basic/4/thumbnail-light":
            ##"sha256:947dde7b1f4bc2c14deef35ae7168420e9e282dbb00ba08b88b7af1cf6bf88fe"##,
        "item/basic/5/census":
            ##"1440.0x900.0 {"_washiMetrics":{"columnMode":0,"singleBottom":52,"singleLeft":56,"singleRight":56,"singleTop":56,"spreadBottom":52,"spreadLeft":56,"spreadRight":56,"spreadTop":56,"viewportHeight":900,"viewportWidth":1440},"allowsScriptedContent":false,"defaultFontCSS":"","engine":5,"fixedLayout":false,"flow":"auto","fontScale":1,"gap":24,"gutter":96,"height":900,"keysEnabled":false,"skipPrintPageMarkers":true,"spread":true,"userCSS":"\/* setup-options-pin *\/","width":1440}"##,
        "item/basic/5/reader-dark":
            ##"sha256:24eb12840b58bab6c2ba8469349d564ef3c29744a80a4ccd89a0271146cd1092"##,
        "item/basic/5/reader-light":
            ##"{"defaultFontCSS":"","deferTaps":false,"documentToken":"TOKEN","fixedLayout":false,"flow":"auto","fontScale":1,"gap":24,"gutter":96,"height":900,"keysEnabled":true,"spread":true,"userCSS":":root { color-scheme: light; }\nhtml { background-color: #ffffff !important; }\n\/* setup-options-pin *\/","width":1440}"##,
        "item/basic/5/thumbnail-dark":
            ##"1440.0x900.0 {"_washiMetrics":{"columnMode":0,"singleBottom":52,"singleLeft":56,"singleRight":56,"singleTop":56,"spreadBottom":52,"spreadLeft":56,"spreadRight":56,"spreadTop":56,"viewportHeight":900,"viewportWidth":1440},"allowsScriptedContent":false,"defaultFontCSS":"","engine":5,"fixedLayout":false,"flow":"auto","fontScale":1,"gap":24,"gutter":96,"height":900,"keysEnabled":false,"spread":true,"userCSS":":root { color-scheme: dark; }\nhtml { background-color: #1a1a1c !important; }\nbody { background-color: transparent !important; }\nbody { color: #d5d5d0; }\na { color: #7fb2ff; }\nimg.washi-glyph { filter: invert(1) !important; }\n:where(svg:not(svg *):not([fill]):not([style*=\"fill\" i])) { fill: currentColor; }\n:where(svg:is([stroke=\"black\" i], [stroke=\"#000\" i], [stroke=\"#000000\" i]), svg :is([stroke=\"black\" i], [stroke=\"#000\" i], [stroke=\"#000000\" i])) { stroke: currentColor; }\n\/* setup-options-pin *\/","width":1440}"##,
        "item/basic/5/thumbnail-light":
            ##"sha256:7b425bce41fdf0b24dcebbe6d0e8e7281929f9a76723cc146ba9a03557a63b4e"##,
        "item/basic/6/census":
            ##"1328.0x792.0 {"_washiMetrics":{"columnMode":0,"singleBottom":52,"singleLeft":56,"singleRight":56,"singleTop":56,"spreadBottom":52,"spreadLeft":56,"spreadRight":56,"spreadTop":56,"viewportHeight":900,"viewportWidth":1440},"allowsScriptedContent":false,"defaultFontCSS":"","engine":5,"fixedLayout":false,"flow":"auto","fontScale":1,"gap":24,"gutter":93,"height":792,"keysEnabled":false,"skipPrintPageMarkers":true,"spread":true,"userCSS":"\/* setup-options-pin *\/","width":1328}"##,
        "item/basic/6/reader-dark":
            ##"sha256:6d60c94a21b2574cc7321088e890c8e5b7cb826aa7cedbde36c9c62068743f1d"##,
        "item/basic/6/reader-light":
            ##"{"defaultFontCSS":"","deferTaps":false,"documentToken":"TOKEN","fixedLayout":false,"flow":"auto","fontScale":1,"gap":24,"gutter":93,"height":792,"keysEnabled":true,"spread":true,"userCSS":":root { color-scheme: light; }\nhtml { background-color: #ffffff !important; }\n\/* setup-options-pin *\/","width":1328}"##,
        "item/basic/6/thumbnail-dark":
            ##"1328.0x792.0 {"_washiMetrics":{"columnMode":0,"singleBottom":52,"singleLeft":56,"singleRight":56,"singleTop":56,"spreadBottom":52,"spreadLeft":56,"spreadRight":56,"spreadTop":56,"viewportHeight":900,"viewportWidth":1440},"allowsScriptedContent":false,"defaultFontCSS":"","engine":5,"fixedLayout":false,"flow":"auto","fontScale":1,"gap":24,"gutter":93,"height":792,"keysEnabled":false,"spread":true,"userCSS":":root { color-scheme: dark; }\nhtml { background-color: #1a1a1c !important; }\nbody { background-color: transparent !important; }\nbody { color: #d5d5d0; }\na { color: #7fb2ff; }\nimg.washi-glyph { filter: invert(1) !important; }\n:where(svg:not(svg *):not([fill]):not([style*=\"fill\" i])) { fill: currentColor; }\n:where(svg:is([stroke=\"black\" i], [stroke=\"#000\" i], [stroke=\"#000000\" i]), svg :is([stroke=\"black\" i], [stroke=\"#000\" i], [stroke=\"#000000\" i])) { stroke: currentColor; }\n\/* setup-options-pin *\/","width":1328}"##,
        "item/basic/6/thumbnail-light":
            ##"sha256:4959e5b04d6b702957ded75cafd2a40902e1c2c03a59f126c46df3f40175c7d2"##,
        "item/basic/7/census":
            ##"1328.0x792.0 {"_washiMetrics":{"columnMode":0,"singleBottom":52,"singleLeft":56,"singleRight":56,"singleTop":56,"spreadBottom":52,"spreadLeft":56,"spreadRight":56,"spreadTop":56,"viewportHeight":900,"viewportWidth":1440},"allowsScriptedContent":false,"continuousItems":[{"index":7,"renderable":true,"roll":false,"url":"washi-epub:\/\/HOST\/OEBPS\/text\/c7.xhtml"}],"defaultFontCSS":"","engine":5,"fixedLayout":false,"flow":"scrolled-continuous","fontScale":1,"gap":24,"gutter":93,"height":792,"keysEnabled":false,"skipPrintPageMarkers":true,"spineIndex":7,"spread":false,"userCSS":"\/* setup-options-pin *\/","width":1328}"##,
        "item/basic/7/reader-dark":
            ##"sha256:c939dbb13669f2489eb00bc2ae9d00948ad98c5065009e9994ca0f0d57ab6b5e"##,
        "item/basic/7/reader-light":
            ##"{"continuousItems":[{"index":7,"renderable":true,"roll":false,"url":"washi-epub:\/\/HOST\/OEBPS\/text\/c7.xhtml"},{"height":1280,"index":8,"renderable":true,"roll":true,"url":"washi-epub:\/\/HOST\/OEBPS\/text\/c8.xhtml","width":400},{"index":9,"renderable":false,"roll":false,"url":"washi-epub:\/\/HOST\/OEBPS\/text\/missing.xhtml"},{"index":10,"renderable":false,"roll":false,"url":"washi-epub:\/\/HOST\/OEBPS\/text\/c10.html"}],"defaultFontCSS":"","deferTaps":false,"documentToken":"TOKEN","fixedLayout":false,"flow":"scrolled-continuous","fontScale":1,"gap":24,"gutter":93,"height":792,"keysEnabled":true,"spineIndex":7,"spread":false,"userCSS":":root { color-scheme: light; }\nhtml { background-color: #ffffff !important; }\n\/* setup-options-pin *\/","width":1328}"##,
        "item/basic/7/thumbnail-dark":
            ##"1328.0x792.0 {"_washiMetrics":{"columnMode":0,"singleBottom":52,"singleLeft":56,"singleRight":56,"singleTop":56,"spreadBottom":52,"spreadLeft":56,"spreadRight":56,"spreadTop":56,"viewportHeight":900,"viewportWidth":1440},"allowsScriptedContent":false,"continuousItems":[{"index":7,"renderable":true,"roll":false,"url":"washi-epub:\/\/HOST\/OEBPS\/text\/c7.xhtml"},{"height":1280,"index":8,"renderable":true,"roll":true,"url":"washi-epub:\/\/HOST\/OEBPS\/text\/c8.xhtml","width":400},{"index":9,"renderable":false,"roll":false,"url":"washi-epub:\/\/HOST\/OEBPS\/text\/missing.xhtml"},{"index":10,"renderable":false,"roll":false,"url":"washi-epub:\/\/HOST\/OEBPS\/text\/c10.html"}],"defaultFontCSS":"","engine":5,"fixedLayout":false,"flow":"scrolled-continuous","fontScale":1,"gap":24,"gutter":93,"height":792,"keysEnabled":false,"spineIndex":7,"spread":false,"userCSS":":root { color-scheme: dark; }\nhtml { background-color: #1a1a1c !important; }\nbody { background-color: transparent !important; }\nbody { color: #d5d5d0; }\na { color: #7fb2ff; }\nimg.washi-glyph { filter: invert(1) !important; }\n:where(svg:not(svg *):not([fill]):not([style*=\"fill\" i])) { fill: currentColor; }\n:where(svg:is([stroke=\"black\" i], [stroke=\"#000\" i], [stroke=\"#000000\" i]), svg :is([stroke=\"black\" i], [stroke=\"#000\" i], [stroke=\"#000000\" i])) { stroke: currentColor; }\n\/* setup-options-pin *\/","width":1328}"##,
        "item/basic/7/thumbnail-light":
            ##"sha256:616e4c40d5d0ca31792aafa4262d9eb7acc5c59bd6e177f9514a92da8de407cd"##,
        "item/basic/8/census":
            ##"1440.0x900.0 {"_washiMetrics":{"columnMode":0,"singleBottom":52,"singleLeft":56,"singleRight":56,"singleTop":56,"spreadBottom":52,"spreadLeft":56,"spreadRight":56,"spreadTop":56,"viewportHeight":900,"viewportWidth":1440},"allowsScriptedContent":false,"continuousItems":[{"height":1280,"index":8,"renderable":true,"roll":true,"url":"washi-epub:\/\/HOST\/OEBPS\/text\/c8.xhtml","width":400}],"defaultFontCSS":"","engine":5,"fixedLayout":false,"flow":"scrolled-continuous","fontScale":1,"gap":24,"gutter":96,"height":900,"keysEnabled":false,"skipPrintPageMarkers":true,"spineIndex":8,"spread":false,"userCSS":"\/* setup-options-pin *\/","width":1440}"##,
        "item/basic/8/reader-dark":
            ##"sha256:35a565d2d8a5b19d8ea46e6f79e1f1b7be91f336fb660f7a33b0c374ed234aa0"##,
        "item/basic/8/reader-light":
            ##"{"continuousItems":[{"index":7,"renderable":true,"roll":false,"url":"washi-epub:\/\/HOST\/OEBPS\/text\/c7.xhtml"},{"height":1280,"index":8,"renderable":true,"roll":true,"url":"washi-epub:\/\/HOST\/OEBPS\/text\/c8.xhtml","width":400},{"index":9,"renderable":false,"roll":false,"url":"washi-epub:\/\/HOST\/OEBPS\/text\/missing.xhtml"},{"index":10,"renderable":false,"roll":false,"url":"washi-epub:\/\/HOST\/OEBPS\/text\/c10.html"}],"defaultFontCSS":"","deferTaps":false,"documentToken":"TOKEN","fixedLayout":false,"flow":"scrolled-continuous","fontScale":1,"gap":24,"gutter":96,"height":900,"keysEnabled":true,"spineIndex":8,"spread":false,"userCSS":":root { color-scheme: light; }\nhtml { background-color: #ffffff !important; }\n\/* setup-options-pin *\/","width":1440}"##,
        "item/basic/8/thumbnail-dark":
            ##"1440.0x900.0 {"_washiMetrics":{"columnMode":0,"singleBottom":52,"singleLeft":56,"singleRight":56,"singleTop":56,"spreadBottom":52,"spreadLeft":56,"spreadRight":56,"spreadTop":56,"viewportHeight":900,"viewportWidth":1440},"allowsScriptedContent":false,"continuousItems":[{"index":7,"renderable":true,"roll":false,"url":"washi-epub:\/\/HOST\/OEBPS\/text\/c7.xhtml"},{"height":1280,"index":8,"renderable":true,"roll":true,"url":"washi-epub:\/\/HOST\/OEBPS\/text\/c8.xhtml","width":400},{"index":9,"renderable":false,"roll":false,"url":"washi-epub:\/\/HOST\/OEBPS\/text\/missing.xhtml"},{"index":10,"renderable":false,"roll":false,"url":"washi-epub:\/\/HOST\/OEBPS\/text\/c10.html"}],"defaultFontCSS":"","engine":5,"fixedLayout":false,"flow":"scrolled-continuous","fontScale":1,"gap":24,"gutter":96,"height":900,"keysEnabled":false,"spineIndex":8,"spread":false,"userCSS":":root { color-scheme: dark; }\nhtml { background-color: #1a1a1c !important; }\nbody { background-color: transparent !important; }\nbody { color: #d5d5d0; }\na { color: #7fb2ff; }\nimg.washi-glyph { filter: invert(1) !important; }\n:where(svg:not(svg *):not([fill]):not([style*=\"fill\" i])) { fill: currentColor; }\n:where(svg:is([stroke=\"black\" i], [stroke=\"#000\" i], [stroke=\"#000000\" i]), svg :is([stroke=\"black\" i], [stroke=\"#000\" i], [stroke=\"#000000\" i])) { stroke: currentColor; }\n\/* setup-options-pin *\/","width":1440}"##,
        "item/basic/8/thumbnail-light":
            ##"sha256:39e91cb55e860957bfe056d82240c6d631a4986492077dab592af59ff48dbbf9"##,
        "item/basic/9/census":
            ##"1328.0x792.0 {"_washiMetrics":{"columnMode":0,"singleBottom":52,"singleLeft":56,"singleRight":56,"singleTop":56,"spreadBottom":52,"spreadLeft":56,"spreadRight":56,"spreadTop":56,"viewportHeight":900,"viewportWidth":1440},"allowsScriptedContent":false,"continuousItems":[{"index":9,"renderable":false,"roll":false,"url":"washi-epub:\/\/HOST\/OEBPS\/text\/missing.xhtml"}],"defaultFontCSS":"","engine":5,"fixedLayout":false,"flow":"scrolled-continuous","fontScale":1,"gap":24,"gutter":93,"height":792,"keysEnabled":false,"skipPrintPageMarkers":true,"spineIndex":9,"spread":false,"userCSS":"\/* setup-options-pin *\/","width":1328}"##,
        "item/basic/9/thumbnail-dark":
            ##"1328.0x792.0 {"_washiMetrics":{"columnMode":0,"singleBottom":52,"singleLeft":56,"singleRight":56,"singleTop":56,"spreadBottom":52,"spreadLeft":56,"spreadRight":56,"spreadTop":56,"viewportHeight":900,"viewportWidth":1440},"allowsScriptedContent":false,"continuousItems":[{"index":7,"renderable":true,"roll":false,"url":"washi-epub:\/\/HOST\/OEBPS\/text\/c7.xhtml"},{"height":1280,"index":8,"renderable":true,"roll":true,"url":"washi-epub:\/\/HOST\/OEBPS\/text\/c8.xhtml","width":400},{"index":9,"renderable":false,"roll":false,"url":"washi-epub:\/\/HOST\/OEBPS\/text\/missing.xhtml"},{"index":10,"renderable":false,"roll":false,"url":"washi-epub:\/\/HOST\/OEBPS\/text\/c10.html"}],"defaultFontCSS":"","engine":5,"fixedLayout":false,"flow":"scrolled-continuous","fontScale":1,"gap":24,"gutter":93,"height":792,"keysEnabled":false,"spineIndex":9,"spread":false,"userCSS":":root { color-scheme: dark; }\nhtml { background-color: #1a1a1c !important; }\nbody { background-color: transparent !important; }\nbody { color: #d5d5d0; }\na { color: #7fb2ff; }\nimg.washi-glyph { filter: invert(1) !important; }\n:where(svg:not(svg *):not([fill]):not([style*=\"fill\" i])) { fill: currentColor; }\n:where(svg:is([stroke=\"black\" i], [stroke=\"#000\" i], [stroke=\"#000000\" i]), svg :is([stroke=\"black\" i], [stroke=\"#000\" i], [stroke=\"#000000\" i])) { stroke: currentColor; }\n\/* setup-options-pin *\/","width":1328}"##,
        "item/basic/9/thumbnail-light":
            ##"sha256:3e3795fa0a562bd16d4d317cbcd753a5ef5a41ed015d4b7489502bb145566d5d"##,
        "item/colored/0/census":
            ##"sha256:105d684287cb29a90d43e16f8da3eb239f3118175a6a0c2c52e58e66fe6b76ff"##,
        "item/colored/0/reader-dark":
            ##"sha256:4872c7b52c9abe4e9589c521795855d90501ec95073d860ba096e466167033dc"##,
        "item/colored/0/reader-light":
            ##"sha256:83d54282f22eb6bdcf7f00628440bbfa6b13ba03ed44c5467f039063768e6b7f"##,
        "item/colored/0/thumbnail-dark":
            ##"sha256:65a47487a0baae844a5724718567890fa57549d728276710aed53b2cd2131a9f"##,
        "item/colored/0/thumbnail-light":
            ##"sha256:fdc66eb3ccb7c95a03dd4adcdd6a3c40f050671d5655b021e1951afc1dd32ea5"##,
        "item/colored/1/census":
            ##"sha256:a1c0c2802fda7345e7dfe875310f5a4279b171c06a861ca81ca46677bab278a5"##,
        "item/colored/1/reader-dark":
            ##"sha256:e8004355c707bcc6271cf5f450f3125570085dab7a2539b17e239bb2f1f8794e"##,
        "item/colored/1/reader-light":
            ##"sha256:f069bf88a480cc53428bbc5b735f2ccafc1b0493806bc44fa259913ccf770d58"##,
        "item/colored/1/thumbnail-dark":
            ##"sha256:618ca67ebc692e6ae0d9982420fee4f67cb65af0462a30202b57a45c5574051e"##,
        "item/colored/1/thumbnail-light":
            ##"sha256:715463278a5dc5584050027f68dab48f8e3f0b20ff01cdd6da407918a7bb70ee"##,
        "item/colored/10/census":
            ##"sha256:d51624eabbd9db0b772471c19b044b1339e348212b96f18ddb9c5cb71ca9dab3"##,
        "item/colored/10/thumbnail-dark":
            ##"sha256:163895d2fde8ede5b33e270add6db63d6700b3452e30569a5b166db55856a8f5"##,
        "item/colored/10/thumbnail-light":
            ##"sha256:8e70afaa003fe282d4e6ca61af3457455a06e81b67de270fe92f53dad3ae70fb"##,
        "item/colored/2/census":
            ##"sha256:6ad276078073f54f35289392faf963cf78a964dd47e0250ba36da05830c8592c"##,
        "item/colored/2/reader-dark":
            ##"sha256:3f65e9160fc8b1fe8be6a8527049b9519b5cc395130d02c80567f050ee491de5"##,
        "item/colored/2/reader-light":
            ##"sha256:cc8de1a60e6b3d0626208d47069b7ae3d22c2a2bd19b070672384a9e2d0f9963"##,
        "item/colored/2/thumbnail-dark":
            ##"sha256:b35d0af7f0eeafe1f011438afc8af6035d2c844a8d119590a353c4c6fe121afa"##,
        "item/colored/2/thumbnail-light":
            ##"sha256:e1e3efc37253c34385d419712210701aa2f6ed359213a8bb3fbb570b2b1a4c52"##,
        "item/colored/3/reader-dark":
            ##"sha256:c6b475bcff59a25472654f4bfdf9df44efe9f1ce9138cd0b1392cd86d30f1611"##,
        "item/colored/3/reader-light":
            ##"sha256:99456ade583e94dffd2f00d8129b2589ac190e1827f8c96189cf6b9f7f02f84f"##,
        "item/colored/4/census":
            ##"sha256:64a68f0dfa0b4e87d9dd9d29f37a0bcad20170f36602e22ddfad7441bf8d0d21"##,
        "item/colored/4/reader-dark":
            ##"sha256:57f51b1ff06e54f1355e1a4ff4a1938bd2656245d9b76bb64c7c87471d43d6bf"##,
        "item/colored/4/reader-light":
            ##"sha256:43c0c7d8981667890cdbad6f85451185bae939af8f765ddba1b941b714381aec"##,
        "item/colored/4/thumbnail-dark":
            ##"sha256:119fb0a3c5398447d88c562f930e74dfbe44c7f30ce22570a8ef301c3e84a1c7"##,
        "item/colored/4/thumbnail-light":
            ##"sha256:6decbce82e675e88cc462d667c19ee2277df625c84149a3d1f04e7ce35920c68"##,
        "item/colored/5/census":
            ##"sha256:a1c0c2802fda7345e7dfe875310f5a4279b171c06a861ca81ca46677bab278a5"##,
        "item/colored/5/reader-dark":
            ##"sha256:e8004355c707bcc6271cf5f450f3125570085dab7a2539b17e239bb2f1f8794e"##,
        "item/colored/5/reader-light":
            ##"sha256:f069bf88a480cc53428bbc5b735f2ccafc1b0493806bc44fa259913ccf770d58"##,
        "item/colored/5/thumbnail-dark":
            ##"sha256:618ca67ebc692e6ae0d9982420fee4f67cb65af0462a30202b57a45c5574051e"##,
        "item/colored/5/thumbnail-light":
            ##"sha256:715463278a5dc5584050027f68dab48f8e3f0b20ff01cdd6da407918a7bb70ee"##,
        "item/colored/6/census":
            ##"sha256:105d684287cb29a90d43e16f8da3eb239f3118175a6a0c2c52e58e66fe6b76ff"##,
        "item/colored/6/reader-dark":
            ##"sha256:4872c7b52c9abe4e9589c521795855d90501ec95073d860ba096e466167033dc"##,
        "item/colored/6/reader-light":
            ##"sha256:83d54282f22eb6bdcf7f00628440bbfa6b13ba03ed44c5467f039063768e6b7f"##,
        "item/colored/6/thumbnail-dark":
            ##"sha256:65a47487a0baae844a5724718567890fa57549d728276710aed53b2cd2131a9f"##,
        "item/colored/6/thumbnail-light":
            ##"sha256:fdc66eb3ccb7c95a03dd4adcdd6a3c40f050671d5655b021e1951afc1dd32ea5"##,
        "item/colored/7/census":
            ##"sha256:ee480bbf9d0e77e3df143e7a30acec4a49dd259b6518c6b1b2b5d1fa81e30245"##,
        "item/colored/7/reader-dark":
            ##"sha256:847e385da1f400c97ccde56bb898162d6a7a511d0c3b0c49d3f2aec42f1c1dc0"##,
        "item/colored/7/reader-light":
            ##"sha256:5fa768144151430147d383779b1a879ae78a81f784ce13d70910ccf92d6ad532"##,
        "item/colored/7/thumbnail-dark":
            ##"sha256:1d2ad4dc052480f8a3e08394cfffacde5ef47c9046791cffd49635988528336f"##,
        "item/colored/7/thumbnail-light":
            ##"sha256:2e6eb44de2162f0868c81264f38de7fd6654e131456f30f05fb80b3747708aad"##,
        "item/colored/8/census":
            ##"sha256:5d0ede417c7468a070472d54b23e3913c0e8f0aef9edc395fa40291193cacc8e"##,
        "item/colored/8/reader-dark":
            ##"sha256:a6ba86f8cc5fe65a2b8b0baddb39b6dd882bccf6214e3fc4f0a8680af0486cd4"##,
        "item/colored/8/reader-light":
            ##"sha256:9a96aa5dbbfc7a825856cded79b1ed7ba8bf4b53bc44e8b313825b2d663d7789"##,
        "item/colored/8/thumbnail-dark":
            ##"sha256:e9fed7465fc8839810c79d1e1ffb8756c2433aa2f0a5069c02aba863c46a35ba"##,
        "item/colored/8/thumbnail-light":
            ##"sha256:dd4ee47e71056ef1ff0f768ec1742fdfc971d0cad73ed44bee7181db0eb7b8b0"##,
        "item/colored/9/census":
            ##"sha256:86687a5ac8933a160a5b4c9b70961f7d7ebe97ac0a2a791455f13714e1b4c986"##,
        "item/colored/9/thumbnail-dark":
            ##"sha256:9921a1dd04ff13bb015dca5ddeddfea1cad6b76906e51b8ee3064641cc3e41b3"##,
        "item/colored/9/thumbnail-light":
            ##"sha256:441551be757b7ecaeb77c9dffc0b1f6f58c569fc1beafd8823f3514e6434cf83"##,
        "item/portrait/0/census":
            ##"sha256:63468d6816054ee02f9d028e72ca5a4e46c750561b913484e5c59c1ee7a3166c"##,
        "item/portrait/0/reader-dark":
            ##"sha256:a800d9c0bccd7da5e09d761c3c5f9b8bb8444a1a6df4e212a642dc50e7b882b5"##,
        "item/portrait/0/reader-light":
            ##"sha256:accf666242907c70e5998c62e7e8ea567008fe8f512370334e051d5e88fd75e0"##,
        "item/portrait/0/thumbnail-dark":
            ##"sha256:25d9c9d20aed6c52231311ee345b43c086d9355f8f90d0a04918b33a7fa87132"##,
        "item/portrait/0/thumbnail-light":
            ##"sha256:73a92ce864ea36fc3b66aeb3df1195e4d940bd14a94bffcd329ce8eb92c93a54"##,
        "item/portrait/1/census":
            ##"sha256:5e1728459ab84ca9e6ae9c07956c8063e76405dd28bbf4338ffbd92983d6346e"##,
        "item/portrait/1/reader-dark":
            ##"sha256:cbe5799a5c172696c5d7c96a70af41bdd3051fca56e6d3b4b17d72aa317aca97"##,
        "item/portrait/1/reader-light":
            ##"sha256:c01e47e2da60cda059dc113fc00b64cf3c8817f4c199f146c40811bce87abf1c"##,
        "item/portrait/1/thumbnail-dark":
            ##"sha256:d8700a41f59332ca10a17b27777aaa24d0c1677bd297cfe4b44e32adf65c0af6"##,
        "item/portrait/1/thumbnail-light":
            ##"sha256:960686dc0a8f1e598f46ab50e30a94ada11c7c5d73aa23fb91e98033ede5ca91"##,
        "item/portrait/10/census":
            ##"sha256:5ab4b7dbe59bf647daf020d6b46e4e00299de6a8c791fd11364a4c83123882b2"##,
        "item/portrait/10/thumbnail-dark":
            ##"sha256:7a3233ca82c88861e011af7bcbe4931f922eeee5094c52f53e45b6751794181e"##,
        "item/portrait/10/thumbnail-light":
            ##"sha256:947b8250ce2dcf3ea413369d1a0a3f9feb3a51c877f67a95d6baa949cf460854"##,
        "item/portrait/2/census":
            ##"sha256:63468d6816054ee02f9d028e72ca5a4e46c750561b913484e5c59c1ee7a3166c"##,
        "item/portrait/2/reader-dark":
            ##"sha256:a800d9c0bccd7da5e09d761c3c5f9b8bb8444a1a6df4e212a642dc50e7b882b5"##,
        "item/portrait/2/reader-light":
            ##"sha256:accf666242907c70e5998c62e7e8ea567008fe8f512370334e051d5e88fd75e0"##,
        "item/portrait/2/thumbnail-dark":
            ##"sha256:25d9c9d20aed6c52231311ee345b43c086d9355f8f90d0a04918b33a7fa87132"##,
        "item/portrait/2/thumbnail-light":
            ##"sha256:73a92ce864ea36fc3b66aeb3df1195e4d940bd14a94bffcd329ce8eb92c93a54"##,
        "item/portrait/3/reader-dark":
            ##"sha256:a8e760864b265b38404a3f036261c16e969c084bc529130bb811a688f698984e"##,
        "item/portrait/3/reader-light":
            ##"sha256:853e41ff9d41203ca3b6bc451f207f644c9b87617102fad060384afdbdf274f2"##,
        "item/portrait/4/census":
            ##"sha256:923dd3903c084d7a23775472e94678cee459f8a8132b50bd8ba2078856e1bcb1"##,
        "item/portrait/4/reader-dark":
            ##"sha256:52ddaa0a464819b063494bc2a687da9e071c98cb759956be9ae740cc94bfde27"##,
        "item/portrait/4/reader-light":
            ##"sha256:2e132a3a5b545f00fbe0501e7ac3a3bdfcdca342faa4ca94d07c134940b2c63c"##,
        "item/portrait/4/thumbnail-dark":
            ##"sha256:8e14d93aa9530e96f16d507ef51b75eb9dd973a8b304ce1f7d24f2a23cfef3c3"##,
        "item/portrait/4/thumbnail-light":
            ##"sha256:255d03ce14dfda294bf55d7193d4bb19683a8cb29fc3001381f7a9266e3ad1de"##,
        "item/portrait/5/census":
            ##"sha256:5e1728459ab84ca9e6ae9c07956c8063e76405dd28bbf4338ffbd92983d6346e"##,
        "item/portrait/5/reader-dark":
            ##"sha256:cbe5799a5c172696c5d7c96a70af41bdd3051fca56e6d3b4b17d72aa317aca97"##,
        "item/portrait/5/reader-light":
            ##"sha256:c01e47e2da60cda059dc113fc00b64cf3c8817f4c199f146c40811bce87abf1c"##,
        "item/portrait/5/thumbnail-dark":
            ##"sha256:d8700a41f59332ca10a17b27777aaa24d0c1677bd297cfe4b44e32adf65c0af6"##,
        "item/portrait/5/thumbnail-light":
            ##"sha256:960686dc0a8f1e598f46ab50e30a94ada11c7c5d73aa23fb91e98033ede5ca91"##,
        "item/portrait/6/census":
            ##"sha256:63468d6816054ee02f9d028e72ca5a4e46c750561b913484e5c59c1ee7a3166c"##,
        "item/portrait/6/reader-dark":
            ##"sha256:a800d9c0bccd7da5e09d761c3c5f9b8bb8444a1a6df4e212a642dc50e7b882b5"##,
        "item/portrait/6/reader-light":
            ##"sha256:accf666242907c70e5998c62e7e8ea567008fe8f512370334e051d5e88fd75e0"##,
        "item/portrait/6/thumbnail-dark":
            ##"sha256:25d9c9d20aed6c52231311ee345b43c086d9355f8f90d0a04918b33a7fa87132"##,
        "item/portrait/6/thumbnail-light":
            ##"sha256:73a92ce864ea36fc3b66aeb3df1195e4d940bd14a94bffcd329ce8eb92c93a54"##,
        "item/portrait/7/census":
            ##"sha256:92226e8f9fb3d2273bd30f826cd35929a6d618897b08e6728f9c254079b3d288"##,
        "item/portrait/7/reader-dark":
            ##"sha256:a00465b87d00ca16c1945b9c1363426cab34a2b0709224d1e1cd05fb1e11b249"##,
        "item/portrait/7/reader-light":
            ##"sha256:40f82d0a120dea22e7dee6db3690b9912dd355d4c8973aa1318e216d0c3d0016"##,
        "item/portrait/7/thumbnail-dark":
            ##"sha256:dfd6aabc84aef32c6fef94676d08f056f82dbf2f5a43f4b466246791bad1a4b5"##,
        "item/portrait/7/thumbnail-light":
            ##"sha256:bb4c369d75651bf7e0586327b6a96e34509e315b5475150afce67cc51d2c4ec4"##,
        "item/portrait/8/census":
            ##"sha256:a1ceb1de79be472ea63f929e8db16faff630e5b8355c1ba328c1209590cf53c1"##,
        "item/portrait/8/reader-dark":
            ##"sha256:8205935ae1855d668804df794b0329fd47d3592f53e3cfff8e61039633e9c3c2"##,
        "item/portrait/8/reader-light":
            ##"sha256:59c93fe9f49bdffa4f8d8a678802c86029709de919fcc90013a0246098c80e5f"##,
        "item/portrait/8/thumbnail-dark":
            ##"sha256:aafc9b0e30688532c68c0c3e404e73cdb1e0d2d0b65cf8ba11c91e35f8ee193c"##,
        "item/portrait/8/thumbnail-light":
            ##"sha256:3fdfaa24c61f514ce64f617d72add9b943b747fe0ff6b156a755defab32e872d"##,
        "item/portrait/9/census":
            ##"sha256:30f23f34fc8edea97638d221e46577e3a7f039f04acbe0bbac4a894dc1cddf29"##,
        "item/portrait/9/thumbnail-dark":
            ##"sha256:14d0eaa03f0ba4e003b98019ea331da9b9fd41f844edf8d193f320f06ba6f54a"##,
        "item/portrait/9/thumbnail-light":
            ##"sha256:8e5b43d7effba91fb989ed46ef518290f9f2806802527ccbe67bc1deee3140fc"##,
        "item/readable/0/census":
            ##"sha256:ba7f7fb49c3437afa65934f82b9dbb6f4d9f52bda3e51d67d6fb7a2b9a265f61"##,
        "item/readable/0/reader-dark":
            ##"sha256:ee2c34cc626a43a8a11c99a84c56fff71b626e744d6accc94cca90828452bb8c"##,
        "item/readable/0/reader-light":
            ##"sha256:626534ac3cbe6ad26359083830459679f9142b984297abe788a177ca88decc75"##,
        "item/readable/0/thumbnail-dark":
            ##"sha256:1b1eda4fba6b64064875b2bb6e411e9a7209638bd10d95b24b1cab39abba0867"##,
        "item/readable/0/thumbnail-light":
            ##"sha256:34016f3874e954d8097f26702cb7bae51881aad1888056b558f3f3453801c6aa"##,
        "item/readable/1/census":
            ##"sha256:ba7f7fb49c3437afa65934f82b9dbb6f4d9f52bda3e51d67d6fb7a2b9a265f61"##,
        "item/readable/1/reader-dark":
            ##"sha256:ee2c34cc626a43a8a11c99a84c56fff71b626e744d6accc94cca90828452bb8c"##,
        "item/readable/1/reader-light":
            ##"sha256:626534ac3cbe6ad26359083830459679f9142b984297abe788a177ca88decc75"##,
        "item/readable/1/thumbnail-dark":
            ##"sha256:1b1eda4fba6b64064875b2bb6e411e9a7209638bd10d95b24b1cab39abba0867"##,
        "item/readable/1/thumbnail-light":
            ##"sha256:34016f3874e954d8097f26702cb7bae51881aad1888056b558f3f3453801c6aa"##,
        "item/readable/10/census":
            ##"sha256:9837996ebb78cce1b2e710a66601c4ffd0016701d6abeef81efa57ea7bb62510"##,
        "item/readable/10/thumbnail-dark":
            ##"sha256:d539993fd2c32191fdea85735470163086ea5ad8af2f3fa26382b34062ae7567"##,
        "item/readable/10/thumbnail-light":
            ##"sha256:215d87bba1f04a392a897d5da14c0c408553c352ba57da25dea81ed60c9fcb9b"##,
        "item/readable/2/census":
            ##"sha256:c648023bf17a4883d4dcbd01bdbfff3bd80a0206008c99c1f194e1d479541498"##,
        "item/readable/2/reader-dark":
            ##"sha256:8d39352142ba9149c91c586942955c2fd57d86ca0691e71233ee1a2986b4cdf4"##,
        "item/readable/2/reader-light":
            ##"sha256:0d89c60b10b1bb65abce074ac72ac29565a776e5f85c072729746efc796ed704"##,
        "item/readable/2/thumbnail-dark":
            ##"sha256:30620699b00ae434d28dc00e125de115eb5444c5c59f757702adb7a7c828cb64"##,
        "item/readable/2/thumbnail-light":
            ##"sha256:f69ff258f9235bfb2883da866f64696fa1c3a534fa9e7308ea67f02675c77b95"##,
        "item/readable/3/reader-dark":
            ##"sha256:f58721a375a8d1b4d7807db8dbf6ec26fa0c20e5264c221168930b148d3ae363"##,
        "item/readable/3/reader-light":
            ##"sha256:4780028741991e796c1e3419f2d468c39dbc0678fb83bc9f014a00cdd2b43438"##,
        "item/readable/4/census":
            ##"sha256:747f25025ea9ee4cfe1c058a5c240e350ae86a3de60d2baff03a09e6fbcca158"##,
        "item/readable/4/reader-dark":
            ##"sha256:e31cc877812cc851c77cd39d7f9b1426ccfa9d35f6f8a60a4d9b5947b7b579b6"##,
        "item/readable/4/reader-light":
            ##"sha256:f6ff278508523eb2a1239675df0f7a0a6248c6ec836849d14e41177b49f86aea"##,
        "item/readable/4/thumbnail-dark":
            ##"sha256:b319a4888d70aa8e8afdc4543b4e67a0657bddf0b0af8eaad39ef5dff0a9ccbc"##,
        "item/readable/4/thumbnail-light":
            ##"sha256:bc7d32280d99df6f8c9b3ecc3cf64b797c486f454f68b06fa18b5e8202ca2d58"##,
        "item/readable/5/census":
            ##"sha256:ba7f7fb49c3437afa65934f82b9dbb6f4d9f52bda3e51d67d6fb7a2b9a265f61"##,
        "item/readable/5/reader-dark":
            ##"sha256:ee2c34cc626a43a8a11c99a84c56fff71b626e744d6accc94cca90828452bb8c"##,
        "item/readable/5/reader-light":
            ##"sha256:626534ac3cbe6ad26359083830459679f9142b984297abe788a177ca88decc75"##,
        "item/readable/5/thumbnail-dark":
            ##"sha256:1b1eda4fba6b64064875b2bb6e411e9a7209638bd10d95b24b1cab39abba0867"##,
        "item/readable/5/thumbnail-light":
            ##"sha256:34016f3874e954d8097f26702cb7bae51881aad1888056b558f3f3453801c6aa"##,
        "item/readable/6/census":
            ##"sha256:ba7f7fb49c3437afa65934f82b9dbb6f4d9f52bda3e51d67d6fb7a2b9a265f61"##,
        "item/readable/6/reader-dark":
            ##"sha256:ee2c34cc626a43a8a11c99a84c56fff71b626e744d6accc94cca90828452bb8c"##,
        "item/readable/6/reader-light":
            ##"sha256:626534ac3cbe6ad26359083830459679f9142b984297abe788a177ca88decc75"##,
        "item/readable/6/thumbnail-dark":
            ##"sha256:1b1eda4fba6b64064875b2bb6e411e9a7209638bd10d95b24b1cab39abba0867"##,
        "item/readable/6/thumbnail-light":
            ##"sha256:34016f3874e954d8097f26702cb7bae51881aad1888056b558f3f3453801c6aa"##,
        "item/readable/7/census":
            ##"sha256:36c60c6786e1f6362bd0ddc6bc77669bd3877ab28095cd7fce25f1a4c67d75ef"##,
        "item/readable/7/reader-dark":
            ##"sha256:fd7ab31a64ead305b364181ed76add02b0b9eb82bc6c1fb0d86315ebdb23cafe"##,
        "item/readable/7/reader-light":
            ##"sha256:f57b87c9e85ac59cdb4f61a5154db0acc0bce7ad3ecc60965afa1ac676e0973b"##,
        "item/readable/7/thumbnail-dark":
            ##"sha256:33ebaf70ac3ec4d1b9b8b8b29454484cee324938db9ed91e6d142ff9e771d181"##,
        "item/readable/7/thumbnail-light":
            ##"sha256:836d30652b8c707d9f0d309cc4b75d576b6b3fa497b1384475f1e15ac6ffc586"##,
        "item/readable/8/census":
            ##"sha256:d740851927a6af800b005ffdc88125bc6084707344938bea9c2192cc675b041c"##,
        "item/readable/8/reader-dark":
            ##"sha256:45319c0900b96fe9428163b4fe4e20ab7dd1890a47504126192dc1a858cabf22"##,
        "item/readable/8/reader-light":
            ##"sha256:842e876e4a91fbfc414e42932c3a97de1c8380470bf3cfdd8a5f27abe06c854d"##,
        "item/readable/8/thumbnail-dark":
            ##"sha256:70f5e699043caa0020a9201f2eaafe3bffa916ffe26ec5b9e4e88c47856de209"##,
        "item/readable/8/thumbnail-light":
            ##"sha256:b31470bf6d9b09937ee8c1f63af0e32e456c5334c2bfcf77bfd40ce3083f6ad9"##,
        "item/readable/9/census":
            ##"sha256:83577701da33e69acb9a147f75e7b27d68b5ea08a49b1daec0e738263fe91f67"##,
        "item/readable/9/thumbnail-dark":
            ##"sha256:41716861718e2b342df5089dcc0948a53d0174087cbdc23bdc9c7e7744ffd170"##,
        "item/readable/9/thumbnail-light":
            ##"sha256:6f35acb0034be73a700c2c849b9e0abd9258cc779125a42b81d1bb3233c04f6b"##,
        "item/rtl/0/census":
            ##"sha256:17a34992696d460f5230febb21fd025d8414356013a5cf9451c53a4c1ac1b006"##,
        "item/rtl/0/reader-dark":
            ##"sha256:6d60c94a21b2574cc7321088e890c8e5b7cb826aa7cedbde36c9c62068743f1d"##,
        "item/rtl/0/reader-light":
            ##"sha256:20e9794564a6ebe42f6f865824f5a46a89b1d81db0d2a03880f62e08aa3e9325"##,
        "item/rtl/0/thumbnail-dark":
            ##"sha256:b75bf5d7ddcae5123541c4d701feee9d8bc632aa5bada165de5c76dcf0f824a6"##,
        "item/rtl/0/thumbnail-light":
            ##"sha256:4959e5b04d6b702957ded75cafd2a40902e1c2c03a59f126c46df3f40175c7d2"##,
        "item/rtl/1/census":
            ##"sha256:a2cb76eca7ba279455b13e7b8f723428cae1178e1329d0ebd94d5b04ad19cb54"##,
        "item/rtl/1/reader-dark":
            ##"sha256:24eb12840b58bab6c2ba8469349d564ef3c29744a80a4ccd89a0271146cd1092"##,
        "item/rtl/1/reader-light":
            ##"sha256:4382512ba541d0b4a3183f5c5b37b57cafd137bd0508fbe89ce4a0dff301d918"##,
        "item/rtl/1/thumbnail-dark":
            ##"sha256:6a08215aa5ddda09e5a66bbcae64986d5b0eac79592de906cdb54024e6ec6287"##,
        "item/rtl/1/thumbnail-light":
            ##"sha256:7b425bce41fdf0b24dcebbe6d0e8e7281929f9a76723cc146ba9a03557a63b4e"##,
        "item/rtl/10/census":
            ##"sha256:4bb262740ef3323f6c23011f1c43d13790809c4ab2f1ab18dd5aa9e246e89499"##,
        "item/rtl/10/thumbnail-dark":
            ##"sha256:103393770e6ea82edb8ff75bf97aaa849655d66e609c89b85c229707d7ed3242"##,
        "item/rtl/10/thumbnail-light":
            ##"sha256:53f55853006480b07cf663fda0c200923a72cd5422945dc9316749bbf45dae54"##,
        "item/rtl/2/census":
            ##"sha256:ea2d614f67402f5596b29653755b8c9575f3eee12771a309505e0a0c98504094"##,
        "item/rtl/2/reader-dark":
            ##"sha256:b493ad4dbbdd01af7fca79e744fc50fa49bf955f1b7f95ee8214af7cf8332185"##,
        "item/rtl/2/reader-light":
            ##"sha256:720d1add67f8dae57643fe987e8ee1815b765279f61a3862e2a96f1b4f22f12f"##,
        "item/rtl/2/thumbnail-dark":
            ##"sha256:ed5e6e69f90df5dd161e6068e079beb2921e545f131d6428534c67ba962ba20c"##,
        "item/rtl/2/thumbnail-light":
            ##"sha256:4957355a415b423182d98c2db965b4c62efd84bacb99330390b46b7164182a8a"##,
        "item/rtl/3/reader-dark":
            ##"sha256:50d680280a1a3050a1150c6370fcb8a97e39823144464831e203784aecbce5a4"##,
        "item/rtl/3/reader-light":
            ##"sha256:b9e239ce7e65fcc46df5cfb52a76b501e2b3f6551eb3cfc9eb19cdee6786dee2"##,
        "item/rtl/4/census":
            ##"sha256:5663698a1109d3593be14e9e87209984cef4291663e78acd47159aba8659e0be"##,
        "item/rtl/4/reader-dark":
            ##"sha256:031f76189a0c6fd99abdd0d709962df0ced43dfd996ca0967722fdf5053365d4"##,
        "item/rtl/4/reader-light":
            ##"sha256:d27a03f4bfac635d048ea4a3a64a30dd5a26ec7268673e76b0333b8edf1d88e5"##,
        "item/rtl/4/thumbnail-dark":
            ##"sha256:c553d98e09f5dec517e6a0e5ead5dfa53b7fb07234637dc81be27fe53b34d033"##,
        "item/rtl/4/thumbnail-light":
            ##"sha256:947dde7b1f4bc2c14deef35ae7168420e9e282dbb00ba08b88b7af1cf6bf88fe"##,
        "item/rtl/5/census":
            ##"sha256:a2cb76eca7ba279455b13e7b8f723428cae1178e1329d0ebd94d5b04ad19cb54"##,
        "item/rtl/5/reader-dark":
            ##"sha256:24eb12840b58bab6c2ba8469349d564ef3c29744a80a4ccd89a0271146cd1092"##,
        "item/rtl/5/reader-light":
            ##"sha256:4382512ba541d0b4a3183f5c5b37b57cafd137bd0508fbe89ce4a0dff301d918"##,
        "item/rtl/5/thumbnail-dark":
            ##"sha256:6a08215aa5ddda09e5a66bbcae64986d5b0eac79592de906cdb54024e6ec6287"##,
        "item/rtl/5/thumbnail-light":
            ##"sha256:7b425bce41fdf0b24dcebbe6d0e8e7281929f9a76723cc146ba9a03557a63b4e"##,
        "item/rtl/6/census":
            ##"sha256:17a34992696d460f5230febb21fd025d8414356013a5cf9451c53a4c1ac1b006"##,
        "item/rtl/6/reader-dark":
            ##"sha256:6d60c94a21b2574cc7321088e890c8e5b7cb826aa7cedbde36c9c62068743f1d"##,
        "item/rtl/6/reader-light":
            ##"sha256:20e9794564a6ebe42f6f865824f5a46a89b1d81db0d2a03880f62e08aa3e9325"##,
        "item/rtl/6/thumbnail-dark":
            ##"sha256:b75bf5d7ddcae5123541c4d701feee9d8bc632aa5bada165de5c76dcf0f824a6"##,
        "item/rtl/6/thumbnail-light":
            ##"sha256:4959e5b04d6b702957ded75cafd2a40902e1c2c03a59f126c46df3f40175c7d2"##,
        "item/rtl/7/census":
            ##"sha256:e744a498a13e1d321a9a803dd2009d288d6f20cc33732cfad93d22ab096d75bb"##,
        "item/rtl/7/reader-dark":
            ##"sha256:c939dbb13669f2489eb00bc2ae9d00948ad98c5065009e9994ca0f0d57ab6b5e"##,
        "item/rtl/7/reader-light":
            ##"sha256:4277a7c4883fa93b664936cecb66d6f66028fb92e61909d8fb03b02994998cc6"##,
        "item/rtl/7/thumbnail-dark":
            ##"sha256:562a1f27bc54ecccf78ffd5937fa03411e859dc1aff233ba7bd783fce8dc5d9b"##,
        "item/rtl/7/thumbnail-light":
            ##"sha256:616e4c40d5d0ca31792aafa4262d9eb7acc5c59bd6e177f9514a92da8de407cd"##,
        "item/rtl/8/census":
            ##"sha256:36cd626fd7ff5803965b707d7594cadcbb4b500fdb021a8d091c93d024b9d083"##,
        "item/rtl/8/reader-dark":
            ##"sha256:35a565d2d8a5b19d8ea46e6f79e1f1b7be91f336fb660f7a33b0c374ed234aa0"##,
        "item/rtl/8/reader-light":
            ##"sha256:6e30932fa31c2d71ca2b90539a345e16aab6771d0229743be67f986b6aae6e2c"##,
        "item/rtl/8/thumbnail-dark":
            ##"sha256:321f3869d89c4d9572f39b187fa389ddf2532c02c631eb3e618e9e6d62ab701f"##,
        "item/rtl/8/thumbnail-light":
            ##"sha256:39e91cb55e860957bfe056d82240c6d631a4986492077dab592af59ff48dbbf9"##,
        "item/rtl/9/census":
            ##"sha256:fff4da0b78666a1489cee98ac1fc9c0d5152bba61a55757cbc04f4d51159c308"##,
        "item/rtl/9/thumbnail-dark":
            ##"sha256:72dc3922d700b331f4f55b173e26aff66fc11159081e3d799550d11ed9cacfc6"##,
        "item/rtl/9/thumbnail-light":
            ##"sha256:3e3795fa0a562bd16d4d317cbcd753a5ef5a41ed015d4b7489502bb145566d5d"##,
        "item/typography/0/census":
            ##"sha256:56e6fed2a82f6bcaf5e66c6575efa89d43e1330e6f23d5327300293e597af5da"##,
        "item/typography/0/reader-dark":
            ##"sha256:7aee425589a3e8dd0e09178c4d20d819b912329ab54f3eb9731f9f4830046ba6"##,
        "item/typography/0/reader-light":
            ##"sha256:d4e25d2baa8743f296023d8aa8d05f9ebed76f0ca5a1c69b45a3df82db96dc66"##,
        "item/typography/0/thumbnail-dark":
            ##"sha256:03355ac59e3700b34fb139ed488b8cd06f2a016adb06fc8562d863341b8a7620"##,
        "item/typography/0/thumbnail-light":
            ##"sha256:9a9ddd8871ebc2fa64eac0360802ed1786600ab11588da8ece4145fb84780d82"##,
        "item/typography/1/census":
            ##"sha256:37db7824f3b00fc24dce6e02b852af89830e99aec8f61a91d3a0a121bc5c60a0"##,
        "item/typography/1/reader-dark":
            ##"sha256:24dba66c1d2ba19e918a4448c6dba701df782fe241ae2e4d71bccd48ab52947a"##,
        "item/typography/1/reader-light":
            ##"sha256:fcf491c6ce7fe4237de5ca645a7ee1c66c388fb0abcf2675297270fad60d4774"##,
        "item/typography/1/thumbnail-dark":
            ##"sha256:28df80f6b12585d655d4b33b0ecac5bc85039265e0daf25be50b210c8e9599cc"##,
        "item/typography/1/thumbnail-light":
            ##"sha256:7871634a4b0557dc78ccd0e1b3d91132582fe4a017d1bbf64e6ed2722794fb2f"##,
        "item/typography/10/census":
            ##"sha256:a361a03a8d4752034f3ab115cf83d775ac360b10f811c00e1eca758765bfcd77"##,
        "item/typography/10/thumbnail-dark":
            ##"sha256:2f8cb0437eb73b3f17011468e31e98b838335d290d8c1765923748e981e0a6b8"##,
        "item/typography/10/thumbnail-light":
            ##"sha256:f4841383c0ccbbeeaf311dd7eb10c1c693adcf5fd3d2a489f726e90bac2f92f2"##,
        "item/typography/2/census":
            ##"sha256:19e1278f358a1d25d1cf0804a64922649ec7fc08dcb39affd5ea052b4ba374f3"##,
        "item/typography/2/reader-dark":
            ##"sha256:da416a985ba45da4d3522d3e6875b498dad7f48e936b2d93b9caca5e4958adad"##,
        "item/typography/2/reader-light":
            ##"sha256:0139d65d3c2a677ebaa84f576c7b5091c086014c2f14c780c1db5f3cce4c0eb3"##,
        "item/typography/2/thumbnail-dark":
            ##"sha256:556788c96048a6b13eafe8e1276a681d7d1ee0ee2f922151987857b4ad521427"##,
        "item/typography/2/thumbnail-light":
            ##"sha256:99e568eac7441536883c95e375cbe0dd0ec53d181cd2084d279a907b59163e84"##,
        "item/typography/3/reader-dark":
            ##"sha256:bd977f527782d14ce4564658521fd5ae9e3e76fd2d401a7f05f1fd5bd0279039"##,
        "item/typography/3/reader-light":
            ##"sha256:1e22dc28b0e06309cd1073271357d6f30133a531e3327c03be76751736145d3e"##,
        "item/typography/4/census":
            ##"sha256:2768b36d72e3421c4062ae365722e961bcfd50bb957f2bb1724bb79a6e2c52c7"##,
        "item/typography/4/reader-dark":
            ##"sha256:610139ce9b684d1d5d4808c089f49949eaec8c4254d5662598adb003163ea5e0"##,
        "item/typography/4/reader-light":
            ##"sha256:f7c77f6310a18c47c58133ed140a1e5aa527230864f2e52aca4f462f16fe76c4"##,
        "item/typography/4/thumbnail-dark":
            ##"sha256:d91e00d8b0bfe4d5504bdbd7b09df26c269627c80be5ee4e697264bac9711783"##,
        "item/typography/4/thumbnail-light":
            ##"sha256:d313a1ebf77d3f2a1b767841ca853d713964ba3ecd90fb23cdadd8793cb50afa"##,
        "item/typography/5/census":
            ##"sha256:37db7824f3b00fc24dce6e02b852af89830e99aec8f61a91d3a0a121bc5c60a0"##,
        "item/typography/5/reader-dark":
            ##"sha256:24dba66c1d2ba19e918a4448c6dba701df782fe241ae2e4d71bccd48ab52947a"##,
        "item/typography/5/reader-light":
            ##"sha256:fcf491c6ce7fe4237de5ca645a7ee1c66c388fb0abcf2675297270fad60d4774"##,
        "item/typography/5/thumbnail-dark":
            ##"sha256:28df80f6b12585d655d4b33b0ecac5bc85039265e0daf25be50b210c8e9599cc"##,
        "item/typography/5/thumbnail-light":
            ##"sha256:7871634a4b0557dc78ccd0e1b3d91132582fe4a017d1bbf64e6ed2722794fb2f"##,
        "item/typography/6/census":
            ##"sha256:56e6fed2a82f6bcaf5e66c6575efa89d43e1330e6f23d5327300293e597af5da"##,
        "item/typography/6/reader-dark":
            ##"sha256:7aee425589a3e8dd0e09178c4d20d819b912329ab54f3eb9731f9f4830046ba6"##,
        "item/typography/6/reader-light":
            ##"sha256:d4e25d2baa8743f296023d8aa8d05f9ebed76f0ca5a1c69b45a3df82db96dc66"##,
        "item/typography/6/thumbnail-dark":
            ##"sha256:03355ac59e3700b34fb139ed488b8cd06f2a016adb06fc8562d863341b8a7620"##,
        "item/typography/6/thumbnail-light":
            ##"sha256:9a9ddd8871ebc2fa64eac0360802ed1786600ab11588da8ece4145fb84780d82"##,
        "item/typography/7/census":
            ##"sha256:ffbbd0c904097484de79d12643585746ab89bf12a5b0112d5405f3cc5a33c335"##,
        "item/typography/7/reader-dark":
            ##"sha256:423afcec8eea1afacf3712215d13aa6301d7446f442320804214151d69b3703a"##,
        "item/typography/7/reader-light":
            ##"sha256:4104ff847b6f4e4f154d0d90de418835feae49a017792cf4d7532f4b92a233d5"##,
        "item/typography/7/thumbnail-dark":
            ##"sha256:35feaa37e7c57cea6b226e572e764a95dd44aca12d5d343ca16f115d4f0e6b87"##,
        "item/typography/7/thumbnail-light":
            ##"sha256:42af8451f1c0e34cee8b5f48ba49e550ce6990b5e871e38eb311864c887a7c55"##,
        "item/typography/8/census":
            ##"sha256:9b22091e3d7f48c200510c8a97fd9d3541d7f5cc008b16dd131a23054887271b"##,
        "item/typography/8/reader-dark":
            ##"sha256:e561c14562723ff0d6e0876e72565cd4f992b1be13108e650926dc34c63971ad"##,
        "item/typography/8/reader-light":
            ##"sha256:47a80c6707bc39b253c29681c6fb15ba8e108a5f2bc498654428f9c9145ff20f"##,
        "item/typography/8/thumbnail-dark":
            ##"sha256:b340a07cc4a6d678fd1fd4405c0ae8b4f3be7529d60bb9717c4456603c2ea8ab"##,
        "item/typography/8/thumbnail-light":
            ##"sha256:e742bd901eebdc02675b1b4498688929b153fdbd6cd1c22a8b24839fe830bb1d"##,
        "item/typography/9/census":
            ##"sha256:144c45d2e935bd7483846da54fccfaf8da9c55798b37b1b6ba71e5b2a4a29a29"##,
        "item/typography/9/thumbnail-dark":
            ##"sha256:2f5695a36d895154c18e2695532fe9320fd4fceb8689b11f0f25248aa57f6d68"##,
        "item/typography/9/thumbnail-light":
            ##"sha256:b39c1f537f8629dcddc57b75e4fa33d58a69305343515d50cb4239b84b885346"##,
        "metrics/colored/continuous/key":
            ##"{"_washiMetrics":{"columnMode":0,"singleBottom":52,"singleLeft":56,"singleRight":56,"singleTop":56,"spreadBottom":52,"spreadLeft":56,"spreadRight":56,"spreadTop":56,"viewportHeight":900,"viewportWidth":1440},"allowsScriptedContent":false,"defaultFontCSS":"","engine":5,"fixedLayout":false,"flow":"scrolled-continuous","fontScale":1,"gap":0,"gutter":93,"height":792,"keysEnabled":false,"spread":false,"userCSS":"","width":1328}"##,
        "metrics/colored/continuous/size":
            ##"1328.0x792.0 pages=1 spread=false gap=0.0 gutter=93.0"##,
        "metrics/colored/double/key":
            ##"{"_washiMetrics":{"columnMode":2,"singleBottom":52,"singleLeft":56,"singleRight":56,"singleTop":56,"spreadBottom":52,"spreadLeft":56,"spreadRight":56,"spreadTop":56,"viewportHeight":900,"viewportWidth":1440},"allowsScriptedContent":false,"defaultFontCSS":"","engine":5,"fixedLayout":false,"flow":"paginated","fontScale":1,"gap":0,"gutter":93,"height":792,"keysEnabled":false,"spread":true,"userCSS":"","width":1328}"##,
        "metrics/colored/double/size":
            ##"1328.0x792.0 pages=2 spread=true gap=0.0 gutter=93.0"##,
        "metrics/colored/fraction/key":
            ##"{"_washiMetrics":{"columnMode":0,"singleBottom":52,"singleLeft":56,"singleRight":56,"singleTop":56,"spreadBottom":52,"spreadLeft":56,"spreadRight":56,"spreadTop":56,"viewportHeight":767.25,"viewportWidth":1023.5},"allowsScriptedContent":false,"defaultFontCSS":"","engine":5,"fixedLayout":false,"flow":"auto","fontScale":1,"gap":0,"gutter":64,"height":659,"keysEnabled":false,"spread":true,"userCSS":"","width":911}"##,
        "metrics/colored/fraction/size":
            ##"911.5x659.25 pages=2 spread=true gap=0.0 gutter=64.0"##,
        "metrics/colored/matrix":
            ##"sha256:32cbd2e3de84f05b15d39d298efdad521f05834ac48f6bc3ba94a9f09a189e2b"##,
        "metrics/colored/scrolled/key":
            ##"{"_washiMetrics":{"columnMode":2,"singleBottom":52,"singleLeft":56,"singleRight":56,"singleTop":56,"spreadBottom":52,"spreadLeft":56,"spreadRight":56,"spreadTop":56,"viewportHeight":1000,"viewportWidth":700},"allowsScriptedContent":false,"defaultFontCSS":"","engine":5,"fixedLayout":false,"flow":"scrolled-doc","fontScale":1,"gap":0,"gutter":44,"height":892,"keysEnabled":false,"spread":false,"userCSS":"","width":588}"##,
        "metrics/colored/scrolled/size":
            ##"588.0x892.0 pages=1 spread=false gap=0.0 gutter=44.0"##,
        "metrics/colored/single/key":
            ##"{"_washiMetrics":{"columnMode":1,"singleBottom":52,"singleLeft":56,"singleRight":56,"singleTop":56,"spreadBottom":52,"spreadLeft":56,"spreadRight":56,"spreadTop":56,"viewportHeight":600,"viewportWidth":800},"allowsScriptedContent":false,"defaultFontCSS":"","engine":5,"fixedLayout":false,"flow":"auto","fontScale":1,"gap":0,"gutter":48,"height":492,"keysEnabled":false,"spread":false,"userCSS":"","width":688}"##,
        "metrics/colored/single/size":
            ##"688.0x492.0 pages=1 spread=false gap=0.0 gutter=48.0"##,
        "metrics/default/continuous/key":
            ##"{"_washiMetrics":{"columnMode":0,"singleBottom":52,"singleLeft":56,"singleRight":56,"singleTop":56,"spreadBottom":52,"spreadLeft":56,"spreadRight":56,"spreadTop":56,"viewportHeight":900,"viewportWidth":1440},"allowsScriptedContent":false,"defaultFontCSS":"","engine":5,"fixedLayout":false,"flow":"scrolled-continuous","fontScale":1,"gap":24,"gutter":93,"height":792,"keysEnabled":false,"spread":false,"userCSS":"","width":1328}"##,
        "metrics/default/continuous/size":
            ##"1328.0x792.0 pages=1 spread=false gap=24.0 gutter=93.0"##,
        "metrics/default/double/key":
            ##"{"_washiMetrics":{"columnMode":2,"singleBottom":52,"singleLeft":56,"singleRight":56,"singleTop":56,"spreadBottom":52,"spreadLeft":56,"spreadRight":56,"spreadTop":56,"viewportHeight":900,"viewportWidth":1440},"allowsScriptedContent":false,"defaultFontCSS":"","engine":5,"fixedLayout":false,"flow":"paginated","fontScale":1,"gap":24,"gutter":93,"height":792,"keysEnabled":false,"spread":true,"userCSS":"","width":1328}"##,
        "metrics/default/double/size":
            ##"1328.0x792.0 pages=2 spread=true gap=24.0 gutter=93.0"##,
        "metrics/default/fraction/key":
            ##"{"_washiMetrics":{"columnMode":0,"singleBottom":52,"singleLeft":56,"singleRight":56,"singleTop":56,"spreadBottom":52,"spreadLeft":56,"spreadRight":56,"spreadTop":56,"viewportHeight":767.25,"viewportWidth":1023.5},"allowsScriptedContent":false,"defaultFontCSS":"","engine":5,"fixedLayout":false,"flow":"auto","fontScale":1,"gap":24,"gutter":64,"height":659,"keysEnabled":false,"spread":true,"userCSS":"","width":911}"##,
        "metrics/default/fraction/size":
            ##"911.5x659.25 pages=2 spread=true gap=24.0 gutter=64.0"##,
        "metrics/default/matrix":
            ##"sha256:8ac183debe08733d1abf128feb354443f4a03e10099a334020c812a1a2558bd0"##,
        "metrics/default/scrolled/key":
            ##"{"_washiMetrics":{"columnMode":2,"singleBottom":52,"singleLeft":56,"singleRight":56,"singleTop":56,"spreadBottom":52,"spreadLeft":56,"spreadRight":56,"spreadTop":56,"viewportHeight":1000,"viewportWidth":700},"allowsScriptedContent":false,"defaultFontCSS":"","engine":5,"fixedLayout":false,"flow":"scrolled-doc","fontScale":1,"gap":24,"gutter":44,"height":892,"keysEnabled":false,"spread":false,"userCSS":"","width":588}"##,
        "metrics/default/scrolled/size":
            ##"588.0x892.0 pages=1 spread=false gap=24.0 gutter=44.0"##,
        "metrics/default/single/key":
            ##"{"_washiMetrics":{"columnMode":1,"singleBottom":52,"singleLeft":56,"singleRight":56,"singleTop":56,"spreadBottom":52,"spreadLeft":56,"spreadRight":56,"spreadTop":56,"viewportHeight":600,"viewportWidth":800},"allowsScriptedContent":false,"defaultFontCSS":"","engine":5,"fixedLayout":false,"flow":"auto","fontScale":1,"gap":24,"gutter":48,"height":492,"keysEnabled":false,"spread":false,"userCSS":"","width":688}"##,
        "metrics/default/single/size":
            ##"688.0x492.0 pages=1 spread=false gap=24.0 gutter=48.0"##,
        "metrics/readable/continuous/key":
            ##"{"_washiMetrics":{"columnMode":0,"singleBottom":0,"singleLeft":0,"singleRight":0,"singleTop":0,"spreadBottom":0,"spreadLeft":0,"spreadRight":0,"spreadTop":0,"viewportHeight":900,"viewportWidth":1440},"allowsScriptedContent":true,"defaultFontCSS":"","engine":5,"fixedLayout":false,"flow":"scrolled-continuous","fontScale":0.75,"gap":24,"gutter":96,"height":900,"keysEnabled":false,"spread":false,"userCSS":"\/* washi-font-scale: 0.75 *\/\n","width":1440}"##,
        "metrics/readable/continuous/size":
            ##"1440.0x900.0 pages=1 spread=false gap=24.0 gutter=96.0"##,
        "metrics/readable/double/key":
            ##"{"_washiMetrics":{"columnMode":2,"singleBottom":0,"singleLeft":0,"singleRight":0,"singleTop":0,"spreadBottom":0,"spreadLeft":0,"spreadRight":0,"spreadTop":0,"viewportHeight":900,"viewportWidth":1440},"allowsScriptedContent":true,"defaultFontCSS":"","engine":5,"fixedLayout":false,"flow":"paginated","fontScale":0.75,"gap":24,"gutter":96,"height":900,"keysEnabled":false,"spread":true,"userCSS":"\/* washi-font-scale: 0.75 *\/\n","width":1440}"##,
        "metrics/readable/double/size":
            ##"1440.0x900.0 pages=2 spread=true gap=24.0 gutter=96.0"##,
        "metrics/readable/fraction/key":
            ##"{"_washiMetrics":{"columnMode":0,"singleBottom":0,"singleLeft":0,"singleRight":0,"singleTop":0,"spreadBottom":0,"spreadLeft":0,"spreadRight":0,"spreadTop":0,"viewportHeight":767.25,"viewportWidth":1023.5},"allowsScriptedContent":true,"defaultFontCSS":"","engine":5,"fixedLayout":false,"flow":"auto","fontScale":0.75,"gap":24,"gutter":72,"height":767,"keysEnabled":false,"spread":true,"userCSS":"\/* washi-font-scale: 0.75 *\/\n","width":1023}"##,
        "metrics/readable/fraction/size":
            ##"1023.5x767.25 pages=2 spread=true gap=24.0 gutter=72.0"##,
        "metrics/readable/matrix":
            ##"sha256:69d69a72f5f30ed34325262a9459dd660a6065963d4cfce30ceaa533e5991c6e"##,
        "metrics/readable/scrolled/key":
            ##"{"_washiMetrics":{"columnMode":2,"singleBottom":0,"singleLeft":0,"singleRight":0,"singleTop":0,"spreadBottom":0,"spreadLeft":0,"spreadRight":0,"spreadTop":0,"viewportHeight":1000,"viewportWidth":700},"allowsScriptedContent":true,"defaultFontCSS":"","engine":5,"fixedLayout":false,"flow":"scrolled-doc","fontScale":0.75,"gap":24,"gutter":49,"height":1000,"keysEnabled":false,"spread":false,"userCSS":"\/* washi-font-scale: 0.75 *\/\n","width":700}"##,
        "metrics/readable/scrolled/size":
            ##"700.0x1000.0 pages=1 spread=false gap=24.0 gutter=49.0"##,
        "metrics/readable/single/key":
            ##"{"_washiMetrics":{"columnMode":1,"singleBottom":0,"singleLeft":0,"singleRight":0,"singleTop":0,"spreadBottom":0,"spreadLeft":0,"spreadRight":0,"spreadTop":0,"viewportHeight":600,"viewportWidth":800},"allowsScriptedContent":true,"defaultFontCSS":"","engine":5,"fixedLayout":false,"flow":"auto","fontScale":0.75,"gap":24,"gutter":56,"height":600,"keysEnabled":false,"spread":false,"userCSS":"\/* washi-font-scale: 0.75 *\/\n","width":800}"##,
        "metrics/readable/single/size":
            ##"800.0x600.0 pages=1 spread=false gap=24.0 gutter=56.0"##,
        "metrics/typography/continuous/key":
            ##"{"_washiMetrics":{"columnMode":0,"singleBottom":36,"singleLeft":48,"singleRight":44,"singleTop":40,"spreadBottom":28,"spreadLeft":72,"spreadRight":68,"spreadTop":32,"viewportHeight":900,"viewportWidth":1440},"allowsScriptedContent":false,"defaultFontCSS":"@layer washi-reader-default { :where(html) { font-family: \"Hiragino Mincho ProN\", serif; } }\n","engine":5,"fixedLayout":false,"flow":"scrolled-continuous","fontScale":1.25,"gap":32,"gutter":94,"height":824,"keysEnabled":false,"spread":false,"userCSS":"@namespace epub url(http:\/\/www.idpf.org\/2007\/ops);\naside[epub|type~=\"footnote\"], aside[epub|type~=\"endnote\"], aside[epub|type~=\"rearnote\"], aside[role=\"doc-footnote\"], aside[role=\"doc-endnote\"] { display: none !important; }\n\/* washi-font-scale: 1.25 *\/\nhtml { --washi-line-height-scale: 1.5; }\nbody * { line-height: calc(var(--washi-line-height-base, 1.6) * var(--washi-line-height-scale)) !important; }\nhtml:not(.washi-vertical) body, html:not(.washi-vertical) body * { letter-spacing: 0.125em !important; }\np { margin-block-end: 0.5em !important; }\nbody, body *:not(code):not(pre):not(kbd):not(samp) { font-family: \"Quote\\\" Back\\\\slash改行\", serif !important; }\nrt, rp { display: none !important; }\np { text-indent: 1em; } \/* 利用者 <\/style> *\/","width":1348}"##,
        "metrics/typography/continuous/size":
            ##"1348.0x824.0 pages=1 spread=false gap=32.0 gutter=94.0"##,
        "metrics/typography/double/key":
            ##"{"_washiMetrics":{"columnMode":2,"singleBottom":36,"singleLeft":48,"singleRight":44,"singleTop":40,"spreadBottom":28,"spreadLeft":72,"spreadRight":68,"spreadTop":32,"viewportHeight":900,"viewportWidth":1440},"allowsScriptedContent":false,"defaultFontCSS":"@layer washi-reader-default { :where(html) { font-family: \"Hiragino Mincho ProN\", serif; } }\n","engine":5,"fixedLayout":false,"flow":"paginated","fontScale":1.25,"gap":32,"gutter":91,"height":840,"keysEnabled":false,"spread":true,"userCSS":"@namespace epub url(http:\/\/www.idpf.org\/2007\/ops);\naside[epub|type~=\"footnote\"], aside[epub|type~=\"endnote\"], aside[epub|type~=\"rearnote\"], aside[role=\"doc-footnote\"], aside[role=\"doc-endnote\"] { display: none !important; }\n\/* washi-font-scale: 1.25 *\/\nhtml { --washi-line-height-scale: 1.5; }\nbody * { line-height: calc(var(--washi-line-height-base, 1.6) * var(--washi-line-height-scale)) !important; }\nhtml:not(.washi-vertical) body, html:not(.washi-vertical) body * { letter-spacing: 0.125em !important; }\np { margin-block-end: 0.5em !important; }\nbody, body *:not(code):not(pre):not(kbd):not(samp) { font-family: \"Quote\\\" Back\\\\slash改行\", serif !important; }\nrt, rp { display: none !important; }\np { text-indent: 1em; } \/* 利用者 <\/style> *\/","width":1300}"##,
        "metrics/typography/double/size":
            ##"1300.0x840.0 pages=2 spread=true gap=32.0 gutter=91.0"##,
        "metrics/typography/fraction/key":
            ##"{"_washiMetrics":{"columnMode":0,"singleBottom":36,"singleLeft":48,"singleRight":44,"singleTop":40,"spreadBottom":28,"spreadLeft":72,"spreadRight":68,"spreadTop":32,"viewportHeight":767.25,"viewportWidth":1023.5},"allowsScriptedContent":false,"defaultFontCSS":"@layer washi-reader-default { :where(html) { font-family: \"Hiragino Mincho ProN\", serif; } }\n","engine":5,"fixedLayout":false,"flow":"auto","fontScale":1.25,"gap":32,"gutter":62,"height":707,"keysEnabled":false,"spread":true,"userCSS":"@namespace epub url(http:\/\/www.idpf.org\/2007\/ops);\naside[epub|type~=\"footnote\"], aside[epub|type~=\"endnote\"], aside[epub|type~=\"rearnote\"], aside[role=\"doc-footnote\"], aside[role=\"doc-endnote\"] { display: none !important; }\n\/* washi-font-scale: 1.25 *\/\nhtml { --washi-line-height-scale: 1.5; }\nbody * { line-height: calc(var(--washi-line-height-base, 1.6) * var(--washi-line-height-scale)) !important; }\nhtml:not(.washi-vertical) body, html:not(.washi-vertical) body * { letter-spacing: 0.125em !important; }\np { margin-block-end: 0.5em !important; }\nbody, body *:not(code):not(pre):not(kbd):not(samp) { font-family: \"Quote\\\" Back\\\\slash改行\", serif !important; }\nrt, rp { display: none !important; }\np { text-indent: 1em; } \/* 利用者 <\/style> *\/","width":883}"##,
        "metrics/typography/fraction/size":
            ##"883.5x707.25 pages=2 spread=true gap=32.0 gutter=62.0"##,
        "metrics/typography/matrix":
            ##"sha256:e517565b55527db6473ad4a2283a48b2e648dadbc203bba370cc8a2aa05a9222"##,
        "metrics/typography/scrolled/key":
            ##"{"_washiMetrics":{"columnMode":2,"singleBottom":36,"singleLeft":48,"singleRight":44,"singleTop":40,"spreadBottom":28,"spreadLeft":72,"spreadRight":68,"spreadTop":32,"viewportHeight":1000,"viewportWidth":700},"allowsScriptedContent":false,"defaultFontCSS":"@layer washi-reader-default { :where(html) { font-family: \"Hiragino Mincho ProN\", serif; } }\n","engine":5,"fixedLayout":false,"flow":"scrolled-doc","fontScale":1.25,"gap":32,"gutter":44,"height":924,"keysEnabled":false,"spread":false,"userCSS":"@namespace epub url(http:\/\/www.idpf.org\/2007\/ops);\naside[epub|type~=\"footnote\"], aside[epub|type~=\"endnote\"], aside[epub|type~=\"rearnote\"], aside[role=\"doc-footnote\"], aside[role=\"doc-endnote\"] { display: none !important; }\n\/* washi-font-scale: 1.25 *\/\nhtml { --washi-line-height-scale: 1.5; }\nbody * { line-height: calc(var(--washi-line-height-base, 1.6) * var(--washi-line-height-scale)) !important; }\nhtml:not(.washi-vertical) body, html:not(.washi-vertical) body * { letter-spacing: 0.125em !important; }\np { margin-block-end: 0.5em !important; }\nbody, body *:not(code):not(pre):not(kbd):not(samp) { font-family: \"Quote\\\" Back\\\\slash改行\", serif !important; }\nrt, rp { display: none !important; }\np { text-indent: 1em; } \/* 利用者 <\/style> *\/","width":608}"##,
        "metrics/typography/scrolled/size":
            ##"608.0x924.0 pages=1 spread=false gap=32.0 gutter=44.0"##,
        "metrics/typography/single/key":
            ##"{"_washiMetrics":{"columnMode":1,"singleBottom":36,"singleLeft":48,"singleRight":44,"singleTop":40,"spreadBottom":28,"spreadLeft":72,"spreadRight":68,"spreadTop":32,"viewportHeight":600,"viewportWidth":800},"allowsScriptedContent":false,"defaultFontCSS":"@layer washi-reader-default { :where(html) { font-family: \"Hiragino Mincho ProN\", serif; } }\n","engine":5,"fixedLayout":false,"flow":"auto","fontScale":1.25,"gap":32,"gutter":50,"height":524,"keysEnabled":false,"spread":false,"userCSS":"@namespace epub url(http:\/\/www.idpf.org\/2007\/ops);\naside[epub|type~=\"footnote\"], aside[epub|type~=\"endnote\"], aside[epub|type~=\"rearnote\"], aside[role=\"doc-footnote\"], aside[role=\"doc-endnote\"] { display: none !important; }\n\/* washi-font-scale: 1.25 *\/\nhtml { --washi-line-height-scale: 1.5; }\nbody * { line-height: calc(var(--washi-line-height-base, 1.6) * var(--washi-line-height-scale)) !important; }\nhtml:not(.washi-vertical) body, html:not(.washi-vertical) body * { letter-spacing: 0.125em !important; }\np { margin-block-end: 0.5em !important; }\nbody, body *:not(code):not(pre):not(kbd):not(samp) { font-family: \"Quote\\\" Back\\\\slash改行\", serif !important; }\nrt, rp { display: none !important; }\np { text-indent: 1em; } \/* 利用者 <\/style> *\/","width":708}"##,
        "metrics/typography/single/size":
            ##"708.0x524.0 pages=1 spread=false gap=32.0 gutter=50.0"##,
        "number/all/double/key":
            ##"{"_washiMetrics":{"columnMode":2,"singleBottom":0.10000000000000001,"singleLeft":20.699999999999999,"singleRight":33.299999999999997,"singleTop":12.300000000000001,"spreadBottom":7.7699999999999996,"spreadLeft":61.899999999999999,"spreadRight":48.200000000000003,"spreadTop":5.5499999999999998,"viewportHeight":799.89999999999998,"viewportWidth":1280.4000000000001},"allowsScriptedContent":false,"defaultFontCSS":"","engine":5,"fixedLayout":false,"flow":"auto","fontScale":1.1000000000000001,"gap":18.600000000000001,"gutter":82,"height":786,"keysEnabled":false,"spread":true,"userCSS":"\/* washi-font-scale: 1.1 *\/\nhtml { --washi-line-height-scale: 1.7; }\nbody * { line-height: calc(var(--washi-line-height-base, 1.6) * var(--washi-line-height-scale)) !important; }\nhtml:not(.washi-vertical) body, html:not(.washi-vertical) body * { letter-spacing: 0.05em !important; }\n","width":1170}"##,
        "number/all/double/plan":
            ##"1170.3000000000002x786.5799999999999 {"_washiMetrics":{"columnMode":2,"singleBottom":0.10000000000000001,"singleLeft":20.699999999999999,"singleRight":33.299999999999997,"singleTop":12.300000000000001,"spreadBottom":7.7699999999999996,"spreadLeft":61.899999999999999,"spreadRight":48.200000000000003,"spreadTop":5.5499999999999998,"viewportHeight":799.89999999999998,"viewportWidth":1280.4000000000001},"allowsScriptedContent":false,"defaultFontCSS":"","engine":5,"fixedLayout":false,"flow":"auto","fontScale":1.1000000000000001,"gap":18.600000000000001,"gutter":82,"height":786,"keysEnabled":false,"spread":true,"userCSS":"\/* washi-font-scale: 1.1 *\/\nhtml { --washi-line-height-scale: 1.7; }\nbody * { line-height: calc(var(--washi-line-height-base, 1.6) * var(--washi-line-height-scale)) !important; }\nhtml:not(.washi-vertical) body, html:not(.washi-vertical) body * { letter-spacing: 0.05em !important; }\n","width":1170}"##,
        "number/all/double/size":
            ##"1170.3x786.58 pages=2 spread=true gap=18.6 gutter=82.0"##,
        "number/all/double/themed":
            ##"sha256:f8a23d8fcd7e192f691881073dc5c6dc6e5972a588957ec7716836f90a443a20"##,
        "number/all/single/key":
            ##"{"_washiMetrics":{"columnMode":1,"singleBottom":0.10000000000000001,"singleLeft":20.699999999999999,"singleRight":33.299999999999997,"singleTop":12.300000000000001,"spreadBottom":7.7699999999999996,"spreadLeft":61.899999999999999,"spreadRight":48.200000000000003,"spreadTop":5.5499999999999998,"viewportHeight":600,"viewportWidth":800},"allowsScriptedContent":false,"defaultFontCSS":"","engine":5,"fixedLayout":false,"flow":"auto","fontScale":1.1000000000000001,"gap":18.600000000000001,"gutter":52,"height":587,"keysEnabled":false,"spread":false,"userCSS":"\/* washi-font-scale: 1.1 *\/\nhtml { --washi-line-height-scale: 1.7; }\nbody * { line-height: calc(var(--washi-line-height-base, 1.6) * var(--washi-line-height-scale)) !important; }\nhtml:not(.washi-vertical) body, html:not(.washi-vertical) body * { letter-spacing: 0.05em !important; }\n","width":746}"##,
        "number/all/single/plan":
            ##"746.0x587.6 {"_washiMetrics":{"columnMode":1,"singleBottom":0.10000000000000001,"singleLeft":20.699999999999999,"singleRight":33.299999999999997,"singleTop":12.300000000000001,"spreadBottom":7.7699999999999996,"spreadLeft":61.899999999999999,"spreadRight":48.200000000000003,"spreadTop":5.5499999999999998,"viewportHeight":600,"viewportWidth":800},"allowsScriptedContent":false,"defaultFontCSS":"","engine":5,"fixedLayout":false,"flow":"auto","fontScale":1.1000000000000001,"gap":18.600000000000001,"gutter":52,"height":587,"keysEnabled":false,"spread":false,"userCSS":"\/* washi-font-scale: 1.1 *\/\nhtml { --washi-line-height-scale: 1.7; }\nbody * { line-height: calc(var(--washi-line-height-base, 1.6) * var(--washi-line-height-scale)) !important; }\nhtml:not(.washi-vertical) body, html:not(.washi-vertical) body * { letter-spacing: 0.05em !important; }\n","width":746}"##,
        "number/all/single/size":
            ##"746.0x587.6 pages=1 spread=false gap=18.6 gutter=52.0"##,
        "number/all/single/themed":
            ##"sha256:7662d5b416e7f96440bae1a2814fe7bf06c4bb6649cef33a9c2d4990308d2656"##,
        "number/insets/double/key":
            ##"{"_washiMetrics":{"columnMode":2,"singleBottom":0.10000000000000001,"singleLeft":20.699999999999999,"singleRight":33.299999999999997,"singleTop":12.300000000000001,"spreadBottom":0.10000000000000001,"spreadLeft":20.699999999999999,"spreadRight":33.299999999999997,"spreadTop":12.300000000000001,"viewportHeight":799.89999999999998,"viewportWidth":1280.4000000000001},"allowsScriptedContent":false,"defaultFontCSS":"","engine":5,"fixedLayout":false,"flow":"auto","fontScale":1,"gap":24,"gutter":86,"height":787,"keysEnabled":false,"spread":true,"userCSS":"","width":1226}"##,
        "number/insets/double/plan":
            ##"1226.4x787.5 {"_washiMetrics":{"columnMode":2,"singleBottom":0.10000000000000001,"singleLeft":20.699999999999999,"singleRight":33.299999999999997,"singleTop":12.300000000000001,"spreadBottom":0.10000000000000001,"spreadLeft":20.699999999999999,"spreadRight":33.299999999999997,"spreadTop":12.300000000000001,"viewportHeight":799.89999999999998,"viewportWidth":1280.4000000000001},"allowsScriptedContent":false,"defaultFontCSS":"","engine":5,"fixedLayout":false,"flow":"auto","fontScale":1,"gap":24,"gutter":86,"height":787,"keysEnabled":false,"spread":true,"userCSS":"","width":1226}"##,
        "number/insets/double/size":
            ##"1226.4x787.5 pages=2 spread=true gap=24.0 gutter=86.0"##,
        "number/insets/double/themed":
            ##"sha256:91ca1149513843e73e9d76e79bef505dc316482cf7079ba3f2a5d7d265e28ac0"##,
        "number/insets/single/key":
            ##"{"_washiMetrics":{"columnMode":1,"singleBottom":0.10000000000000001,"singleLeft":20.699999999999999,"singleRight":33.299999999999997,"singleTop":12.300000000000001,"spreadBottom":0.10000000000000001,"spreadLeft":20.699999999999999,"spreadRight":33.299999999999997,"spreadTop":12.300000000000001,"viewportHeight":600,"viewportWidth":800},"allowsScriptedContent":false,"defaultFontCSS":"","engine":5,"fixedLayout":false,"flow":"auto","fontScale":1,"gap":24,"gutter":52,"height":587,"keysEnabled":false,"spread":false,"userCSS":"","width":746}"##,
        "number/insets/single/plan":
            ##"746.0x587.6 {"_washiMetrics":{"columnMode":1,"singleBottom":0.10000000000000001,"singleLeft":20.699999999999999,"singleRight":33.299999999999997,"singleTop":12.300000000000001,"spreadBottom":0.10000000000000001,"spreadLeft":20.699999999999999,"spreadRight":33.299999999999997,"spreadTop":12.300000000000001,"viewportHeight":600,"viewportWidth":800},"allowsScriptedContent":false,"defaultFontCSS":"","engine":5,"fixedLayout":false,"flow":"auto","fontScale":1,"gap":24,"gutter":52,"height":587,"keysEnabled":false,"spread":false,"userCSS":"","width":746}"##,
        "number/insets/single/size":
            ##"746.0x587.6 pages=1 spread=false gap=24.0 gutter=52.0"##,
        "number/insets/single/themed":
            ##"sha256:c939b9f6108948a23786fba0a81cf2606b9af465448d2c4b9c9f8b86924c09ce"##,
        "number/scale/double/key":
            ##"{"_washiMetrics":{"columnMode":2,"singleBottom":52,"singleLeft":56,"singleRight":56,"singleTop":56,"spreadBottom":52,"spreadLeft":56,"spreadRight":56,"spreadTop":56,"viewportHeight":799.89999999999998,"viewportWidth":1280.4000000000001},"allowsScriptedContent":false,"defaultFontCSS":"","engine":5,"fixedLayout":false,"flow":"auto","fontScale":1.1000000000000001,"gap":24,"gutter":82,"height":691,"keysEnabled":false,"spread":true,"userCSS":"\/* washi-font-scale: 1.1 *\/\n","width":1168}"##,
        "number/scale/double/plan":
            ##"1168.4x691.9 {"_washiMetrics":{"columnMode":2,"singleBottom":52,"singleLeft":56,"singleRight":56,"singleTop":56,"spreadBottom":52,"spreadLeft":56,"spreadRight":56,"spreadTop":56,"viewportHeight":799.89999999999998,"viewportWidth":1280.4000000000001},"allowsScriptedContent":false,"defaultFontCSS":"","engine":5,"fixedLayout":false,"flow":"auto","fontScale":1.1000000000000001,"gap":24,"gutter":82,"height":691,"keysEnabled":false,"spread":true,"userCSS":"\/* washi-font-scale: 1.1 *\/\n","width":1168}"##,
        "number/scale/double/size":
            ##"1168.4x691.9 pages=2 spread=true gap=24.0 gutter=82.0"##,
        "number/scale/double/themed":
            ##"sha256:3b04337c1556f548835c1a2f47f356c3ff20353c815452852e147373b66ec602"##,
        "number/scale/single/key":
            ##"{"_washiMetrics":{"columnMode":1,"singleBottom":52,"singleLeft":56,"singleRight":56,"singleTop":56,"spreadBottom":52,"spreadLeft":56,"spreadRight":56,"spreadTop":56,"viewportHeight":600,"viewportWidth":800},"allowsScriptedContent":false,"defaultFontCSS":"","engine":5,"fixedLayout":false,"flow":"auto","fontScale":1.1000000000000001,"gap":24,"gutter":48,"height":492,"keysEnabled":false,"spread":false,"userCSS":"\/* washi-font-scale: 1.1 *\/\n","width":688}"##,
        "number/scale/single/plan":
            ##"688.0x492.0 {"_washiMetrics":{"columnMode":1,"singleBottom":52,"singleLeft":56,"singleRight":56,"singleTop":56,"spreadBottom":52,"spreadLeft":56,"spreadRight":56,"spreadTop":56,"viewportHeight":600,"viewportWidth":800},"allowsScriptedContent":false,"defaultFontCSS":"","engine":5,"fixedLayout":false,"flow":"auto","fontScale":1.1000000000000001,"gap":24,"gutter":48,"height":492,"keysEnabled":false,"spread":false,"userCSS":"\/* washi-font-scale: 1.1 *\/\n","width":688}"##,
        "number/scale/single/size":
            ##"688.0x492.0 pages=1 spread=false gap=24.0 gutter=48.0"##,
        "number/scale/single/themed":
            ##"sha256:0fe731004ecc4424f87f1967fb29e92ecb5cc82b83aab03094b82606f8e04cbd"##,
        "number/scale/sweep":
            ##"sha256:7de6e6d00676abde273915ac04ba5412df57795501ebfbc34996c8efaddd751c"##,
        "plan/colored/matrix":
            ##"sha256:fb5b2c67a19c1807e717b78adb6d502b7159bb36f44d254478bcad2faad59d1f"##,
        "plan/default/matrix":
            ##"sha256:7a2b1b62997bac1038ef9afe617bee8d5361c8890684538d1609b02deea294dd"##,
        "plan/empty/auto":
            ##"0.0x0.0 {"flow":"auto"}"##,
        "plan/empty/scrolled-doc":
            ##"0.0x0.0 {"flow":"scrolled-doc","spread":false}"##,
        "plan/legacy/auto":
            ##"600.0x500.0 {"engine":4,"flow":"auto","height":500,"spread":true,"width":600}"##,
        "plan/legacy/scrolled-doc":
            ##"600.0x500.0 {"engine":4,"flow":"scrolled-doc","height":500,"spread":false,"width":600}"##,
        "plan/malformed/auto":
            ##"0.0x0.0 not json"##,
        "plan/malformed/scrolled-doc":
            ##"0.0x0.0 not json"##,
        "plan/readable/matrix":
            ##"sha256:97e9695879755d0ba2e4473def42e51b55197601b314ef21b571d3e9ca6ef05a"##,
        "plan/typography/matrix":
            ##"sha256:7fd8d888f0442edb2014a9a0c4313ca00bbfd1f241488e0f770db8247c719e2e"##,
    ]
}
