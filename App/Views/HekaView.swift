import SwiftUI

struct HekaView: View {
    var body: some View {
        NavigationStack {
            Page {
                Text("Heka").font(.system(.largeTitle, design: .serif).weight(.semibold))
                Text("Start with the lessons, in order. Then try a rite when one feels useful.")
                Text("Lessons").font(.title2.weight(.semibold))
                ForEach(Library.content.lessons) { lesson in
                    NavigationLink { LessonView(lesson: lesson) } label: { item(lesson.title, nil) }.buttonStyle(.plain)
                }
                Text("Rites").font(.title2.weight(.semibold))
                ForEach(Library.content.rites) { rite in
                    NavigationLink { RiteView(rite: rite) } label: { item(rite.title, rite.purpose) }.buttonStyle(.plain)
                }
            }
            .toolbar(.hidden, for: .navigationBar)
        }
    }

    private func item(_ title: String, _ detail: String?) -> some View {
        Panel {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(title).font(.title3.weight(.semibold))
                    if let detail { Text(detail).foregroundStyle(Theme.soft).multilineTextAlignment(.leading) }
                }
                Spacer()
                Image(systemName: "chevron.right").foregroundStyle(Theme.soft)
            }
        }
    }
}

struct LessonView: View {
    let lesson: Lesson
    var body: some View {
        Page {
            Text(lesson.title).font(.system(.largeTitle, design: .serif).weight(.semibold))
            Text(lesson.body).lineSpacing(4)
            Panel { Row("Try this", lesson.tryThis) }
            OriginTag(origin: lesson.origin)
        }
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(Theme.night, for: .navigationBar)
    }
}

struct RiteView: View {
    let rite: Rite
    var body: some View {
        Page {
            Text(rite.title).font(.system(.largeTitle, design: .serif).weight(.semibold))
            Text(rite.purpose)
            Panel { Row("You need", rite.need.joined(separator: "\n")) }
            Panel {
                Row("Steps", rite.steps.enumerated().map { "\($0.offset + 1). \($0.element)" }.joined(separator: "\n"))
                Spoken(rite.say)
            }
            Panel { Row("Afterwards", rite.after) }
            OriginTag(origin: rite.origin)
            Text(rite.source).font(.footnote).foregroundStyle(Theme.soft)
        }
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(Theme.night, for: .navigationBar)
    }
}
