import Foundation
import SQLite3

enum StoreSchemaMigrator {
  static func prepareLegacyStore(at storeURL: URL) {
    checkpointStore(at: storeURL)
  }

  static func checkpointStore(at storeURL: URL) {
    guard FileManager.default.fileExists(atPath: storeURL.path) else { return }

    var database: OpaquePointer?
    guard sqlite3_open(storeURL.path, &database) == SQLITE_OK, let database else { return }
    defer { sqlite3_close(database) }
    sqlite3_exec(database, "PRAGMA wal_checkpoint(FULL)", nil, nil, nil)
  }
}
