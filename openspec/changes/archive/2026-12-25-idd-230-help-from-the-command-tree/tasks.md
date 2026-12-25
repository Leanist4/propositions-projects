## 1. 說明頁由命令樹找出

- [x] 1.1 `HelpTests.swift` 走過 `Root` 的每一個子命令（Every command prints its own help），先看到 `phrasing` 與 `outline length` 失敗；再改 `CLI.swift` 的 `help(for:)`。驗證：`swift test`，並比對改動前後每一個命令的說明頁與結束碼。
- [x] 1.2 CHANGELOG。
