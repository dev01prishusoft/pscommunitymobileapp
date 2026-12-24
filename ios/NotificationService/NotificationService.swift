import UserNotifications

/// Downloads the image referenced in a remote notification and attaches it,
/// so iOS can show rich (image) notifications. Requires `mutable-content: 1`
/// in the APNs payload.
class NotificationService: UNNotificationServiceExtension {

  private var contentHandler: ((UNNotificationContent) -> Void)?
  private var bestAttemptContent: UNMutableNotificationContent?

  override func didReceive(
    _ request: UNNotificationRequest,
    withContentHandler contentHandler: @escaping (UNNotificationContent) -> Void
  ) {
    self.contentHandler = contentHandler
    bestAttemptContent = request.content.mutableCopy() as? UNMutableNotificationContent

    guard let content = bestAttemptContent,
          let urlString = Self.imageURLString(from: request.content.userInfo),
          let url = URL(string: urlString)
    else {
      contentHandler(request.content)
      return
    }

    let task = URLSession.shared.downloadTask(with: url) { [weak self] location, response, _ in
      defer { self?.deliver() }
      guard let location = location else { return }

      let ext = Self.fileExtension(for: url, mimeType: response?.mimeType)
      let target = URL(fileURLWithPath: NSTemporaryDirectory())
        .appendingPathComponent(UUID().uuidString)
        .appendingPathExtension(ext)
      do {
        try FileManager.default.moveItem(at: location, to: target)
        let attachment = try UNNotificationAttachment(identifier: "image", url: target, options: nil)
        content.attachments = [attachment]
      } catch {
        // Fall back to the plain notification.
      }
    }
    task.resume()
  }

  override func serviceExtensionTimeWillExpire() {
    deliver()
  }

  private func deliver() {
    guard let handler = contentHandler else { return }
    contentHandler = nil
    if let content = bestAttemptContent {
      handler(content)
    }
  }

  /// FCM puts `notification.image` / `apns.fcm_options.image` under `fcm_options.image`.
  /// Also accept common data keys as a fallback.
  private static func imageURLString(from userInfo: [AnyHashable: Any]) -> String? {
    if let fcm = userInfo["fcm_options"] as? [String: Any],
       let image = fcm["image"] as? String, !image.isEmpty {
      return image
    }
    for key in ["imageUrl", "image", "image_url"] {
      if let value = userInfo[key] as? String,
         !value.trimmingCharacters(in: .whitespaces).isEmpty {
        return value.trimmingCharacters(in: .whitespaces)
      }
    }
    return nil
  }

  private static func fileExtension(for url: URL, mimeType: String?) -> String {
    switch mimeType?.lowercased() {
    case "image/jpeg", "image/jpg": return "jpg"
    case "image/png": return "png"
    case "image/gif": return "gif"
    case "image/webp": return "webp"
    default: break
    }
    let ext = url.pathExtension.lowercased()
    return ext.isEmpty ? "jpg" : ext
  }
}
