// Seals the catalog repository's files for the app (D-287). Built by seal.sh together with the app's
// own SealedContent.swift. Usage: seal <folder with the plain files> <output folder>
// Every file written is opened again and compared. Exit 1 on the first thing that is wrong.
import Foundation

func fail(_ text: String) -> Never {
    FileHandle.standardError.write(Data((text + "\n").utf8))
    exit(1)
}

let args = CommandLine.arguments
guard args.count == 3 else { fail("usage: seal <plain folder> <output folder>") }
let (source, target) = (URL(fileURLWithPath: args[1]), URL(fileURLWithPath: args[2]))
let files = FileManager.default
var names = ["catalog.json", "glossary.json", "transcript-corrections.json"]
for name in ["schedule.json", "quiz.json"] where files.fileExists(atPath: source.appendingPathComponent(name).path) {
    names.append(name)
}
for (folder, ending) in [("transcripts-words", ".json"), ("transcripts-delivered", ".vtt")] {
    guard let found = try? files.contentsOfDirectory(atPath: source.appendingPathComponent(folder).path) else {
        fail("no folder \(folder)")
    }
    names += found.filter { $0.hasSuffix(ending) }.sorted().map { folder + "/" + $0 }
}

do {
    for name in names {
        let plain = try Data(contentsOf: source.appendingPathComponent(name))
        let file = target.appendingPathComponent(name + ".sealed")
        // An unchanged file keeps its bytes: sealing again would make every file look edited.
        if let old = try? Data(contentsOf: file), (try? SealedContent.open(old, name: name)) == plain { continue }
        try files.createDirectory(at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
        try SealedContent.seal(plain, name: name).write(to: file)
        guard try SealedContent.open(Data(contentsOf: file), name: name) == plain else { fail("not the same: \(name)") }
        print("sealed \(name)")
    }
} catch {
    fail("\(error)")
}
// A sealed file whose plain one is gone goes too.
let wanted = Set(names.map { $0 + ".sealed" })
for folder in ["", "transcripts-words/", "transcripts-delivered/"] {
    for file in (try? files.contentsOfDirectory(atPath: target.appendingPathComponent(folder).path)) ?? []
    where file.hasSuffix(".sealed") && !wanted.contains(folder + file) {
        do { try files.removeItem(at: target.appendingPathComponent(folder + file)) } catch { fail("\(error)") }
        print("removed \(folder + file)")
    }
}
print("\(names.count) files sealed and checked")
