import SwiftUI

struct AltarView: View {
    @Environment(Store.self) private var store
    @State private var adding = false

    var body: some View {
        NavigationStack {
            Page {
                Text("My altar").font(.system(.largeTitle, design: .serif).weight(.semibold))
                ForEach(Library.content.deities + store.data.customDeities) { deity in
                    NavigationLink { DeityView(deity: deity) } label: {
                        Panel {
                            HStack {
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(deity.name).font(.system(.title2, design: .serif).weight(.semibold))
                                    if !deity.also.isEmpty { Text("Also called \(deity.also)").foregroundStyle(Theme.soft) }
                                    if !deity.epithet.isEmpty { Text(deity.epithet) }
                                }
                                Spacer()
                                Image(systemName: "chevron.right").foregroundStyle(Theme.soft)
                            }
                        }
                    }
                    .buttonStyle(.plain)
                }
                Button { adding = true } label: { Label("Add another Netjer", systemImage: "plus") }.buttonStyle(.bordered)
                Panel {
                    Text("A simple daily rite").font(.title3.weight(.semibold))
                    Text("1. Wash your hands and rinse your mouth.\n2. Greet the Netjer by name.\n3. Set down your offering and say what it is.\n4. Say a prayer, or speak plainly.\n5. Sit quietly for a minute.\n6. Give thanks, then clear the offering away.")
                        .lineSpacing(4)
                    Text("Five minutes is plenty. Missing a day is fine.").foregroundStyle(Theme.soft)
                    OriginTag(origin: .modern)
                }
            }
            .toolbar(.hidden, for: .navigationBar)
            .sheet(isPresented: $adding) { DeityEditor() }
        }
    }
}

struct DeityView: View {
    let deity: Deity
    @Environment(Store.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var confirming = false

    var body: some View {
        Page {
            VStack(alignment: .leading, spacing: 4) {
                Text(deity.name).font(.system(.largeTitle, design: .serif).weight(.semibold))
                if !deity.epithet.isEmpty { Text(deity.epithet).font(.title3).foregroundStyle(Theme.gold) }
            }
            if !deity.about.isEmpty { Text(deity.about).lineSpacing(3) }
            if !deity.offerings.isEmpty { Text("Offerings").font(.title2.weight(.semibold)) }
            ForEach(deity.offerings, id: \.self) { o in
                Panel {
                    Text(o.offer).font(.title3.weight(.semibold))
                    if !o.why.isEmpty { Row("Why", o.why) }
                    if !o.how.isEmpty { Row("How", o.how) }
                    if !o.say.isEmpty { Spoken(o.say) }
                    OriginTag(origin: o.origin)
                }
            }
            if !deity.care.isEmpty { Panel { Row("Afterwards, and staying safe", deity.care) } }
            if !deity.prayers.isEmpty { Text("Prayers").font(.title2.weight(.semibold)) }
            ForEach(deity.prayers, id: \.self) { p in
                Panel {
                    Text(p.title).font(.title3.weight(.semibold))
                    Spoken(p.text)
                    OriginTag(origin: p.origin)
                }
            }
            if store.data.customDeities.contains(where: { $0.id == deity.id }) {
                Button("Remove from altar", role: .destructive) { confirming = true }
            }
        }
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(Theme.night, for: .navigationBar)
        .confirmationDialog("Remove \(deity.name)?", isPresented: $confirming, titleVisibility: .visible) {
            Button("Remove", role: .destructive) { store.deleteDeity(deity.id); dismiss() }
        }
    }
}

struct DeityEditor: View {
    @Environment(Store.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var name = ""
    @State private var epithet = ""
    @State private var about = ""
    @State private var offer = ""
    @State private var prayer = ""

    var body: some View {
        NavigationStack {
            Form {
                TextField("Name", text: $name)
                TextField("Title, such as Lord of writing", text: $epithet)
                TextField("What they mean to you", text: $about, axis: .vertical)
                TextField("An offering you give", text: $offer, axis: .vertical)
                TextField("A prayer", text: $prayer, axis: .vertical)
            }
            .navigationTitle("Add a Netjer")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") { save(); dismiss() }.disabled(name.trimmed.isEmpty)
                }
            }
        }
        .preferredColorScheme(.dark)
    }

    private func save() {
        let water = Offering(offer: offer.trimmed.isEmpty ? "Cool water" : offer.trimmed, why: "", how: "", say: "\(name.trimmed), this is for you.", origin: .modern)
        store.add(Deity(id: UUID().uuidString, name: name.trimmed, also: "", epithet: epithet.trimmed, about: about.trimmed, care: "",
                        offerings: [water],
                        prayers: prayer.trimmed.isEmpty ? [] : [Prayer(title: "Your prayer", text: prayer.trimmed, origin: .modern)]))
    }
}

extension String {
    var trimmed: String { trimmingCharacters(in: .whitespacesAndNewlines) }
}
