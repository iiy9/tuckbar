// Run with ./Tests/run.sh. Checks which icons get tucked away, without touching the menu bar.
import Foundation

var failures = 0
func check(_ ok: Bool, _ name: String) { print(ok ? "ok   \(name)" : "FAIL \(name)"); if !ok { failures += 1 } }

let store = Store()
store.addGroup(); store.addGroup()
let a = store.groups[0].id, b = store.groups[1].id
store.move("one", to: .hidden)
store.move("two", to: .group(a))
store.move("three", to: .group(b))
store.collapsed = true
check(store.tucked == ["one", "two", "three"], "everything tucked away")
store.openGroup = a
check(store.tucked == ["one", "three"], "an open group shows only its own apps")
store.openGroup = nil; store.collapsed = false
check(store.tucked == ["two", "three"], "the arrow leaves groups alone")
store.move("one", to: .group(a))
check(store.hidden.isEmpty && store.place(of: "one") == .group(a), "an app is in one place only")
store.move("one", to: .group(b))
check(!store.groups[0].apps.contains("one") && store.groups[1].apps.contains("one"), "moving between groups")
store.removeGroup(b)
check(store.place(of: "three") == .shown, "removing a group shows its apps")
exit(failures == 0 ? 0 : 1)
