import CoreNFC

/// Обычное окно iOS «Готово к сканированию» (NDEF-сессия). UID берётся без connect.
final class NFCReader: NSObject, NFCNDEFReaderSessionDelegate {
    private var session: NFCNDEFReaderSession?
    private var handler: ((String) -> Void)?
    var onError: ((String) -> Void)?

    func start(_ onUID: @escaping (String) -> Void) {
        guard NFCNDEFReaderSession.readingAvailable, session == nil else { return }
        handler = onUID
        session = NFCNDEFReaderSession(delegate: self, queue: .main, invalidateAfterFirstRead: false)
        session?.alertMessage = "Приложите карту к верху телефона"
        session?.begin()
    }

    func stop() { session?.invalidate(); session = nil }

    func readerSession(_ session: NFCNDEFReaderSession, didInvalidateWithError error: Error) {
        self.session = nil
        let e = error as NSError
        if e.code != 200 && e.code != 201 { onError?("NFC ошибка \(e.code): \(e.localizedDescription)") }
    }

    func readerSession(_ session: NFCNDEFReaderSession, didDetectNDEFs messages: [NFCNDEFMessage]) {}

    func readerSession(_ session: NFCNDEFReaderSession, didDetect tags: [NFCNDEFTag]) {
        guard let tag = tags.first else { return }
        var id: Data?
        if let t = tag as? NFCMiFareTag { id = t.identifier }
        else if let t = tag as? NFCISO7816Tag { id = t.identifier }
        else if let t = tag as? NFCISO15693Tag { id = t.identifier }
        else if let t = tag as? NFCFeliCaTag { id = t.currentIDm }
        guard let id = id else { session.invalidate(errorMessage: "Метка не поддерживается"); return }
        session.alertMessage = "Готово"
        session.invalidate()
        self.session = nil
        handler?(id.map { String(format: "%02X", $0) }.joined())
    }
}
