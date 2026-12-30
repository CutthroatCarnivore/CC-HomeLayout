import Foundation
let raw = Data(#"[["a.d"],["a.b",["Media",["a.c"],["a.e"]]], [["Work","a.f","a.g"]]]"#.utf8)
let layout = try Layout.parse(raw,name:"Test")
let restored = try JSONDecoder().decode(Layout.self,from:JSONEncoder().encode(layout))
let result = try restored.export()
let same = try JSONSerialization.jsonObject(with:result) as! NSArray
let original = try JSONSerialization.jsonObject(with:raw) as! NSArray
precondition(same == original)
for bad in ["[]","[[],[]]","[[],[\"a.b\",\"a.b\"]]","[[],[[\"Empty\"]]]"] {
    precondition((try? Layout.parse(Data(bad.utf8),name:"Bad")) == nil)
}
print("Swift tests passed")
