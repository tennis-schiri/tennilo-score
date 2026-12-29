// TENNILO Score · iPhone: vollständige Web-Demo als lokale App-Ansicht
// Copyright (c) 2026 Michael Wiedeck. All rights reserved.
import SwiftUI
import WebKit
import Combine
import CryptoKit
import UIKit
import PDFKit

private let appBackground = Color(red: 0.03, green: 0.06, blue: 0.11)

struct PhoneContentView: View {
    @StateObject private var host = NativeDemoHost()
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        ZStack {
            appBackground.ignoresSafeArea()
            DemoWebView(host: host)
                .ignoresSafeArea()
            if host.loading || host.error != nil {
                VStack(spacing: 16) {
                    Image("ScoreMark").resizable().scaledToFit().frame(width: 64, height: 64).clipShape(RoundedRectangle(cornerRadius: 15))
                    Text("TENNILO SCORE").font(.headline).tracking(2)
                    if let error = host.error {
                        Text(error).multilineTextAlignment(.center).font(.caption)
                        Button("Erneut versuchen") { host.retry() }
                            .buttonStyle(.borderedProminent)
                    } else {
                        ProgressView().tint(.white)
                        Text("TENNILO Score wird vorbereitet").font(.caption)
                    }
                }
                .foregroundStyle(.white)
                .padding(25)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(appBackground)
            }
        }
        .preferredColorScheme(.dark)
        .sheet(isPresented: $host.showWatchStatus) {
            VStack(alignment: .leading, spacing: 15) {
                Text("TENNILO Score · Watch-Verbindung").font(.headline)
                Text(host.watchStatus).font(.subheadline)
                Text("Demo-Quelle: " + host.demoSourceStatus).font(.caption)
                Text(host.watchDiagnostic)
                    .font(.system(size: 11, design: .monospaced))
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                if let issue = host.watchError {
                    Text("Letzte Übertragungsmeldung: " + issue)
                        .font(.caption2).foregroundStyle(.orange)
                }
                if let date = host.lastWatchSnapshotAt {
                    Text("Letzter gesendeter Stand: " + date.formatted(date: .omitted, time: .standard))
                        .font(.caption)
                }
                Text("Öffne TENNILO Score auf der Watch. Im Watch-Menü kann der Spielstand erneut abgefragt werden.")
                    .font(.caption).foregroundStyle(.secondary)
                Button("Verbindung prüfen und Spielstand senden") { host.forceWatchSync() }
                    .buttonStyle(.borderedProminent)
                Button("Schließen") { host.showWatchStatus = false }
                    .buttonStyle(.bordered)
                Spacer()
            }
            .padding(24)
            .presentationDetents([.medium, .large])
        }
        .sheet(item: $host.extrasSheet) { page in
            ScorePhoneExtras(page: page, english: host.extrasEnglish)
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { host.applicationBecameActive() }
        }
    }
}

private struct DemoWebView: UIViewRepresentable {
    @ObservedObject var host: NativeDemoHost

    func makeUIView(context: Context) -> WKWebView {
        let controller = WKUserContentController()
        controller.add(host, name: "tenniloScore")
        // Applies to existing cached demos too, without replacing their file or archive.
        controller.addUserScript(WKUserScript(source: NativeDemoHost.menuPolishScript,
                                              injectionTime: .atDocumentEnd,
                                              forMainFrameOnly: true))
        let configuration = WKWebViewConfiguration()
        configuration.userContentController = controller
        configuration.websiteDataStore = .default()
        configuration.defaultWebpagePreferences.allowsContentJavaScript = true
        let webView = WKWebView(frame: .zero, configuration: configuration)
        webView.isOpaque = false
        webView.backgroundColor = UIColor(red: 0.03, green: 0.06, blue: 0.11, alpha: 1)
        webView.scrollView.contentInsetAdjustmentBehavior = .never
        webView.scrollView.bounces = false
        webView.navigationDelegate = host
        webView.uiDelegate = host
        host.attach(webView)
        return webView
    }

    func updateUIView(_ uiView: WKWebView, context: Context) { }

    static func dismantleUIView(_ uiView: WKWebView, coordinator: ()) {
        uiView.configuration.userContentController.removeScriptMessageHandler(forName: "tenniloScore")
    }
}

@MainActor private final class NativeDemoHost: NSObject, ObservableObject, WKScriptMessageHandler, WKNavigationDelegate, WKUIDelegate {
    @Published var loading = true
    @Published private(set) var demoMenuOpen = false
    @Published var showWatchStatus = false
    @Published var extrasSheet: ScoreExtrasSheet?
    @Published private(set) var extrasEnglish = false
    @Published private(set) var demoSourceStatus = "Wird geprüft"
    private static let demoRevision = "b66186a7ff6cd24086ce1c185b95902f9324cc4a"
    private static let demoBlob = "c2936177ce384ab72e784e287440ebf60d9b6912"
    @Published var error: String?
    @Published private(set) var watchStatus = "Watch-Verbindung wird hergestellt"
    @Published private(set) var watchDiagnostic = "WCSession wird aktiviert"
    @Published private(set) var watchError: String?
    @Published private(set) var lastWatchSnapshotAt: Date?
    private var subscriptions = Set<AnyCancellable>()
    private weak var webView: WKWebView?
    private let transport = DemoConnectivity()
    private var commands: [WatchCommand] = []
    private var ready = false
    private var bootToken = UUID()
    private var commandInFlight = false
    private var inFlightID: String?
    private var loadingStarted = false
    private var scoreboardOpen = false
    private let processedKey = "tennilo-native-v02-processed"
    private var processed = Set<String>()
    private let rejectedSettingsKey = "tennilo-native-v0213-rejected-settings"
    private var rejectedSettings: [String: String] = [:]

    override init() {
        super.init()
        processed = Set(UserDefaults.standard.stringArray(forKey: processedKey) ?? [])
        rejectedSettings = UserDefaults.standard.dictionary(forKey: rejectedSettingsKey) as? [String: String] ?? [:]
        transport.onCommand = { [weak self] command in self?.receive(command) }
        transport.onSnapshotRequest = { [weak self] in self?.pushCurrentMatch() }
        transport.$status.sink { [weak self] status in
            self?.watchStatus = status
        }.store(in: &subscriptions)
        transport.$lastSnapshotAt.sink { [weak self] date in
            self?.lastWatchSnapshotAt = date
        }.store(in: &subscriptions)
        transport.$diagnostic.sink { [weak self] value in
            self?.watchDiagnostic = value
        }.store(in: &subscriptions)
        transport.$lastMessage.sink { [weak self] value in
            self?.watchError = value
        }.store(in: &subscriptions)
    }

    func attach(_ webView: WKWebView) {
        self.webView = webView
        transport.start()
        guard !loadingStarted else { return }
        loadingStarted = true
        Task { await prepareDemo() }
    }

    func retry() {
        loading = true
        error = nil
        Task { await prepareDemo() }
    }

    private var backupFile: URL {
        cachedFile.deletingLastPathComponent().appendingPathComponent("tennilo-native-match-backup.json")
    }

    private func saveNativeBackup(_ payload: Any) {
        guard JSONSerialization.isValidJSONObject(payload),
              let data = try? JSONSerialization.data(withJSONObject: payload) else { return }
        do { try data.write(to: backupFile, options: .atomic) }
        catch { watchError = "Lokale Match-Sicherung: " + error.localizedDescription }
    }

    private func finishBoot(_ token: UUID, attempt: Int = 0) {
        guard token == bootToken, let webView else { return }
        webView.evaluateJavaScript("window.TENNILO_NATIVE_READY && window.TENNILO_NATIVE_READY()") { [weak self] value, _ in
            Task { @MainActor [weak self] in
                guard let self, self.bootToken == token else { return }
                guard value as? Bool == true else {
                    if attempt < 40 {
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { [weak self] in self?.finishBoot(token, attempt: attempt + 1) }
                    } else {
                        self.loading = false
                        self.error = "Match-Archiv konnte nicht initialisiert werden. Bitte erneut versuchen."
                    }
                    return
                }
                let json = (try? Data(contentsOf: self.backupFile)).flatMap { String(data: $0, encoding: .utf8) } ?? "null"
                webView.evaluateJavaScript("window.TENNILO_NATIVE_RESTORE(\(json)); window.TENNILO_NATIVE_BOOT_READY=true; window.TENNILO_NATIVE_PUSH(); true") { [weak self] _, error in
                    Task { @MainActor [weak self] in
                        guard let self, self.bootToken == token else { return }
                        if let error {
                            self.loading = false; self.error = "Match-Wiederherstellung: " + error.localizedDescription; return
                        }
                        self.ready = true; self.loading = false
                        self.drainCommands()
                    }
                }
            }
        }
    }

    private var cachedFile: URL {
        let parent = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        try? FileManager.default.createDirectory(at: parent, withIntermediateDirectories: true)
        return parent.appendingPathComponent("tennilo-demo-phone-v02.html")
    }

    private static func validDemo(_ data: Data) -> Bool {
        var blob = Data("blob \(data.count)\0".utf8)
        blob.append(data)
        return Insecure.SHA1.hash(data: blob).map { String(format: "%02x", $0) }.joined() == demoBlob
    }

    private func prepareDemo() async {
        // TestFlight: only execute the reviewed HTML shipped inside this app.
        // Keep the existing file URL, WebKit store and native match backup.
        guard let source = Bundle.main.url(forResource: "index", withExtension: "html", subdirectory: "DemoResources"),
              let data = try? Data(contentsOf: source), Self.validDemo(data),
              let html = String(data: data, encoding: .utf8) else {
            demoSourceStatus = "Mitgelieferte Version fehlt oder ist ungültig"
            loading = false
            error = "Die mitgelieferte TENNILO-Version konnte nicht geprüft werden. Bitte aktualisiere die App. Matchdaten bleiben erhalten."
            return
        }
        do {
            let patched = try patch(html)
            try Data(patched.utf8).write(to: cachedFile, options: .atomic)
            demoSourceStatus = "Mitgeliefertes Original · " + String(Self.demoRevision.prefix(8))
            loadCachedDemo()
        } catch {
            loading = false
            self.error = "TENNILO Score konnte nicht vorbereitet werden: " + error.localizedDescription
        }
    }

    func forceWatchSync() {
        transport.forceRefresh()
        pushCurrentMatch()
    }

    // A locked/suspended iPhone may receive WatchConnectivity data without
    // a runnable WebView. Keep the ordered queue and resume on foreground.
    func applicationBecameActive() {
        drainCommands()
        pushCurrentMatch()
    }

    func pushCurrentMatch() {
        guard ready, let webView else { return }
        webView.evaluateJavaScript("window.TENNILO_NATIVE_PUSH && window.TENNILO_NATIVE_PUSH()", completionHandler: nil)
    }

    private func loadCachedDemo() {
        guard let webView else { error = "WebView noch nicht verfügbar"; loading = false; return }
        ready = false
        bootToken = UUID()
        loading = true
        error = nil
        webView.loadFileURL(cachedFile, allowingReadAccessTo: cachedFile.deletingLastPathComponent())
    }

    private func patch(_ html: String) throws -> String {
        let endMarker = "})();\n</script>"
        guard html.contains("</style>"), html.contains(endMarker) else {
            throw NSError(domain: "TENNILO", code: 2, userInfo: [NSLocalizedDescriptionKey: "Demo-Aufbau hat sich geändert; automatische App-Anpassung gestoppt."])
        }
        let styled = html.replacingOccurrences(of: "</style>", with: "\n/* TENNILO-DEMO-REVISION-\(Self.demoRevision) */\n\(Self.mobileCSS)\n</style>")
        return styled.replacingOccurrences(of: endMarker,
            with: "\n\(Self.bridgeJavaScript)\n\(Self.refreshBridgeJavaScript)\n\(Self.presentationBridgeJavaScript)\n\(Self.liveSettingsJavaScript)\n\(Self.betaJavaScript)\n\(Self.preMatchJavaScript)\n\(endMarker)")
    }

    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        // Do not accept queued Watch points before the offline archive has been restored.
        finishBoot(bootToken)
    }

    func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
        self.error = error.localizedDescription
        loading = false
    }

    func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
        self.error = error.localizedDescription
        loading = false
    }

    private func presenter(for webView: WKWebView) -> UIViewController? {
        guard var controller = webView.window?.rootViewController else { return nil }
        while let next = controller.presentedViewController, !next.isBeingDismissed { controller = next }
        return controller
    }

    // The demo uses confirm() for replacing and deleting matches. Without a UI delegate
    // WKWebView does not reliably present these prompts on iPhone.
    func webView(_ webView: WKWebView, runJavaScriptConfirmPanelWithMessage message: String,
                 initiatedByFrame frame: WKFrameInfo, completionHandler: @escaping (Bool) -> Void) {
        guard frame.isMainFrame, let presenter = presenter(for: webView), !(presenter is UIAlertController) else { completionHandler(false); return }
        let alert = UIAlertController(title: "TENNILO Score", message: message, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: NSLocalizedString("Abbrechen", comment: "Cancel"), style: .cancel) { _ in completionHandler(false) })
        alert.addAction(UIAlertAction(title: "OK", style: .default) { _ in completionHandler(true) })
        presenter.present(alert, animated: true)
    }

    func webView(_ webView: WKWebView, runJavaScriptAlertPanelWithMessage message: String,
                 initiatedByFrame frame: WKFrameInfo, completionHandler: @escaping () -> Void) {
        guard frame.isMainFrame, let presenter = presenter(for: webView), !(presenter is UIAlertController) else { completionHandler(); return }
        let alert = UIAlertController(title: "TENNILO Score", message: message, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "OK", style: .default) { _ in completionHandler() })
        presenter.present(alert, animated: true)
    }

    // Keep external legal links out of the trusted local scoring WebView.
    func webView(_ webView: WKWebView, decidePolicyFor navigationAction: WKNavigationAction,
                 decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
        guard let url = navigationAction.request.url else { decisionHandler(.cancel); return }
        if url.isFileURL, url.resolvingSymlinksInPath().standardizedFileURL.path == cachedFile.resolvingSymlinksInPath().standardizedFileURL.path {
            decisionHandler(.allow); return
        }
        if navigationAction.navigationType == .linkActivated, ["https", "http", "tel", "mailto"].contains(url.scheme?.lowercased() ?? "") {
            UIApplication.shared.open(url)
        }
        decisionHandler(.cancel)
    }

    func webView(_ webView: WKWebView, createWebViewWith configuration: WKWebViewConfiguration,
                 for navigationAction: WKNavigationAction, windowFeatures: WKWindowFeatures) -> WKWebView? {
        if navigationAction.targetFrame == nil, navigationAction.navigationType == .linkActivated,
           let url = navigationAction.request.url, ["https", "http", "tel", "mailto"].contains(url.scheme?.lowercased() ?? "") {
            UIApplication.shared.open(url)
        }
        return nil
    }

    private func shareArchive(_ record: [String: Any]) {
        guard let webView, let presenter = presenter(for: webView), !(presenter is UIAlertController),
              let rawID = record["id"] as? String,
              record["format"] as? String == "TENNILO-Score-Match-v1",
              JSONSerialization.isValidJSONObject(record),
              let bytes = try? JSONSerialization.data(withJSONObject: record, options: [.prettyPrinted, .sortedKeys]) else { return }
        let safeID = String(rawID.filter { $0.isASCII && ($0.isLetter || $0.isNumber || $0 == "-") }.prefix(100))
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
        let file = folder.appendingPathComponent("tennilo-score-" + (safeID.isEmpty ? "match" : safeID) + ".json")
        do {
            try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
            try bytes.write(to: file, options: .atomic)
            let share = UIActivityViewController(activityItems: [file], applicationActivities: nil)
            share.popoverPresentationController?.sourceView = webView
            share.popoverPresentationController?.sourceRect = CGRect(x: webView.bounds.midX, y: webView.bounds.midY, width: 1, height: 1)
            share.completionWithItemsHandler = { _, _, _, _ in try? FileManager.default.removeItem(at: folder) }
            presenter.present(share, animated: true)
        } catch { try? FileManager.default.removeItem(at: folder) }
    }

    private func removeBackupIfMatching(_ matchID: String) {
        guard let bytes = try? Data(contentsOf: backupFile),
              let record = (try? JSONSerialization.jsonObject(with: bytes)) as? [String: Any],
              record["id"] as? String == matchID else { return }
        try? FileManager.default.removeItem(at: backupFile)
    }

    func userContentController(_ userContentController: WKUserContentController, didReceive message: WKScriptMessage) {
        guard message.frameInfo.isMainFrame, message.name == "tenniloScore", let body = message.body as? [String: Any],
              let type = body["type"] as? String else { return }
        if type == "timerWarning" {
            UINotificationFeedbackGenerator().notificationOccurred(.warning)
            return
        }
        if type == "exportArchive", let record = body["record"] as? [String: Any] {
            shareArchive(record); return
        }
        if type == "archiveDeleted", let id = body["matchID"] as? String {
            removeBackupIfMatching(id); return
        }
        if type == "scoreboardVisibility", let visible = body["visible"] as? Bool {
            guard scoreboardOpen != visible else { return }
            scoreboardOpen = visible
            webView?.window?.windowScene?.requestGeometryUpdate(.iOS(interfaceOrientations: visible ? .landscape : .portrait)) { error in
                print("TENNILO Scoreboard orientation: \(error.localizedDescription)")
            }
            return
        }
        if type == "openExtras", let raw = body["page"] as? String, let page = ScoreExtrasSheet(rawValue: raw) {
            extrasEnglish = body["english"] as? Bool ?? false
            extrasSheet = page
            return
        }
        if type == "watchDiagnostics" {
            showWatchStatus = true
            return
        }
        if type == "menuVisibility", let visible = body["visible"] as? Bool {
            demoMenuOpen = visible
            return
        }
        if type == "snapshot", let payload = body["snapshot"],
           JSONSerialization.isValidJSONObject(payload),
           let data = try? JSONSerialization.data(withJSONObject: payload),
           let snapshot = try? JSONDecoder().decode(DemoSnapshot.self, from: data) {
            transport.publish(snapshot)
            // Den vorhandenen Notfallstand nicht beim ersten leeren Demo-Start überschreiben.
            if !snapshot.state.awaitingServe, let backup = body["record"] {
                saveNativeBackup(backup)
            }
        }
    }

    private func receive(_ command: WatchCommand) {
        if ready, transport.snapshot != nil, processed.contains(command.id) { transport.acknowledge(command.id); return }
        if let reason = rejectedSettings[command.id] { transport.reject(command, reason: reason); return }
        if inFlightID == command.id { return }
        if !commands.contains(where: { $0.id == command.id }) { commands.append(command) }
        drainCommands()
    }

    private func drainCommands() {
        guard ready, UIApplication.shared.applicationState == .active,
              !commandInFlight, let webView, !commands.isEmpty else { return }
        let command = commands.removeFirst()
        if processed.contains(command.id), transport.snapshot != nil {
            transport.acknowledge(command.id)
            drainCommands()
            return
        }
        if let reason = rejectedSettings[command.id] {
            transport.reject(command, reason: reason); drainCommands(); return
        }
        guard let data = try? JSONEncoder().encode(command),
              let json = String(data: data, encoding: .utf8) else { return }
        let js = "window.TENNILO_NATIVE_REPLAY(\(json))"
        commandInFlight = true
        inFlightID = command.id
        webView.evaluateJavaScript(js) { [weak self] result, error in
            Task { @MainActor [weak self] in
                guard let self else { return }
                self.commandInFlight = false
                self.inFlightID = nil
                let response = (result as? String).flatMap { $0.data(using: .utf8) }.flatMap { try? JSONSerialization.jsonObject(with: $0) as? [String: Any] }
                let outcome = response?["result"] as? String
                let confirmed = response?["snapshot"].flatMap { try? JSONSerialization.data(withJSONObject: $0) }.flatMap { try? JSONDecoder().decode(DemoSnapshot.self, from: $0) }
                if error == nil, outcome == "applied", let confirmed {
                    if let record = response?["record"] { self.saveNativeBackup(record) }
                    self.transport.publish(confirmed)
                    self.processed.insert(command.id)
                    UserDefaults.standard.set(Array(self.processed), forKey: self.processedKey)
                    self.transport.acknowledge(command.id)
                } else if error == nil, let result = outcome,
                          (["wrongMatch", "blocked", "unsupported"].contains(result) || result.hasPrefix("blocked:")) {
                    let reason = result.hasPrefix("blocked:") ? String(result.dropFirst(8)) : "Aktion nicht übernommen. Bitte aktuellen Spielstand prüfen."
                    if command.operation.hasPrefix("settings:") || command.operation.hasPrefix("newMatch:") {
                        self.rejectedSettings[command.id] = reason
                        UserDefaults.standard.set(self.rejectedSettings, forKey: self.rejectedSettingsKey)
                    }
                    self.transport.reject(command, reason: reason)
                } else {
                    // An ambiguous JavaScript result must not blindly replay a point.
                    let reason = "Aktion nicht eindeutig bestätigt. Bitte Spielstand prüfen und gegebenenfalls korrigieren."
                    self.rejectedSettings[command.id] = reason
                    UserDefaults.standard.set(self.rejectedSettings, forKey: self.rejectedSettingsKey)
                    self.transport.reject(command, reason: reason)
                }
                // Beim Abarbeiten stets seriell bleiben.
                if self.ready && !self.commands.isEmpty { self.drainCommands() }
            }
        }
    }

    // Native UI only: version follows the actual installed build, not the web demo.
    static var menuPolishScript: String {
        let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "1.0"
        let encoded = (try? JSONEncoder().encode(version)).flatMap { String(data: $0, encoding: .utf8) } ?? "\"1.0\""
        return "const tenniloAppVersion = " + encoded + ";\n" + menuPolishJavaScript
    }

    private static let menuPolishJavaScript = #"""
(function(){
 const phone=document.getElementById('phone');
 const menu=document.getElementById('phoneMenu');
 if(!phone||!menu)return;
 // The web demo has no device synchronization; the native app uses WatchConnectivity.
 const historyNote=document.querySelector('#phoneHistoryPane > .note');
 if(historyNote){
  function updateHistoryNote(){
   const value=document.documentElement.lang==='en'
    ?'Points are stored locally and synchronized between the paired iPhone and Apple Watch when connected.'
    :'Die Punkte werden lokal gespeichert und bei bestehender Verbindung zwischen dem gekoppelten iPhone und der Apple Watch synchronisiert.';
   if(historyNote.textContent!==value)historyNote.textContent=value;
  }
  const historyNoteObserver=new MutationObserver(updateHistoryNote);
  historyNoteObserver.observe(document.documentElement,{attributes:true,attributeFilter:['lang']});
  historyNoteObserver.observe(historyNote,{subtree:true,childList:true,characterData:true});
  updateHistoryNote();
 }
 const gear=document.getElementById('phoneMenuGear');
 if(gear)gear.innerHTML='<svg xmlns="http://www.w3.org/2000/svg" width="22" height="22" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true" focusable="false"><path d="M12.22 2h-.44a2 2 0 0 0-2 2v.18a2 2 0 0 1-1 1.73l-.43.25a2 2 0 0 1-2 0l-.15-.08a2 2 0 0 0-2.73.73l-.22.38a2 2 0 0 0 .73 2.73l.15.09a2 2 0 0 1 1 1.73v.5a2 2 0 0 1-1 1.74l-.15.09a2 2 0 0 0-.73 2.73l.22.38a2 2 0 0 0 2.73.73l.15-.08a2 2 0 0 1 2 0l.43.25a2 2 0 0 1 1 1.73V20a2 2 0 0 0 2 2h.44a2 2 0 0 0 2-2v-.18a2 2 0 0 1 1-1.73l.43-.25a2 2 0 0 1 2 0l.15.08a2 2 0 0 0 2.73-.73l.22-.38a2 2 0 0 0-.73-2.73l-.15-.09a2 2 0 0 1-1-1.74v-.5a2 2 0 0 1 1-1.73l.15-.09a2 2 0 0 0 .73-2.73l-.22-.38a2 2 0 0 0-2.73-.73l-.15.08a2 2 0 0 1-2 0l-.43-.25a2 2 0 0 1-1-1.73V4a2 2 0 0 0-2-2z"/><circle cx="12" cy="12" r="3"/></svg>';
 const style=document.createElement('style');
 style.textContent=`#phoneSplash,#watchSplash{display:none!important}
 #phone .phone-gear{display:inline-flex!important;align-items:center;justify-content:center;color:#bde8ff!important;font-size:0!important}
 #phone .phone-gear svg{display:block;width:22px;height:22px;flex-shrink:0;pointer-events:none}
 #phone #phoneMenu{padding-top:max(76px,calc(env(safe-area-inset-top) + 22px))!important;padding-right:24px!important;padding-left:24px!important;padding-bottom:max(24px,env(safe-area-inset-bottom))!important}
 #phone #phoneMenu .phone-menu-head{grid-template-columns:44px minmax(0,1fr) 44px!important;align-items:center!important}
 #phone #phoneMenuClose,#phone #phoneMenuBack{width:44px!important;height:44px!important;touch-action:manipulation}
 #phone #phoneMenu .wm-about .wm-lang::after{content:" · v${tenniloAppVersion}";font-size:.76em;opacity:.72;font-weight:650;white-space:nowrap}
 #tenniloPhonePoints{display:flex;gap:8px;margin:6px 0 10px;min-height:110px}
 #phone #phoneUndo{width:100%;margin:0 0 14px;min-height:44px;touch-action:manipulation}
 #phone #phoneUndo[hidden]{display:none!important}
 #tenniloPhonePoints[hidden]{display:none!important}
 #tenniloPhonePoints .point{flex:1;min-width:0;width:50%;padding:8px 4px;min-height:104px;touch-action:manipulation;transition:none!important;transform:none!important}
 #tenniloPhonePoints .name{font-size:14px;max-width:100%;white-space:normal;overflow-wrap:anywhere;line-height:1.2}
 #tenniloPhonePoints .score{font-size:42px;font-weight:900;line-height:1.1;font-variant-numeric:tabular-nums}
 #tenniloPhonePoints .point:disabled{opacity:.55}
 #tenniloPhonePoints .point-person{display:grid;grid-template-columns:20px minmax(0,1fr) 20px;align-items:center;width:100%}
 #tenniloPhonePoints .point-person-icon{text-align:center}
 #tenniloPhonePoints .point .serve{display:none!important}`;
 document.head.appendChild(style);
 let last;
 function visibility(){
  const visible=!menu.classList.contains('hidden');
  if(visible===last)return;
  last=visible;
  try{window.webkit.messageHandlers.tenniloScore.postMessage({type:'menuVisibility',visible:visible})}catch(e){}
 }
 function diagnostics(){
  const translations=[
   ['Die Web-Demo speichert','Matchdaten werden lokal gespeichert und zwischen gekoppeltem iPhone und Watch übertragen.','Match data is stored locally and exchanged between the paired iPhone and Watch.'],
   ['Dies ist ein interaktiver Web-Prototyp','Punktstände und Regeln bitte unabhängig prüfen. Nicht als alleinige Anzeige bei offiziellen Matches nutzen.','Verify scores and rules independently. Do not use as the sole record for official matches.'],
   ['Beim Neuladen können','Das Match-Archiv wird lokal gespeichert. Die Verbindung zu echten Geräten wird über WatchConnectivity hergestellt.','The match archive is stored locally. Physical devices connect via WatchConnectivity.'],
   ['Simulation im Browser','TENNILO Score für iPhone und Apple Watch.','TENNILO Score for iPhone and Apple Watch.']
  ];
  menu.querySelectorAll('.wm-lang[data-de]').forEach(el=>{
   const row=translations.find(t=>el.dataset.de.startsWith(t[0]));if(!row)return;
   const value=document.documentElement.lang==='en'?row[2]:row[1];if(el.textContent!==value)el.textContent=value;
  });
  const about=menu.querySelector('.wm-about');
  if(!about)return;
  const en=document.documentElement.lang==='en';
  const actions=[
   ['tenniloQuickGuide',en?'Quick guide ›':'Kurzanleitung ›','guide'],
   ['tenniloReleaseLog',en?'Version history ›':'Versionslogbuch ›','log'],
   ['tenniloWatchDiagnostics',en?'Watch connection ›':'Watch-Verbindung ›',null]
  ];
  let anchor=about;
  for(const [id,title,page] of actions){
   let b=menu.querySelector('#'+id);
   if(!b){
    b=document.createElement('button');b.type='button';b.id=id;b.className='watch-menu-action';
    b.addEventListener('click',()=>{try{
     window.webkit.messageHandlers.tenniloScore.postMessage(page
      ?{type:'openExtras',page:page,english:document.documentElement.lang==='en'}
      :{type:'watchDiagnostics'})
    }catch(e){}});
    anchor.insertAdjacentElement('afterend',b);
   }
   if(b.textContent!==title)b.textContent=title;
   anchor=b;
  }
 }
 new MutationObserver(()=>{visibility();diagnostics()}).observe(menu,{subtree:true,childList:true,attributes:true,attributeFilter:['class']});
 new MutationObserver(diagnostics).observe(document.documentElement,{attributes:true,attributeFilter:['lang']});
 visibility();diagnostics();
 let lastBoard=false;
 function boardVisibility(){
  const visible=phone.classList.contains('is-scoreboard');if(visible===lastBoard)return;lastBoard=visible;
  try{window.webkit.messageHandlers.tenniloScore.postMessage({type:'scoreboardVisibility',visible})}catch(e){}
 }
 new MutationObserver(boardVisibility).observe(phone,{attributes:true,attributeFilter:['class']});
 const match=document.getElementById('view-match');
 const summary=match?.querySelector('.summary');
 const original=['A','B'].map(c=>document.getElementById('point'+c));
 if(!match||!summary||original.some(b=>!b))return;
 const box=document.createElement('div');box.id='tenniloPhonePoints';
 box.setAttribute('role','group');
 const buttons=original.map((source,i)=>{
  const b=document.createElement('button');b.type='button';b.className='point'+(i===0?' self':'');
  b.addEventListener('click',()=>{if(!b.disabled&&!box.hidden)source.click()});box.appendChild(b);return b;
 });
 summary.insertAdjacentElement('afterend',box);
 const undo=document.getElementById('phoneUndo');
 const obsoleteNote=undo?.nextElementSibling;
 if(obsoleteNote?.classList.contains('note'))obsoleteNote.style.display='none';
 if(undo)box.insertAdjacentElement('afterend',undo);
 function mirror(){
  const visible=id=>{const el=document.getElementById(id);return el&&!el.classList.contains('hidden')};
  const blocked=['watchFirstServe','watchSetup','watchConfiguration','watchRestOverlay','watchDecisionOverlay','watchFinishOverlay'].some(visible);
  const en=document.documentElement.lang==='en';
  box.setAttribute('aria-label',en?'Award points':'Punkte vergeben');
  box.hidden=visible('watchFirstServe')||visible('watchSetup')||visible('watchFinishOverlay')||document.getElementById('tenniloWarmPanel046')?.hidden===false;
  if(undo)undo.hidden=box.hidden;
  original.forEach((source,i)=>{
   const b=buttons[i];
   const markup=source.innerHTML.replace(/\s+id="[^"]*"/g,'').replaceAll('🏸',`<svg xmlns="http://www.w3.org/2000/svg" width="20" height="20" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.5" stroke-linecap="round" stroke-linejoin="round" role="img" aria-label="Return" style="display:inline-block;vertical-align:middle;color:#bce7ff"><g transform="rotate(40 12 12)"><ellipse cx="12" cy="8" rx="6" ry="7"/><path d="M8 3v10M12 1v14M16 3v10M6.5 5h11M6 8h12M6.5 11h11M10 15l1 3h2l1-3M11 18v5h2v-5"/></g></svg>`);
   if(b.innerHTML!==markup)b.innerHTML=markup;
   b.disabled=blocked||source.disabled;
   const name=source.querySelector('.name')?.textContent?.trim()||String(i+1);
   const score=source.querySelector('.score')?.textContent?.trim()||'';
   b.setAttribute('aria-label',(en?'Point for ':'Punkt für ')+name+(score?', '+score:''));
  });

 }
 const watch=document.getElementById('watchHousing');
 if(watch)new MutationObserver(mirror).observe(watch,{subtree:true,attributes:true,attributeFilter:['class','disabled'],childList:true,characterData:true});
 const warmup=document.getElementById('tenniloWarmPanel046');
 if(warmup)new MutationObserver(mirror).observe(warmup,{attributes:true,attributeFilter:['hidden']});
 new MutationObserver(mirror).observe(document.documentElement,{attributes:true,attributeFilter:['lang']});
 mirror();
})();
"""#

    // Nur Layout, Zähllogik und Archiv bleiben exakt aus dem Original-HTML.
    private static let mobileCSS = #"""
/* TENNILO Score native iPhone layout; affects only the embedded copy. */
html,body{margin:0!important;width:100%!important;min-height:100%!important;overflow-x:hidden!important}
body{background:#080e1b!important}
.shell{max-width:none!important;width:100%!important;margin:0!important;padding:0!important}
.shell>.top{display:none!important}
.layout{display:block!important;width:100%!important;margin:0!important;padding:0!important;max-width:none!important}
.layout>section.panel:first-child{display:none!important}
.layout>section.panel:nth-child(2){display:block!important;width:100%!important;max-width:none!important;margin:0!important;padding:0!important;border:0!important;border-radius:0!important;background:transparent!important;box-shadow:none!important}
.layout>section.panel:nth-child(2)>h2,.layout>section.panel:nth-child(2)>.eyebrow{display:none!important}
#phone{display:block!important;position:relative!important;width:100%!important;max-width:none!important;min-width:0!important;height:100dvh!important;min-height:100dvh!important;max-height:none!important;margin:0!important;border:0!important;border-radius:0!important;box-shadow:none!important;overflow-y:auto!important;scrollbar-width:none}
#phone:not(.is-scoreboard){padding-top:env(safe-area-inset-top)!important;padding-bottom:env(safe-area-inset-bottom)!important}
#phone.is-scoreboard{width:100%!important;max-width:100%!important;min-height:100dvh!important;transform:none!important;aspect-ratio:auto!important;box-shadow:none!important}
#phone .phone-scoreboard-screen{width:100%!important}
body .demo-disclaimer,body .prototype-disclaimer,.shell>footer,.shell>.instruction,.shell>.footer{display:none!important}
#phone.is-scoreboard .phone-scoreboard-screen{padding-left:max(12px,env(safe-area-inset-left));padding-right:max(12px,env(safe-area-inset-right))}
#tenniloNativeSetup{position:fixed!important;inset:0!important;z-index:98!important;width:100%!important;height:100%!important;border-radius:0!important;background:#0b1220;overflow:hidden}
#tenniloNativeSetup > :first-child{border-radius:0!important;padding:max(32px,env(safe-area-inset-top)) 24px max(24px,env(safe-area-inset-bottom))!important}
#tenniloNativeSetup .watch-first-title,#tenniloNativeSetup .watch-setup-title{font-size:22px}
#tenniloNativeSetup .watch-first-description,#tenniloNativeSetup .watch-setup-perspective{font-size:13px}
#tenniloNativeSetup .watch-first-choice{min-height:52px;font-size:16px}
#tenniloNativeSetup .watch-setup-choices{flex:0 0 120px}
#tenniloNativeSetup .watch-choice{font-size:16px}
#tenniloNativeSetup .watch-setup-back{min-height:44px;font-size:14px}
#tenniloNativeSetup .native-return-settings{min-height:44px;color:#b5c5d8;background:none;border:0}
#tenniloLiveActions{display:flex;flex-direction:column;gap:8px;margin:12px 0}
#tenniloLiveActions .btn{width:100%;min-height:44px}
#tenniloLiveActions .note{margin:0}
#tenniloLiveMessage{color:#d6ff95;font-size:12px;line-height:1.4}
#tenniloLiveMessage.is-error{color:#ffb3aa}
#view-settings.native-live-edit #apply,#view-settings.native-live-edit #apply + .note{display:none!important}
#view-settings.native-live-edit [data-phone-gender]{pointer-events:none;opacity:.55}
#view-settings.native-live-edit #mode{opacity:.55}
#tenniloLiveActions [hidden]{display:none!important}

"""#

    // Fuer neu gepatchte und bereits gecachte HTML-Fassungen derselbe Refresh-Einstieg.
    private static let refreshBridgeJavaScript = #"""
/* TENNILO-NATIVE-SYNC-022: watchOS kann einen fehlenden Snapshot anfordern. */
window.TENNILO_NATIVE_PUSH = function(){
 try { tenniloLastNativeFingerprint = ''; tenniloPublishNative(); }
 catch(e){ console.warn('Native refresh:',e); }
};
"""#

    // In der geschlossenen Original-IIFE: dieselbe Match-Engine wie die Demo.
    private static let bridgeJavaScript = #"""
/* TENNILO native iOS <-> watchOS bridge; added only to the local app copy. */
/* TENNILO-NATIVE-PARITY-0211 */
/* TENNILO-NATIVE-OFFLINE-032 */
let tenniloLastNativeFingerprint='';
let tenniloPreparedMatch=null,tenniloBeforeApply=null;
let tenniloWarmupDeadline=null,tenniloFirstChoice=null,tenniloCoinNote='';
document.getElementById('apply').addEventListener('click',()=>{tenniloBeforeApply=currentMatchId},true);
document.getElementById('apply').addEventListener('click',()=>{
 if(tenniloBeforeApply!==currentMatchId)tenniloPreparedMatch=currentMatchId;
 tenniloPublishNative();
});
function tenniloPublishNative(){
 try{
  tenniloEnsureMobileSetup();
  if(window.TENNILO_NATIVE_BOOT_READY!==true)return;
  if(!state||!config||!window.webkit||!window.webkit.messageHandlers||!window.webkit.messageHandlers.tenniloScore)return;
  const fingerprint=JSON.stringify({id:currentMatchId,config,state,language:demoLang,prepared:tenniloPreparedMatch,warmup:tenniloWarmupDeadline,setupStage:state.setupPending?document.getElementById("setupStep")?.textContent:""});
  if(fingerprint===tenniloLastNativeFingerprint)return;
  tenniloLastNativeFingerprint=fingerprint;
  window.webkit.messageHandlers.tenniloScore.postMessage({type:'snapshot',snapshot:tenniloCurrentNativeSnapshot(),record:archiveSnapshot()});
 }catch(e){console.warn('Native snapshot:',e)}
}
function tenniloNativeState(v, stage, chosen){
 return {sets:v.sets,completed:v.completed,games:v.games,points:v.points,server:v.server,awaitingServe:!!v.awaitingServe,tb:!!v.tb,mtb:!!v.mtb,finished:!!v.finished,winner:v.winner,pointCount:v.pointCount,setupPending:!!v.setupPending,finishReason:v.finishReason,tbFirstServer:v.tbFirstServer,tbStart:v.tbStart,setupCount:v.setupCount,serveOrder:v.serveOrder,receiveDeuce:v.receiveDeuce,completedTB:(v.completedTB||[]).map(x=>x==null?null:String(x)),deuceCount:v.deuceCount,setBallCount:v.setBallCount,matchBallCount:v.matchBallCount,setupStage:stage,chosenServer:chosen,sideChange:!!v.sideChange};
}
function tenniloOfflineUndoStates(){
 const result=[];
 for(let i=undo.length-1;i>=Math.max(0,undo.length-80);i--){
  const u=undo[i];
  if(u.nativeConfig&&JSON.stringify(u.nativeConfig)!==JSON.stringify(config))break;
  result.unshift(tenniloNativeState(u.state,'server',null));
 }
 return result;
}
function tenniloCurrentNativeSnapshot(){
 return {matchID:currentMatchId,config:{mode:config.mode,mixed:!!config.mixed,...(config.mixed?{men:config.men}:{}),names:config.names,partners:config.partners,sets:config.sets,games:config.games,deuce:config.deuce,tb:config.tb,finalset:config.finalset,tbEnds:config.tbEnds||'6',...(config.format==='nk4'?{format:'nk4'}:{})},state:tenniloNativeState(state,setupStage,chosenServer),presentation:tenniloDemoPresentation(),sentAt:Date.now()/1000,undoStates:tenniloOfflineUndoStates()};
}
// Check the score before replay, never silently merge independent point streams.
window.TENNILO_NATIVE_REPLAY=function(command){
 const op=command.operation, e=command.expected;
 if(e){
  if(command.matchID!==currentMatchId)return JSON.stringify({result:'wrongMatch'});
  if(command.expectedConfig){const c=command.expectedConfig;const actual={...config,tbEnds:config.tbEnds||'6'};if((c.format||null)!==(actual.format||null)||Object.keys(c).some(k=>JSON.stringify(c[k])!==JSON.stringify(actual[k])))return JSON.stringify({result:'blocked:Matchregeln wurden am iPhone geändert.'});}
  const fields=['sets','completed','games','points','server','awaitingServe','tb','mtb','finished','pointCount','setupPending'];
  if(fields.some(k=>JSON.stringify(e[k])!==JSON.stringify(state[k])))return JSON.stringify({result:'blocked:Spielstand-Konflikt. Bitte beide Geräte prüfen.'});
  if(state.setupPending&&e.setupStage&&e.setupStage!==setupStage)return JSON.stringify({result:'blocked:Aufstellungs-Konflikt.'});
  // Historical actions have already been played on the watch. Replaying a
  // sequence at once must not be blocked by a newly generated break overlay.
  if(op==='pointA'||op==='pointB'){state.rest=null;state.decisionBanner=null;clearTimeout(restBannerTimer);clearTimeout(decisionBannerTimer);}
  if(op==='dismissRest'||op==='dismissDecision'){
   if(op==='dismissRest'){if(state.rest?.limit===120)state.rest=null;else if(state.rest)state.rest.largeUntil=Date.now()-1;clearTimeout(restBannerTimer)}else{if(state.decisionBanner)state.decisionBanner.largeUntil=Date.now()-1;clearTimeout(decisionBannerTimer)}
   render();tenniloPublishNative();return JSON.stringify({result:'applied',snapshot:tenniloCurrentNativeSnapshot(),record:archiveSnapshot()});
  }
 }
 const result=window.TENNILO_NATIVE_ACTION(command);
 return JSON.stringify({result,snapshot:result==='applied'?tenniloCurrentNativeSnapshot():null,record:result==='applied'?archiveSnapshot():null});
}
function tenniloEnsureMobileSetup(){
 const phone=document.getElementById('phone');
 if(!phone||!state)return;
 let pane=document.getElementById('tenniloNativeSetup');
 if(tenniloWarmupDeadline!==null){pane?.remove();return;}
 const view=document.getElementById('view-match');
 const visible=id=>{const el=document.getElementById(id);return el&&!el.classList.contains('hidden')};
 const sourceId=!view.classList.contains('hidden')&&!visible('phoneMenu')&&!phone.classList.contains('is-scoreboard')?
  (state.rest?.limit===120?['watchRestOverlay','watchFirstServe','watchSetup','watchFinishOverlay','watchDecisionOverlay']:['watchFirstServe','watchSetup','watchFinishOverlay','watchDecisionOverlay','watchRestOverlay']).find(id=>visible(id)&&
   (id!=='watchFirstServe'||tenniloPreparedMatch===currentMatchId||!state.awaitingServe)):null;
 if(!sourceId){if(pane)pane.remove();return;}
 const source=document.getElementById(sourceId);
 const key=sourceId+'|'+source.innerHTML;
 if(!pane){pane=document.createElement('div');pane.id='tenniloNativeSetup';pane.className='watch';phone.appendChild(pane)}
 if(pane.dataset.key===key)return;
 pane.dataset.key=key;
 const clone=source.cloneNode(true);clone.removeAttribute('id');
 clone.querySelectorAll('[id]').forEach(el=>{el.dataset.sourceId=el.id;el.removeAttribute('id')});
 clone.classList.remove('hidden');
 clone.addEventListener('click',e=>{
  const button=e.target.closest('button[data-source-id]');
  if(button){document.getElementById(button.dataset.sourceId)?.click();}
  else if(['watchRestOverlay','watchDecisionOverlay','watchFinishOverlay'].includes(sourceId)){source.click()}
  else{return}
  pane.dataset.key='';tenniloPublishNative();
 });
 if(sourceId==='watchFirstServe'){
  const back=document.createElement('button');back.type='button';back.className='native-return-settings';
  back.textContent=demoLang==='en'?'← Settings':'← Einstellungen';
  back.addEventListener('click',()=>{switchTab('settings');tenniloEnsureMobileSetup()});clone.appendChild(back);
 }
 pane.replaceChildren(clone);
}

window.TENNILO_NATIVE_RESTORE=function(record){
 try{
  if(!record||!record.state||!record.config||!record.id)return false;
  if(!archiveReady&&!archiveUnavailable)return false;
  if(archiveReady&&archiveRecords.length>0){
   // Only recover a newer snapshot of the same selected match, never a different match.
   const current=archiveRecords.find(r=>r.id===currentMatchId);
   if(!current||record.id!==currentMatchId||!Number.isFinite(record.updatedAt)||record.updatedAt<=current.updatedAt)return false;
  }else if(state.pointCount>0||!state.awaitingServe||tenniloPreparedMatch===currentMatchId)return false;
  restoreArchiveRecord(record);
  persistCurrentMatch();
  if(record.state.awaitingServe)tenniloPreparedMatch=currentMatchId;
  tenniloLastNativeFingerprint='';
  tenniloPublishNative();
  return true;
 }catch(e){console.warn('Native recovery failed:',e);return false;}
};
window.TENNILO_NATIVE_ACTION=function(command){
 try{
  if(!command||!['pointA','pointB','undo'].includes(command.operation))return 'unsupported';
  if(command.matchID!==currentMatchId)return 'wrongMatch';
  if(command.operation!=='undo'&&(state.awaitingServe||state.setupPending||state.finished||watchConfigOpen))return 'blocked';
  if(command.operation==='undo'&&!undo.length)return 'blocked';
  const oldPoints=state.pointCount,oldEvents=events.length;
  if(command.operation==='pointA')point(0);
  else if(command.operation==='pointB')point(1);
  else undoAction();
  tenniloPublishNative();
  return state.pointCount!==oldPoints||events.length!==oldEvents?'applied':'blocked';
 }catch(e){console.error('Native command:',e);return 'blocked'}
};
setInterval(tenniloPublishNative,500);
setTimeout(tenniloPublishNative,500);
"""#
    private static let presentationBridgeJavaScript = #"""
/* TENNILO-NATIVE-PRESENTATION-026: mirror the real demo display, including TB labels. */
function tenniloDemoPresentation(){
 const el=id=>document.getElementById(id), txt=id=>el(id)?.textContent?.trim()||'',
 visible=id=>!!el(id)&&!el(id).classList.contains('hidden');
 const table=el('setline');
 const values=Array.from(table?.querySelectorAll('.watch-set-value')||[]);
 const columns=Array.from(table?.querySelectorAll('.watch-set-col')||[]).map(x=>x.textContent.trim());
 const n=columns.length;
 const style=x=>['win','loss','current','empty'].find(y=>x.classList.contains('watch-set-'+y))||'';
 return {phase:txt('matchphase'),phaseStyle:el('matchphase')?.className||'',
  names:['nameA','nameB'].map(txt),scores:['scoreA','scoreB'].map(txt),
  leftIcons:['iconLeftA','iconLeftB'].map(txt),rightIcons:['iconRightA','iconRightB'].map(txt),
  columns,rows:[values.slice(0,n).map(x=>x.textContent.trim()),values.slice(n,2*n).map(x=>x.textContent.trim())],
  cellStyles:[values.slice(0,n).map(style),values.slice(n,2*n).map(style)],
  setMain:[values.slice(0,n),values.slice(n,2*n)].map(row=>row.map(x=>x.querySelector?.('.set-score-main')?.textContent?.trim()||x.textContent.trim())),
  setTieBreak:[values.slice(0,n),values.slice(n,2*n)].map(row=>row.map(x=>x.querySelector?.('sup')?.textContent?.trim()||'')),
  matchPrepared:!state.awaitingServe||tenniloPreparedMatch===currentMatchId,
  liveSettingsToken:typeof tenniloLiveToken==='function'?tenniloLiveToken():null,
  setupBackVisible:!!state.setupPending&&setupStage!=='server',
  setupPerspective:el('watchSetup')?.querySelector?.('.watch-setup-perspective')?.textContent?.trim()||'',
  setupNames:['setupChoice0','setupChoice1'].map(id=>el(id)?.querySelector?.('span')?.textContent?.trim()||txt(id)),
  setupLabels:['setupChoice0','setupChoice1'].map(id=>el(id)?.querySelector?.('small')?.textContent?.trim()||''),
  firstServeTitle:txt('firstServeTitle'),firstServeDescription:txt('firstServeDescription'),
  firstServeNames:['firstServeA','firstServeB'].map(id=>el(id)?.querySelector?.('.first-team-players')?.textContent?.trim()||txt(id)),
  firstServeLabels:['firstServeA','firstServeB'].map(id=>el(id)?.querySelector?.('.first-team-label')?.textContent?.trim()||''),
  finishDismissed:!!state.finishDismissed,
  clock:txt('clock'),sideHint:txt('sideHint'),
  warmupDeadline:tenniloWarmupDeadline===null?null:tenniloWarmupDeadline/1000,
  restTitle:state.rest?txt('watchRestOverlayTitle'):null,
  restLimit:state.rest?.limit||null,restTime:state.rest?.showTimer?txt('watchRestOverlayTime'):null,restStartedAt:state.rest?.start?state.rest.start/1000:null,restUntil:state.rest?.largeUntil?state.rest.largeUntil/1000:null,
  decisionMessage:state.decisionBanner?.message||null,decisionUntil:state.decisionBanner?.largeUntil?state.decisionBanner.largeUntil/1000:null,
  finishWinner:state.finished?txt('watchFinishWinner'):null,finishResult:state.finished?txt('watchFinishResult'):null,
  finishDuration:state.finished?txt('watchFinishDuration'):null,finishReason:state.finished?txt('watchFinishReason'):null,
  setupTitle:state.setupPending?txt('setupWatchTitle'):null,setupStep:state.setupPending?txt('setupStep'):null,
  setupChoices:state.setupPending?['setupChoice0','setupChoice1'].map(txt):null,
  firstServeChoices:state.awaitingServe?['firstServeA','firstServeB'].map(txt):null,
  english:demoLang==='en',canUndo:undo.length>0};
}
const tenniloPreviousAction026=window.TENNILO_NATIVE_ACTION;
window.TENNILO_NATIVE_ACTION=function(command){
 if(!command||!command.operation)return 'unsupported';
 const op=command.operation;
 if(['pointA','pointB','undo'].includes(op))return tenniloPreviousAction026(command);
 if(command.matchID!==currentMatchId)return 'wrongMatch';
 try{
  if(op==='firstServeA'||op==='firstServeB'){
   if(!state.awaitingServe||tenniloPreparedMatch!==currentMatchId)return 'blocked';
   chooseFirstServe(op==='firstServeA'?0:1);
  }else if(op==='setupChoice0'||op==='setupChoice1'){
   if(!state.setupPending)return 'blocked';
   chooseSetup(op==='setupChoice0'?0:1);
  }else if(op==='setupBack'){
   if(!state.setupPending||setupStage==='server')return 'blocked';
   document.getElementById('setupBack').click();
  }else if(op==='dismissFinish'){
   if(!state.finished||state.finishDismissed)return 'blocked';
   document.getElementById('watchFinishOverlay').click();
  }else if(op==='dismissRest'||op==='dismissDecision'){
   const target=op==='dismissRest'?'watchRestOverlay':'watchDecisionOverlay';
   const pane=document.getElementById(target);
   if(!pane||pane.classList.contains('hidden'))return 'blocked';
   pane.click();
  }else if(op==='retireA'||op==='retireB'){
   if(!retireMatch(op==='retireA'?0:1))return 'blocked';
  }else if(op.startsWith('correct:')){
   if(state.awaitingServe||state.finished||state.tb||state.mtb||state.setupPending)return 'blocked';
   const parts=op.split(':').slice(1);
   if(parts.length!==5||parts.some(x=>!/^\d+$/.test(x)))return 'blocked';
   const [ga,gb,pa,pb,srv]=parts.map(Number);
   if(ga>20||gb>20||pa>4||pb>4||srv>1||(pa===4&&pb===4)||(config.deuce==='noad'&&(pa===4||pb===4)))return 'blocked';
   ['watchFixGamesA','watchFixGamesB','watchFixPointsA','watchFixPointsB','watchFixServe'].forEach((id,i)=>document.getElementById(id).value=parts[i]);
   const previous=events[0];
   watchCorrectApply();
   if(events[0]===previous)return 'blocked';
  }else if(op==='language:de'||op==='language:en'){
   setDemoLanguage(op.split(':')[1]);
  }else if(op==='openPhoneSettings'){
   switchTab('settings');
  }else if(op==='swapServe'){
   if(state.awaitingServe||state.finished||config.mode==='double')return 'blocked';
   document.getElementById('swapServe').click();
  }else return 'unsupported';
  const setupPane=document.getElementById('tenniloNativeSetup');
  if(setupPane)setupPane.dataset.key='';
  tenniloEnsureMobileSetup();
  window.TENNILO_NATIVE_PUSH();
  return 'applied';
 }catch(e){console.warn('Native UI action:',e);return 'blocked'}
};
"""#

    private static let liveSettingsJavaScript = #"""
/* TENNILO-NATIVE-LIVE-SETTINGS-0213: same demo engine; never call fresh() here. */
// Use the original archive record schema, but present a native iOS share sheet.
exportArchiveRecord=function(rec){
 window.webkit.messageHandlers.tenniloScore.postMessage({type:'exportArchive',record:{format:'TENNILO-Score-Match-v1',...rec}});
};
const tenniloOriginalDeleteArchive0213=deleteArchivedMatch;
deleteArchivedMatch=async function(id){
 const existed=archiveRecords.some(r=>r.id===id);
 await tenniloOriginalDeleteArchive0213(id);
 if(existed&&!archiveRecords.some(r=>r.id===id))window.webkit.messageHandlers.tenniloScore.postMessage({type:'archiveDeleted',matchID:id});
};
function tenniloLiveToken(){
 if(!state||!config||state.awaitingServe||state.finished)return null;
 return JSON.stringify([currentMatchId,config,state.pointCount,state.sets,state.games,state.points,state.completed,state.server,state.tb,state.mtb,state.setupPending,events.length,undo.length]);
}
function tenniloLiveDraft(token=tenniloLiveToken()){
 return {token,names:[...config.names],partners:[...config.partners],sets:config.sets,games:config.games,deuce:config.deuce,tb:config.tb,finalset:config.finalset,tbEnds:config.tbEnds||'6'};
}
function tenniloValidateLiveSettings(d){
 const say=(de,en)=>demoLang==='en'?en:de;
 if(!d||!tenniloLiveToken())return say('Kein laufendes Match.','No active match.');
 if(d.token!==tenniloLiveToken())return say('Der Spielstand wurde geändert. Einstellungen erneut öffnen.','Score has changed. Reopen settings.');
 const validNames=a=>Array.isArray(a)&&a.length===2&&a.every(n=>typeof n==='string'&&n.trim().length>0&&n.trim().length<=18);
 if(!validNames(d.names)||!validNames(d.partners)||![1,3,5].includes(d.sets)||![4,6].includes(d.games)||![7,10].includes(d.tb)||!['adv','noad'].includes(d.deuce)||!['set','mtb'].includes(d.finalset)||!['6','144'].includes(d.tbEnds))return say('Ungültige Match-Einstellungen.','Invalid match settings.');
 if(config.format==='nk4'&&['sets','games','tb','deuce','finalset','tbEnds'].some(k=>d[k]!==config[k]))return say('NK4-Regeln sind fest vorgegeben.','NK4 rules are fixed.');
 if(state.setupPending)return say('Zuerst die Doppel-Aufstellung abschließen.','Finish doubles lineup first.');
 const gameEmpty=state.points.every(p=>p===0)&&!state.tb&&!state.mtb;
 // A format edit must not retroactively complete an already played set or reinterpret the current deciding set.
 if(d.sets!==config.sets&&state.sets.some(s=>s>=Math.floor(d.sets/2)+1))return say('Das neue Matchformat wäre bereits beendet.','The new match format would already be finished.');
 const deciding=(sets)=>sets>1&&state.sets.every(s=>s===Math.floor(sets/2));
 const nextMTB=deciding(d.sets)&&d.finalset==='mtb';
 if(nextMTB!==!!state.mtb)return say('Der laufende Satz darf nicht nachträglich in einen anderen Satztyp umgewandelt werden.','Cannot change the type of the current set retroactively.');
 if(d.games!==config.games&&(!gameEmpty||state.games.some(g=>g>0)||state.completed.length))return say('Spiele pro Satz nur vor dem ersten gespielten Spiel ändern.','Change games per set only before the first game is played.');
 if(d.deuce!==config.deuce&&!gameEmpty)return say('Vorteil/No-Ad erst bei 0:0 im nächsten regulären Spiel ändern.','Change advantage/No-Ad at 0:0 in a regular game.');
 // The original demo derives historic TB winner points from config.tb.
 if(d.tb!==config.tb&&(state.tb||state.completedTB.some(Number.isInteger)))return say('Tiebreak-Ziel nicht während oder nach einem gespielten Satz-Tiebreak ändern.','Do not change the tie-break target during or after a set tie-break.');
 if(d.tbEnds!==(config.tbEnds||'6')&&state.tb)return say('Tiebreak-Seitenwechsel erst außerhalb eines Tiebreaks ändern.','Change tie-break end switching outside a tie-break.');
 return null;
}
function tenniloApplyLiveSettings(d){
 const failure=tenniloValidateLiveSettings(d);if(failure)return 'blocked:'+failure;
 const next={...config,names:d.names.map(n=>n.trim()),partners:d.partners.map(n=>n.trim()),sets:d.sets,games:d.games,deuce:d.deuce,tb:d.tb,finalset:d.finalset,tbEnds:d.tbEnds};
 if(JSON.stringify(next)===JSON.stringify(config))return 'applied';
 // Old archive snapshots have no config. Annotate them before editing; UNDO must restore rules alongside the score.
 for(const item of undo)if(!item.nativeConfig)item.nativeConfig=clone(config);
 snapshot();undo[undo.length-1].nativeConfig=clone(config);
 config=next;
 event(demoLang==='en'?'Match settings changed':'Match-Einstellungen geändert');
 applyArchiveConfig(config);
 render();
 tenniloLastNativeFingerprint='';tenniloPublishNative();
 return 'applied';
}
const tenniloOriginalUndo0213=undoAction;
undoAction=function(){
 const last=undo[undo.length-1];
 if(last?.nativeConfig){config=clone(last.nativeConfig);applyArchiveConfig(config);}
 tenniloOriginalUndo0213();
};
// Original listeners captured the old function before this bridge was installed.
document.addEventListener('click',e=>{
 if(e.target.closest?.('#undo,#watchUndo,#phoneUndo')){e.preventDefault();e.stopImmediatePropagation();undoAction();tenniloPublishNative();}
},true);
const tenniloAction0213=window.TENNILO_NATIVE_ACTION;
window.TENNILO_NATIVE_ACTION=function(command){
 if(!command?.operation?.startsWith('settings:'))return tenniloAction0213(command);
 if(command.matchID!==currentMatchId)return 'wrongMatch';
 try{return tenniloApplyLiveSettings(JSON.parse(command.operation.slice(9)));}
 catch(e){console.warn('Live settings',e);return 'blocked:'+(demoLang==='en'?'Invalid settings request.':'Ungültige Einstellungsanfrage.');}
};
// The iPhone uses the exact existing demo form rather than a second configuration UI.
let tenniloEditToken=null;
const tenniloSettingsView=$('view-settings'),tenniloApplyButton=$('apply');
const tenniloActions=document.createElement('div');tenniloActions.id='tenniloLiveActions';
tenniloActions.innerHTML='<button type="button" class="btn" id="tenniloEditLive">Laufendes Match bearbeiten</button><button type="button" class="btn primary" id="tenniloSaveLive" hidden>Änderungen übernehmen</button><button type="button" class="btn ghost" id="tenniloCancelLive" hidden>Abbrechen</button><p class="note" id="tenniloLiveHint" hidden></p><p id="tenniloLiveMessage" role="status" aria-live="polite" hidden></p>';
tenniloApplyButton.insertAdjacentElement('beforebegin',tenniloActions);
function tenniloLiveMessage(message,error=false){
 const p=$('tenniloLiveMessage');p.textContent=message;p.hidden=!message;p.classList.toggle('is-error',error);
}
function tenniloLiveUI(){
 const active=!!tenniloLiveToken(),editing=tenniloEditToken!==null,en=demoLang==='en';
 $('tenniloEditLive').hidden=!active||editing;
 $('tenniloSaveLive').hidden=!editing;$('tenniloCancelLive').hidden=!editing;
 $('tenniloLiveHint').hidden=!editing;
 $('tenniloEditLive').textContent=en?'Edit current match':'Laufendes Match bearbeiten';
 $('tenniloSaveLive').textContent=en?'Apply changes':'Änderungen übernehmen';
 $('tenniloCancelLive').textContent=en?'Cancel':'Abbrechen';
 $('tenniloLiveHint').textContent=en?'Score and history are kept. Match type and mixed lineup stay fixed; incompatible rule changes are rejected. UNDO can reverse a settings change.':'Spielstand und Verlauf bleiben erhalten. Spielart und Mixed-Zuordnung bleiben fest; unzulässige Regeländerungen werden abgelehnt. UNDO kann eine Einstellungsänderung zurücknehmen.';
 tenniloApplyButton.textContent=active?(en?'Start a NEW match':'NEUES Match starten'):(en?'Start match with these settings':'Match mit diesen Einstellungen starten');
 tenniloSettingsView.classList.toggle('native-live-edit',editing);$('mode').disabled=editing;
}
function tenniloOpenLiveEditor(){
 const token=tenniloLiveToken();if(!token)return;
 closePhoneMenu();switchTab('settings');applyArchiveConfig(config);
 tenniloEditToken=token;tenniloLiveMessage('');tenniloLiveUI();$('phone').scrollTop=0;
}
function tenniloCloseLiveEditor(){tenniloEditToken=null;tenniloLiveMessage('');tenniloLiveUI();}
$('tenniloEditLive').addEventListener('click',tenniloOpenLiveEditor);
$('tenniloCancelLive').addEventListener('click',()=>{tenniloCloseLiveEditor();applyArchiveConfig(config);switchTab('match');});
$('tenniloSaveLive').addEventListener('click',()=>{
 if(tenniloEditToken===null)return;
 const d={token:tenniloEditToken,names:[$('playerA').value,$('playerB').value],partners:[$('partnerA').value,$('partnerB').value],sets:Number($('sets').value),games:Number($('games').value),deuce:$('deuce').value,tb:Number($('tiebreakTarget').value),finalset:$('finalset').value,tbEnds:$('tbEnds').value};
 const result=tenniloApplyLiveSettings(d);
 if(result==='applied'){tenniloCloseLiveEditor();switchTab('match');}
 else {tenniloLiveMessage(result.slice(8),true);}
});
// In live-edit mode the original create button cannot run, even via a synthetic click.
tenniloApplyButton.addEventListener('click',e=>{
 if(tenniloEditToken!==null){e.preventDefault();e.stopImmediatePropagation();return;}
 if(tenniloLiveToken()&&state.pointCount===0&&!confirm(demoLang==='en'?'Start a new match and replace the active selection?':'Neues Match starten und aktuelles Match verlassen?')){e.preventDefault();e.stopImmediatePropagation();}
},true);
// Reuse existing menu action and labels; during a live match the configuration item edits it.
const tenniloOriginalPhoneMenuClick=phoneMenuClick;
phoneMenuClick=function(index){
 const origin=$('watchMenu'+watchMenuScreen),original=origin?.querySelectorAll('button')[index];
 if(original?.classList.contains('wm-config')&&tenniloLiveToken()){tenniloOpenLiveEditor();return;}
 if(original?.id==='watchConfirmReset'){
  tenniloCloseLiveEditor();tenniloResetPreparation046();
 }
 tenniloOriginalPhoneMenuClick(index);
};
// Leaving settings cancels an uncommitted draft without altering the match.
const tenniloOriginalSwitchTab=switchTab;
switchTab=function(tab){if(tab!=='settings'&&tenniloEditToken!==null)tenniloCloseLiveEditor();tenniloOriginalSwitchTab(tab);tenniloLiveUI();};
let tenniloLastLiveUI='';
setInterval(()=>{
 const key=String(!!tenniloLiveToken())+'|'+demoLang+'|'+String(tenniloEditToken!==null);
 if(key!==tenniloLastLiveUI){tenniloLastLiveUI=key;tenniloLiveUI();}
},500);
tenniloLiveUI();
"""#

    private static let betaJavaScript = #"""
/* TENNILO-NATIVE-BETA-030: Watch configuration uses the original scoring engine. */
window.TENNILO_NATIVE_BOOT_READY=false;
window.TENNILO_NATIVE_READY=()=>archiveReady||archiveUnavailable;
const tenniloBetaPreviousAction=window.TENNILO_NATIVE_ACTION;
window.TENNILO_NATIVE_ACTION=function(command){
 const op=command?.operation||'';
 if(!op.startsWith('newMatch:'))return tenniloBetaPreviousAction(command);
 const fail=message=>'blocked:'+message;
 if(command.matchID!==currentMatchId)return 'wrongMatch';
 if(!state.finished&&!state.awaitingServe&&(state.pointCount>0||state.games.some(Boolean)||state.points.some(Boolean)||state.completed.length>0))return fail(demoLang==='en'?'Finish the current match first.':'Bitte zuerst das laufende Match beenden.');
 let d;try{d=JSON.parse(op.slice(9))}catch(e){return 'blocked'}
 const enumOK=(v,allowed)=>allowed.includes(v);
 const namesOK=a=>Array.isArray(a)&&a.length===2&&a.every(v=>typeof v==='string'&&v.trim().length>0&&v.trim().length<=18);
 if(!d||!enumOK(d.mode,['single','double','mixed','nk4'])||!namesOK(d.names)||
  (!['single','nk4'].includes(d.mode)&&!namesOK(d.partners))||!enumOK(d.sets,[1,3,5])||!enumOK(d.games,[4,6])||
  !enumOK(d.tb,[7,10])||!enumOK(d.deuce,['adv','noad'])||!enumOK(d.finalset,['set','mtb'])||
  !enumOK(d.tbEnds,['6','144'])||!enumOK(d.first,[0,1])||!Array.isArray(d.genders)||d.genders.length!==2||!d.genders.every(v=>enumOK(v,['m','w'])))return 'blocked';
 if(d.mode==='nk4'){if(!document.getElementById('mode')?.querySelector('option[value=nk4]'))return fail('NK4 benötigt die Demo 0.4.1.');Object.assign(d,{sets:3,games:4,tb:7,deuce:'noad',finalset:'mtb',tbEnds:'6'});}
 const fields={mode:d.mode,playerA:d.names[0].trim(),playerB:d.names[1].trim(),
  partnerA:['single','nk4'].includes(d.mode)?'':d.partners[0].trim(),partnerB:['single','nk4'].includes(d.mode)?'':d.partners[1].trim(),
  sets:String(d.sets),games:String(d.games),tiebreakTarget:String(d.tb),deuce:d.deuce,finalset:d.finalset,tbEnds:d.tbEnds,
  genderplayerA:d.genders[0],genderplayerB:d.genders[1],genderpartnerA:d.genders[0]==='m'?'w':'m',genderpartnerB:d.genders[1]==='m'?'w':'m'};
 if(Object.keys(fields).some(id=>!$(id)))return 'blocked';
 // The previous completed match stays in the archive. Never discard an active scored match.
 persistCurrentMatch();
 tenniloCloseLiveEditor();
 for(const [id,value] of Object.entries(fields))$(id).value=value;
 modeFields();renderPhoneGenderSelections();syncPhoneToWatch();initConfig();
 if(d.warmup===true){tenniloWarmupDeadline=null;tenniloFirstChoice=d.first;tenniloCoinNote=typeof d.coinNote==='string'?d.coinNote.slice(0,250):'';return tenniloBeginWarmup(true)?'applied':'blocked';}
 tenniloWarmupDeadline=null;tenniloFirstChoice=null;tenniloCoinNote='';
 watchConfigOpen=false;fresh();tenniloPreparedMatch=currentMatchId;
 chooseFirstServe(d.first);if(typeof d.coinNote==='string'&&d.coinNote){event(d.coinNote.slice(0,250));render();}switchTab('match');window.TENNILO_NATIVE_PUSH();
 return 'applied';
};
"""#

    private static let preMatchJavaScript = #"""

/* Native 0.4.5: optional preparation, deadline-based clocks and one-shot warnings. */
const tenniloEn=()=>demoLang==='en', tenniloWord=(de,en)=>tenniloEn()?en:de;
const tenniloHapticKey='tennilo-native-timer-haptics';
const tenniloWarned=new Set();
function tenniloWarn(key,left,threshold){
 if(left>threshold||left<=0||tenniloWarned.has(key))return;
 tenniloWarned.add(key);
 if(localStorage.getItem(tenniloHapticKey)!=='off'){
  try{window.webkit.messageHandlers.tenniloScore.postMessage({type:'timerWarning'})}catch(e){}
 }
}
function tenniloClock(seconds){
 const n=Math.abs(seconds);return (seconds<0?'+':'')+String(Math.floor(n/60)).padStart(2,'0')+':'+String(n%60).padStart(2,'0');
}
function tenniloRestLimit(kind){
 return kind==='set'||kind==='both'?120:kind==='side'?(isNK4()?60:90):null;
}
const tenniloSetRest045=setRest;
setRest=function(kind){
 tenniloSetRest045(kind);
 if(state.rest?.showTimer){
  state.rest.limit=tenniloRestLimit(kind);
  if(state.rest.limit===120){
   state.rest.largeUntil=state.rest.start+120000;
   clearTimeout(restBannerTimer);
   restBannerTimer=setTimeout(()=>{if(state?.rest)renderRest()},120100);
  }
 }
};
const tenniloRenderRest045=renderRest;
renderRest=function(){
 if(state?.rest?.showTimer)state.rest.limit=tenniloRestLimit(state.rest.kind);
 if(state?.rest?.limit===120&&Date.now()>=state.rest.largeUntil){
  state.rest=null;clearTimeout(restBannerTimer);
  render();return;
 }
 tenniloRenderRest045();
 if(state?.rest?.showTimer&&state.rest.limit!=null){
  const left=state.rest.limit-Math.floor((Date.now()-state.rest.start)/1000);
  $('matchphase').classList.toggle('tennilo-time-warning',left<=30);
  $('watchRestOverlayTime').style.color=left<=30?'#ff7373':'';
  if(state.rest.limit===120)$('watchRestOverlayTime').nextElementSibling.textContent=tenniloWord('Weiter zum nächsten Satz · tippen','Continue to next set · tap');
  else $('watchRestOverlayTime').nextElementSibling.textContent=tenniloWord('Pause läuft','Break in progress');
  tenniloWarn('rest:'+currentMatchId+':'+state.rest.start,left,30);
 }
};
// A tap explicitly ends the set break; the next lineup is then revealed.
$('watchRestOverlay').addEventListener('click',e=>{
 if(state?.rest?.limit!==120)return;
 e.preventDefault();e.stopImmediatePropagation();
 state.rest=null;clearTimeout(restBannerTimer);render();window.TENNILO_NATIVE_PUSH();
},true);
const tenniloPrep=document.createElement('div');
tenniloPrep.id='tenniloPrep045';
const tenniloButton=(id,fn,parent=tenniloPrep)=>{
 const b=document.createElement('button');b.type='button';b.id=id;b.className='btn';b.style.width='100%';b.addEventListener('click',fn);parent.appendChild(b);return b;
};
const tenniloCoin=tenniloButton('tenniloCoin045',()=>{
 tenniloTossWinner=Math.random()<0.5?0:1;tenniloFirstChoice=null;tenniloCoinNote='';tenniloTossSide=null;tenniloDrawCoin();
});
const tenniloCoinPanel=document.createElement('div');tenniloCoinPanel.hidden=true;tenniloPrep.appendChild(tenniloCoinPanel);
const tenniloWarm=tenniloButton('tenniloWarm045',()=>{if(tenniloWarmupDeadline===null)tenniloBeginWarmup();});
$('apply').insertAdjacentElement('beforebegin',tenniloPrep);
const tenniloHapticMenu=document.createElement('button');tenniloHapticMenu.type='button';tenniloHapticMenu.className='watch-menu-action';
tenniloHapticMenu.addEventListener('click',()=>{localStorage.setItem(tenniloHapticKey,localStorage.getItem(tenniloHapticKey)==='off'?'on':'off');tenniloTick045();});
const tenniloMenuAnchor=$('phoneMenu')?.querySelector('.wm-about');
if(tenniloMenuAnchor)tenniloMenuAnchor.insertAdjacentElement('beforebegin',tenniloHapticMenu);
const tenniloBreak=document.createElement('div');tenniloBreak.id='tenniloBreak045';tenniloBreak.hidden=true;
$('view-match').prepend(tenniloBreak);
const tenniloWarmPanel=document.createElement('section');tenniloWarmPanel.id='tenniloWarmPanel046';tenniloWarmPanel.hidden=true;
const tenniloWarmTitle=document.createElement('strong');tenniloWarmTitle.textContent=tenniloWord('EINSPIELEN','WARM-UP');tenniloWarmPanel.appendChild(tenniloWarmTitle);
const tenniloWarmClock=document.createElement('div');tenniloWarmClock.className='warm-clock';tenniloWarmClock.setAttribute('role','timer');tenniloWarmPanel.appendChild(tenniloWarmClock);
const tenniloWarmStart=tenniloButton('tenniloWarmStart046',()=>tenniloStartPrepared046(),tenniloWarmPanel);tenniloWarmStart.classList.add('primary');
$('view-match').prepend(tenniloWarmPanel);
const tenniloStyle045=document.createElement('style');tenniloStyle045.textContent='#tenniloPrep045{display:grid;gap:8px;margin:12px 0}#tenniloPrep045[hidden],#tenniloCoin045Panel[hidden],#tenniloBreak045[hidden]{display:none!important}#tenniloPrep045 .btn{margin:0}#tenniloPrep045 .tennilo-time-warning,#tenniloBreak045.tennilo-time-warning,#matchphase.tennilo-time-warning{color:#ff7373!important}#tenniloBreak045{border:1px solid #547084;border-radius:12px;padding:12px;text-align:center;font-weight:800;margin:8px 0;color:#bce7ff}#tenniloCoin045Panel{display:grid;gap:6px;padding:8px;border:1px solid #547084;border-radius:12px}';
tenniloStyle045.textContent+=' #tenniloWarmPanel046[hidden]{display:none!important} #tenniloWarmPanel046{display:grid;gap:14px;text-align:center;padding:24px 12px;border:1px solid #547084;border-radius:16px;margin:12px 0;color:#bce7ff} #tenniloWarmPanel046 .warm-clock{font-size:clamp(48px,16vw,86px);font-weight:900;color:#bcf75c;font-variant-numeric:tabular-nums} #tenniloWarmPanel046 .warm-clock.tennilo-time-warning{color:#ff7373}';
document.head.appendChild(tenniloStyle045);tenniloCoinPanel.id='tenniloCoin045Panel';
let tenniloTossWinner=null,tenniloTossSide=null;
function tenniloDraftName(side){
 const mode=$('mode').value;
 const n=$(side?'playerB':'playerA').value.trim()||('Team '+(side?'B':'A'));
 return ['double','mixed'].includes(mode)?n+' / '+$(side?'partnerB':'partnerA').value.trim():n;
}
function tenniloDrawCoin(){
 tenniloCoinPanel.replaceChildren();tenniloCoinPanel.hidden=false;
 const title=document.createElement('strong');title.textContent=tenniloWord('Münzwurf: ','Coin toss: ')+tenniloDraftName(tenniloTossWinner);tenniloCoinPanel.appendChild(title);
 function option(label,action){tenniloButton('tenniloChoice045-'+tenniloCoinPanel.children.length,action,tenniloCoinPanel).textContent=label;}
 function finish(first,note){tenniloFirstChoice=first;tenniloCoinNote=note;tenniloCoinPanel.replaceChildren();const summary=document.createElement('span');summary.textContent=note;tenniloCoinPanel.appendChild(summary);}
 const winner=tenniloTossWinner,name=tenniloDraftName(winner),other=tenniloDraftName(1-winner);
 if(tenniloTossSide!==null){
  option(other+': '+tenniloWord('Aufschlag','Serve'),()=>finish(1-winner,name+': '+tenniloTossSide+' · '+other+': '+tenniloWord('Aufschlag','Serve')));
  option(other+': '+tenniloWord('Rückschlag','Receive'),()=>finish(winner,name+': '+tenniloTossSide+' · '+other+': '+tenniloWord('Rückschlag','Receive')));
 }else{
  option(tenniloWord('Aufschlag','Serve'),()=>finish(winner,name+': '+tenniloWord('Aufschlag','Serve')));
  option(tenniloWord('Rückschlag','Receive'),()=>finish(1-winner,name+': '+tenniloWord('Rückschlag','Receive')));
  for(const [de,en] of [['Linke Platzseite','Left end'],['Rechte Platzseite','Right end']])option(tenniloWord(de,en),()=>{tenniloTossSide=tenniloWord(de,en);tenniloDrawCoin();});
 }
 option(tenniloWord('Überspringen','Skip'),()=>{tenniloFirstChoice=null;tenniloCoinNote='';tenniloCoinPanel.hidden=true;});
}

function tenniloClearCoin046(){
 tenniloFirstChoice=null;tenniloCoinNote='';tenniloTossWinner=null;tenniloTossSide=null;tenniloCoinPanel.hidden=true;
}
function tenniloResetPreparation046(){
 persistCurrentMatch();
 tenniloWarmupDeadline=null;tenniloClearCoin046();
 watchConfigOpen=false;initConfig();fresh();tenniloPreparedMatch=null;
 tenniloTick045();window.TENNILO_NATIVE_PUSH();
}
function tenniloBeginWarmup(fromWatch=false){
 if(tenniloWarmupDeadline!==null)return false;
 if(!validMixedPlayers())return false;
 if(!fromWatch&&!state.finished&&!state.awaitingServe&&
    !confirm(tenniloWord('Neues Match vorbereiten? Das bisherige Match bleibt im Archiv.','Prepare a new match? The previous match stays in the archive.')))return false;
 persistCurrentMatch();
 watchConfigOpen=false;initConfig();
 // Set the deadline before the first render or snapshot of the new match.
 tenniloWarmupDeadline=Date.now()+300000;fresh();tenniloPreparedMatch=currentMatchId;
 switchTab('match');$('phone').scrollTop=0;tenniloTick045();window.TENNILO_NATIVE_PUSH();
 return true;
}
function tenniloStartPrepared046(){
 if(tenniloWarmupDeadline===null||!state.awaitingServe)return false;
 const choice=tenniloFirstChoice,note=tenniloCoinNote;
 tenniloWarmupDeadline=null;tenniloClearCoin046();
 tenniloPreparedMatch=currentMatchId;
 if(choice===0||choice===1){chooseFirstServe(choice);if(note){event(note);render();}}
 else render();
 switchTab('match');$('phone').scrollTop=0;tenniloTick045();window.TENNILO_NATIVE_PUSH();
 return true;
}
// While warming up, the settings-page match button starts this same match.
$('apply').addEventListener('click',e=>{
 if(tenniloWarmupDeadline===null)return;
 e.preventDefault();e.stopImmediatePropagation();tenniloStartPrepared046();
},true);
$('apply').addEventListener('click',()=>{
 if(tenniloBeforeApply===currentMatchId)return;
 const choice=tenniloFirstChoice,note=tenniloCoinNote;
 tenniloWarmupDeadline=null;tenniloClearCoin046();
 if(choice===0||choice===1){chooseFirstServe(choice);if(note){event(note);render();}}
 tenniloTick045();window.TENNILO_NATIVE_PUSH();
});
const tenniloPrepPreviousAction=window.TENNILO_NATIVE_ACTION;
window.TENNILO_NATIVE_ACTION=function(command){
 if(command?.operation!=='startWarmupMatch'){
  if(tenniloWarmupDeadline!==null&&['firstServeA','firstServeB','pointA','pointB'].includes(command?.operation))return 'blocked';
  return tenniloPrepPreviousAction(command);
 }
 if(command.matchID!==currentMatchId)return 'wrongMatch';
 return tenniloStartPrepared046()?'applied':'blocked';
};
function tenniloTick045(){
 const active=tenniloWarmupDeadline!==null;
 const editing=$('view-settings').classList.contains('native-live-edit');
 tenniloPrep.hidden=editing;
 tenniloWarm.disabled=active;
 tenniloWarmPanel.hidden=!active;
 tenniloWarmStart.textContent=tenniloWord('MATCH STARTEN','START MATCH');
 tenniloCoin.textContent=tenniloWord('MÜNZWURF','COIN TOSS')+' · '+tenniloWord('optional','optional');
 const left=active?Math.ceil((tenniloWarmupDeadline-Date.now())/1000):300;
 tenniloWarmTitle.textContent=tenniloWord('EINSPIELEN','WARM-UP');
 tenniloWarm.textContent=tenniloWord('EINSPIELEN','WARM-UP')+' · '+tenniloClock(left)+(active?'':' · '+tenniloWord('optional','optional'));
 tenniloWarm.classList.toggle('tennilo-time-warning',active&&left<=60);
 tenniloWarmClock.textContent=tenniloClock(left);
 tenniloWarmClock.classList.toggle('tennilo-time-warning',left<=60);
 if(active)$('phoneLiveStatus').textContent=tenniloWord('EINSPIELEN','WARM-UP');
 tenniloWarm.setAttribute('aria-disabled',active?'true':'false');
 if(active)tenniloWarn('warm:'+tenniloWarmupDeadline,left,60);
 const hapticText=tenniloWord('Haptik: ','Haptics: ')+(localStorage.getItem(tenniloHapticKey)==='off'?tenniloWord('aus','off'):tenniloWord('an','on'));
 if(tenniloHapticMenu.textContent!==hapticText)tenniloHapticMenu.textContent=hapticText;
 const rest=state.rest,show=!!rest?.showTimer&&rest.limit!=null&&!state.finished;
 tenniloBreak.hidden=!show;
 if(show){
  const remaining=Math.max(0,rest.limit-Math.floor((Date.now()-rest.start)/1000));
  tenniloBreak.textContent=(rest.kind==='set'||rest.kind==='both'?tenniloWord('SATZPAUSE','SET BREAK'):tenniloWord('SEITENWECHSEL','CHANGE ENDS'))+' · '+tenniloClock(remaining);
  tenniloBreak.classList.toggle('tennilo-time-warning',remaining<=30);
 }
}
setInterval(tenniloTick045,500);tenniloTick045();

"""#
}

// The original A4 guides are bundled as offline resources, not fetched at runtime.
private struct ScorePhoneExtras: View {
    let page: ScoreExtrasSheet
    @State private var english: Bool
    @Environment(\.dismiss) private var dismiss

    init(page: ScoreExtrasSheet, english: Bool) {
        self.page = page
        _english = State(initialValue: english)
    }

    private func word(_ de: String, _ en: String) -> String { english ? en : de }
    private var guideURL: URL? {
        Bundle.main.url(forResource: english ? "TENNILO-Score-Quick-Start-Guide-A4" : "TENNILO-Score-Kurzanleitung-A4",
                        withExtension: "pdf", subdirectory: "DemoResources")
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 12) {
                Picker("Language", selection: $english) {
                    Text("Deutsch").tag(false)
                    Text("English").tag(true)
                }
                .pickerStyle(.segmented)
                .padding(.horizontal)
                if page == .guide {
                    if let url = guideURL, let document = PDFDocument(url: url) {
                        ScoreGuidePDF(document: document).id(url)
                        ShareLink(item: url) {
                            Label(word("PDF teilen / speichern", "Share / save PDF"), systemImage: "square.and.arrow.up")
                                .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.borderedProminent)
                        .padding(.horizontal)
                    } else {
                        ContentUnavailableView(word("Anleitung nicht verfügbar", "Guide unavailable"), systemImage: "doc")
                    }
                } else {
                    ScrollView { ScoreReleaseLogContent(english: english).padding() }
                }
            }
            .padding(.vertical, 12)
            .navigationTitle(page == .guide ? word("Kurzanleitung", "Quick guide") : word("Versionslogbuch", "Version history"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button(word("Fertig", "Done")) { dismiss() } } }
        }
        .preferredColorScheme(.dark)
    }
}

private struct ScoreGuidePDF: UIViewRepresentable {
    let document: PDFDocument
    func makeUIView(context: Context) -> PDFView {
        let view = PDFView()
        view.backgroundColor = UIColor(red: 0.06, green: 0.11, blue: 0.17, alpha: 1)
        view.document = document
        view.autoScales = true
        view.displayMode = .singlePageContinuous
        view.displayDirection = .vertical
        return view
    }
    func updateUIView(_ view: PDFView, context: Context) { }
}
