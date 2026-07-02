import Foundation
import SQLite3
import SwiftData

enum ModelContainerProvider {
  private static let storeFileName = "SignalTrace.store"
  private static let legacyStoreNames = [
    "SignalTrace-v2.store",
    "SignalTrace-v3.store",
  ]

  static func makeContainer() -> ModelContainer {
    let schema = Schema([
      STProject.self,
      STFailureCase.self,
      STMeasurement.self,
      STUnusualEvent.self,
      STBoard.self,
      STComponent.self,
      STNet.self,
      STNetNode.self,
      STMeasurementPoint.self,
    ])

    let storeURL = persistentStoreURL()
    prepareStore(at: storeURL)

    let config = ModelConfiguration(schema: schema, url: storeURL)

    do {
      return try ModelContainer(for: schema, configurations: [config])
    } catch {
      NSLog("SignalTrace: ModelContainer load failed, restoring legacy store: \(error)")
      if restoreLegacyStore(into: storeURL) {
        do {
          return try ModelContainer(for: schema, configurations: [config])
        } catch {
          NSLog("SignalTrace: Legacy restore load failed: \(error)")
        }
      }
      fatalError("Could not open SignalTrace store. Your data is preserved in ~/Library/Application Support/SignalTrace/SignalTrace-v2.store — \(error)")
    }
  }

  private static func prepareStore(at storeURL: URL) {
    guard !FileManager.default.fileExists(atPath: storeURL.path) else { return }

    let directory = storeURL.deletingLastPathComponent()
    for legacyName in legacyStoreNames {
      let legacyURL = directory.appendingPathComponent(legacyName)
      guard FileManager.default.fileExists(atPath: legacyURL.path),
            projectCount(in: legacyURL) > 0 else { continue }
      NSLog("SignalTrace: Copying \(legacyName) to \(storeFileName)")
      importLegacyStore(from: legacyURL, to: storeURL)
      return
    }
  }

  private static func restoreLegacyStore(into storeURL: URL) -> Bool {
    for suffix in ["", "-shm", "-wal"] {
      try? FileManager.default.removeItem(atPath: storeURL.path + suffix)
    }

    let directory = storeURL.deletingLastPathComponent()
    for legacyName in legacyStoreNames {
      let legacyURL = directory.appendingPathComponent(legacyName)
      guard FileManager.default.fileExists(atPath: legacyURL.path),
            projectCount(in: legacyURL) > 0 else { continue }
      importLegacyStore(from: legacyURL, to: storeURL)
      return true
    }
    return false
  }

  private static func importLegacyStore(from source: URL, to destination: URL) {
    StoreSchemaMigrator.prepareLegacyStore(at: source)
    copyStoreBundle(from: source, to: destination)
  }

  private static func persistentStoreURL() -> URL {
    let appSupport = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
    let directory = appSupport.appendingPathComponent("SignalTrace", isDirectory: true)
    try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
    return directory.appendingPathComponent(storeFileName)
  }

  private static func copyStoreBundle(from source: URL, to destination: URL) {
    let fileManager = FileManager.default
    for suffix in ["", "-shm", "-wal"] {
      let sourcePath = source.path + suffix
      let destinationPath = destination.path + suffix
      guard fileManager.fileExists(atPath: sourcePath) else { continue }
      if fileManager.fileExists(atPath: destinationPath) {
        try? fileManager.removeItem(atPath: destinationPath)
      }
      try? fileManager.copyItem(atPath: sourcePath, toPath: destinationPath)
    }
  }

  private static func projectCount(in storeURL: URL) -> Int {
    var database: OpaquePointer?
    guard sqlite3_open_v2(storeURL.path, &database, SQLITE_OPEN_READONLY, nil) == SQLITE_OK,
          let database else { return 0 }
    defer { sqlite3_close(database) }

    var statement: OpaquePointer?
    defer { sqlite3_finalize(statement) }

    guard sqlite3_prepare_v2(database, "SELECT COUNT(*) FROM ZSTPROJECT", -1, &statement, nil) == SQLITE_OK,
          sqlite3_step(statement) == SQLITE_ROW else { return 0 }
    return Int(sqlite3_column_int(statement, 0))
  }
}
